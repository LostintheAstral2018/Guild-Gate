-- Guild Gate — guild addon-message sync for activities and
-- requests. Prefix GWYS, conservative 255-byte messages, GUILD channel
-- only. Private notes, officer notes and whispers are never sent.
-- Organizer/author authority for field edits; players may only
-- join/withdraw themselves. Deletes on the wire are accepted from the
-- author or from a guild officer (roster rank 0 or officer flags).
-- Honest status: local-only, waiting, sharing, unavailable.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Sync = {}
GW.Sync = Sync

Sync.PROTO = 1
Sync.STATUS_UNAVAILABLE = "unavailable"
Sync.STATUS_LOCAL = "local"
Sync.STATUS_WAITING = "waiting"
Sync.STATUS_SHARING = "sharing"

-- Conservative spacing between outbound messages, and caps so a login
-- wave cannot flood the guild channel.
local PUMP_INTERVAL = 0.20
local MAX_QUEUE = 64
local HELLO_COOLDOWN = 6
local REOPEN_COOLDOWN = 60
local DUMP_COOLDOWN = 4
local SEEN_TTL = 120

local queue = {}
-- Snapshots may contain more records than the active send queue can hold.
-- Keep the remaining snapshot separate and feed it through the same paced
-- sender; never drop its tail merely because the 64-message queue is full.
local snapshotQueue, snapshotPending = {}, {}
local snapshotFirst, snapshotLast = 1, 0
local queueSnapshot
local requestParts = {}
local REQUEST_MAX_BYTES, REQUEST_MAX_PARTS = 16384, 256
local REQUEST_MAX_PENDING, REQUEST_TOTAL_BYTES, REQUEST_TTL = 16, 65536, 300
local sending = false
local lastStatus = Sync.STATUS_LOCAL
local lastReason = nil
local prefixOk = false
local started = false
local lastHelloAt = 0
local lastDumpAt = 0
local lastQAt = 0
local pendingDump = false
local seen = {}
local sentLog = {}

-- 0.1.0-alpha.34 sharing hardening -----------------------------------
-- Throttle inside the chat limits: a token bucket of 8 messages that
-- refills at 1 per second, and 2000 bytes that refill at 800 per
-- second (well under the client's per-prefix and per-second caps).
local MSG_BURST, MSG_RATE = 8, 1.0
local BYTE_BURST, BYTE_RATE = 2000, 800
local tokens, byteTokens, refillAt = MSG_BURST, BYTE_BURST, nil
-- Retries: a throttled or failed send is retried with backoff
-- (0.5, 1, 2, 4, 8 s) before it is dropped.
local MAX_TRIES = 5
local tries = {}
-- Out-of-order: a join, offer, cancel or close that arrives before
-- its activity or request is parked (max 32, 2 minutes) and replayed
-- the moment the record arrives.
local PARK_MAX, PARK_TTL = 32, 120
local parked = {}
local parkedCount = 0
-- Versions other Guild Gate users announce (session only).
local peerInfo = {}
local newerNoticed = false
local opHandlers = {}
local timerEpoch = 0
local deferredDump = false
local helloSequence = 0
local unsentRequests = {}
local approvalReplay

-- Session work belongs to one guild, just like saved records do. Never
-- carry queued messages, callbacks or replay state across a guild change.
local sessionGuild, guildKnown = nil, false
local function ensureGuild()
    local key = GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey()
    if not key and not (GW.Identity and GW.Identity.GuildKey) and GW.Storage and GW.Storage.GuildBucket then
        local _, storedKey = GW.Storage.GuildBucket()
        key = storedKey
    end
    if not guildKnown or key ~= sessionGuild then
        timerEpoch = timerEpoch + 1
        queue, snapshotQueue, tries, parked, seen, peerInfo = {}, {}, {}, {}, {}, {}
        snapshotPending, snapshotFirst, snapshotLast = {}, 1, 0
        unsentRequests = {}
        approvalReplay = nil
        requestParts = {}
        parkedCount, sending, pendingDump, deferredDump = 0, false, false, false
        newerNoticed, lastHelloAt, lastDumpAt, lastQAt = false, 0, 0, 0
        tokens, byteTokens, refillAt = MSG_BURST, BYTE_BURST, nil
        lastStatus, lastReason = Sync.STATUS_LOCAL, nil
        sessionGuild, guildKnown = key, true
    end
    return key ~= nil
end

local function windowOpen()
    return GW.Shell and GW.Shell.IsShown and GW.Shell.IsShown() == true
end


local function now()
    if time then return time() end
    return 0
end

local function playerName()
    if GW.Compat and GW.Compat.GetPlayerName then
        return GW.Compat.GetPlayerName()
    end
    return nil
end

local function samePlayer(a, b)
    if GW.Permissions and GW.Permissions.SameIdentity then return GW.Permissions.SameIdentity(a, b) end
    if GW.Compat and GW.Compat.NamesEqual then
        return GW.Compat.NamesEqual(a, b)
    end
    if GW.Data and GW.Data.Activities and GW.Data.Activities.SamePlayer then
        return GW.Data.Activities.SamePlayer(a, b)
    end
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return string.lower(a) == string.lower(b)
end

local function notify()
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_SYNC")
    end
end

local function bucket()
    if GW.Storage and GW.Storage.GuildBucket then
        return GW.Storage.GuildBucket()
    end
    return nil
end

-- Escape user text so a pipe or newline cannot break the message.
local function esc(s)
    s = tostring(s or "")
    s = s:gsub("\\", "\\\\")
    s = s:gsub("|", "\\p")
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "")
    return s
end

local function unesc(s)
    s = tostring(s or "")
    local out, i = {}, 1
    while i <= #s do
        local c = s:sub(i, i)
        if c == "\\" then
            local n = s:sub(i + 1, i + 1)
            if n == "p" then
                out[#out + 1] = "|"
                i = i + 2
            elseif n == "n" then
                out[#out + 1] = "\n"
                i = i + 2
            elseif n == "\\" then
                out[#out + 1] = "\\"
                i = i + 2
            else
                out[#out + 1] = c
                i = i + 1
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

local function splitPipe(s)
    -- Split on unescaped "|". After unesc of each field.
    local parts, buf, i = {}, {}, 1
    s = tostring(s or "")
    while i <= #s do
        local c = s:sub(i, i)
        if c == "\\" then
            buf[#buf + 1] = s:sub(i, i + 1)
            i = i + 2
        elseif c == "|" then
            parts[#parts + 1] = unesc(table.concat(buf))
            buf = {}
            i = i + 1
        else
            buf[#buf + 1] = c
            i = i + 1
        end
    end
    parts[#parts + 1] = unesc(table.concat(buf))
    return parts
end

local function canSend()
    if not (GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()) then
        return false, "no-guild"
    end
    if not (GW.Compat and GW.Compat.SendAddonMessage) then
        return false, "unavailable"
    end
    return true
end

-- Peers older than this are dropped from SavedVariables. PeerCount
-- itself only counts a 15-minute window; without a prune the table
-- would keep every name ever seen.
local PEER_TTL = 24 * 60 * 60

local lastPrunedPeers, lastPrunedAt
local function prunePeers(b)
    if not b or type(b.peers) ~= "table" then return end
    local at = now()
    -- Peer timestamps use whole seconds. Between messages in the same
    -- second only fresh entries are added, so the expiry set cannot grow.
    if b.peers == lastPrunedPeers and at == lastPrunedAt then return end
    lastPrunedPeers, lastPrunedAt = b.peers, at
    local cutoff, name, t = at - PEER_TTL, nil, nil
    for name, t in pairs(b.peers) do
        if type(t) ~= "number" or t < cutoff then
            b.peers[name] = nil
        end
    end
end

local function rememberPeer(name)
    if GW.Compat and GW.Compat.Plain then name = GW.Compat.Plain(name) end
    if type(name) ~= "string" or name == "" then return end
    if samePlayer(name, playerName()) then return end
    local b = bucket()
    if not b then return end
    b.peers = b.peers or {}
    prunePeers(b)
    b.peers[name] = now()
end

function Sync.PeerCount()
    local b = bucket()
    if not b or type(b.peers) ~= "table" then return 0 end
    prunePeers(b)
    local n, name, t, cutoff = 0, nil, nil, now() - 15 * 60
    for name, t in pairs(b.peers) do
        if type(t) == "number" and t >= cutoff then
            n = n + 1
        end
    end
    return n
end

function Sync.Status()
    -- Recompute from last send attempt and peer table.
    if lastStatus == Sync.STATUS_UNAVAILABLE then
        return lastStatus, lastReason
    end
    local n = Sync.PeerCount()
    if n > 0 then
        lastStatus = Sync.STATUS_SHARING
        return lastStatus, n
    end
    if lastStatus == Sync.STATUS_WAITING or lastStatus == Sync.STATUS_LOCAL then
        return lastStatus, lastReason
    end
    return Sync.STATUS_LOCAL, lastReason
end

function Sync.StatusText()
    if next(unsentRequests) then return "Some help requests are saved here but could not be shared." end
    local L = GW.L or {}
    local st, extra = Sync.Status()
    if st == Sync.STATUS_UNAVAILABLE then
        return L.SYNC_UNAVAILABLE or "Addon messages aren't available on this client. Activities and requests stay on this character."
    end
    if st == Sync.STATUS_SHARING then
        local n = tonumber(extra) or Sync.PeerCount()
        return GW.Plural(n, "SYNC_SHARING1", "SYNC_SHARING", "Sharing with %d other Guild Gate user in the guild.", "Sharing with %d other Guild Gate users in the guild.")
    end
    if st == Sync.STATUS_WAITING then
        return L.SYNC_WAITING or "Local so far — waiting for another Guild Gate user in the guild to answer."
    end
    return L.SYNC_LOCAL or "Saved on this account. Will share when another Guild Gate user is in the guild."
end

local function setUnavailable(reason)
    lastStatus = Sync.STATUS_UNAVAILABLE
    lastReason = reason
    notify()
end

local function pruneSeen()
    local cutoff, k, t = now() - SEEN_TTL, nil, nil
    for k, t in pairs(seen) do
        if type(t) ~= "number" or t < cutoff then
            seen[k] = nil
        end
    end
end

local function alreadySeen(msg)
    if GW.Compat and GW.Compat.Plain then msg = GW.Compat.Plain(msg) end
    if type(msg) ~= "string" then return true end
    local t = seen[msg]
    if t and (now() - t) < SEEN_TTL then
        return true
    end
    return false
end

local seenSincePrune = 0
local function markSeen(msg)
    if GW.Compat and GW.Compat.Plain then msg = GW.Compat.Plain(msg) end
    if type(msg) ~= "string" then return end
    seen[msg] = now()
    -- pruneSeen existed but was never called, so expired keys sat forever.
    seenSincePrune = seenSincePrune + 1
    if seenSincePrune >= 16 then
        seenSincePrune = 0
        pruneSeen()
    end
end

-- Truncate an already-escaped field without leaving a dangling '\'.
local function safeTrunc(s, room)
    if type(s) ~= "string" then s = tostring(s or "") end
    if room <= 0 then return "" end
    if #s <= room then return s end
    local t = s:sub(1, room)
    if t:sub(-1) == "\\" then
        t = t:sub(1, #t - 1)
    end
    return t
end

local function packed(parts)
    return table.concat(parts, "|")
end

-- Fit already-escaped fields into the cap. Shrinks from the last field
-- backward, never touching proto, op, id or rev (the first four).
-- Returns nil if the protected prefix itself cannot fit — callers must
-- not send a truncated, unreadable message.
local function pack(fields, keep)
    keep = keep or {}
    local cap = (GW.Compat and GW.Compat.MAX_MESSAGE) or 255
    local i, parts = 1, {}
    for i = 1, #fields do
        parts[i] = esc(fields[i])
    end
    local msg = packed(parts)
    if #msg <= cap then return msg end
    local protected = math.min(4, #parts)
    for i = #parts, protected + 1, -1 do
        if #packed(parts) <= cap then return packed(parts) end
        if keep[i] then
            -- Short fields that must survive (the start time) are never
            -- trimmed; the text before them shrinks instead.
        else
        local prefix = table.concat(parts, "|", 1, i - 1) .. "|"
        local suffixLen = 0
        if i < #parts then
            suffixLen = 1 + #table.concat(parts, "|", i + 1)
        end
        local room = cap - #prefix - suffixLen
        if room < 0 then
            parts[i] = ""
        else
            parts[i] = safeTrunc(parts[i], room)
        end
        end
    end
    msg = packed(parts)
    if #msg <= cap then return msg end
    return nil
end

local function clock()
    if GetTime then
        local ok, v = pcall(GetTime)
        if ok and type(v) == "number" then return v end
    end
    return now()
end

-- credit: seconds a timer we scheduled was asked to wait. The client
-- only fires it after at least that long, so it is always safe to
-- count; it also keeps the bucket honest on a frozen test clock.
local function refill(credit)
    local t = clock()
    if refillAt == nil then refillAt = t end
    local dt = t - refillAt
    if dt < 0 then dt = 0 end
    if credit and credit > dt then dt = credit end
    refillAt = t
    tokens = math.min(MSG_BURST, tokens + dt * MSG_RATE)
    byteTokens = math.min(BYTE_BURST, byteTokens + dt * BYTE_RATE)
end

local function later(seconds, fn)
    if not ensureGuild() then return false end
    if not windowOpen() then return false end
    if GW.Compat and GW.Compat.After then
        local epoch = timerEpoch
        GW.Compat.After(seconds, function()
            if not ensureGuild() or epoch ~= timerEpoch or not windowOpen() then return end
            fn()
        end)
        return true
    end
    return false
end

-- 0.1.0-alpha.40: officer-only data travels on the game's OFFICER
-- addon channel, so only people the game lets into officer chat get it.
local OFFICER_OPS = { E = true, I = true }
Sync.OFFICER_OPS = OFFICER_OPS
local function channelFor(msg)
    local op = type(msg) == "string" and msg:match("^%d+|(%a)|")
    if op and OFFICER_OPS[op] then return "OFFICER" end
    return "GUILD"
end
Sync._ChannelFor = channelFor

local function approvalRequestFields(id, request)
    local A = GW.Data.Activities
    return { Sync.PROTO, "j", id, string.format("%.0f", request.seq), request.action,
        request.role or "", request.status == "tentative" and "t" or "", A.CleanNote(request.note) or "" }
end

local function replayRealm()
    local compat = GW.Compat
    if compat and compat.CallNamed then return compat.CallNamed("GetRealmName") end
    if compat and compat.GetRealmName then return compat.GetRealmName() end
end

-- Keep replay IDs outside the send queue. Normal traffic can take the
-- next token, and a saved request is checked again before each send.
local function nextApprovalReplay()
    if not approvalReplay or not canSend() then return nil end
    local A = GW.Data and GW.Data.Activities
    if not (A and A.MyApprovalRequest) then return nil end
    local replay, b = approvalReplay, bucket()
    if replay.owner ~= playerName() or replay.realm ~= replayRealm()
        or (replay.bucket and replay.bucket ~= b) then
        if replay.message then tries[replay.message] = nil end
        approvalReplay = false
        return nil
    end
    if not replay.index then
        if not (b and type(b.activities) == "table") then return nil end
        replay.bucket = b
        for id in pairs(b.activities) do
            if A.MyApprovalRequest(id) then replay[#replay + 1] = id end
        end
        replay.index = 1
    end
    while replay.index <= #replay do
        local id = replay[replay.index]
        local request = A.MyApprovalRequest(id)
        local msg = request and pack(approvalRequestFields(id, request))
        if replay.message and replay.message ~= msg then tries[replay.message] = nil end
        replay.message = msg
        if msg then return msg end
        replay.index = replay.index + 1
    end
    approvalReplay = false
end

local pump
pump = function(credit)
    if not ensureGuild() then return end
    if sending then return end
    if not windowOpen() then return end
    while #queue < MAX_QUEUE and snapshotFirst <= snapshotLast do
        local msg = snapshotQueue[snapshotFirst]
        queue[#queue + 1] = msg
        snapshotQueue[snapshotFirst], snapshotPending[msg] = nil, nil
        snapshotFirst = snapshotFirst + 1
    end
    if snapshotFirst > snapshotLast then snapshotFirst, snapshotLast = 1, 0 end
    local fromReplay = #queue == 0
    local msg = queue[1] or nextApprovalReplay()
    if not msg then return end
    refill(credit)
    local need = #msg
    if tokens < 1 or byteTokens < need then
        local wait = math.max((1 - tokens) / MSG_RATE, (need - byteTokens) / BYTE_RATE, 0.05)
        sending = true
        if not later(wait, function()
            sending = false
            pump(wait)
        end) then
            sending = false
        end
        return
    end
    sending = true
    if not fromReplay then table.remove(queue, 1) end
    local ok, reason = false, "unavailable"
    if GW.Compat and GW.Compat.SendAddonMessage then
        ok, reason = GW.Compat.SendAddonMessage(GW.PREFIX, msg, channelFor(msg))
    end
    local delay = PUMP_INTERVAL
    local retry = false
    if not ok then
        if reason == "size" then
            -- Drop this message; do not mark the whole channel dead.
            tries[msg] = nil
        elseif reason == "unavailable" then
            tries[msg] = nil
            setUnavailable(reason)
        else
            -- Throttled, "not in a guild" for a moment, or a client
            -- error: back off and retry this same message.
            local n = (tries[msg] or 0) + 1
            if n < MAX_TRIES then
                tries[msg] = n
                retry = true
                if not fromReplay then table.insert(queue, 1, msg) end
                delay = 0.5 * (2 ^ (n - 1))
            else
                tries[msg] = nil
                lastReason = reason
            end
        end
    else
        tries[msg] = nil
        tokens = tokens - 1
        byteTokens = byteTokens - need
        sentLog[#sentLog + 1] = msg
        -- Test helper and in-memory log: keep a short ring, not an
        -- unbounded list of every message this session.
        while #sentLog > 32 do
            table.remove(sentLog, 1)
        end
        if lastStatus ~= Sync.STATUS_SHARING then
            lastStatus = Sync.STATUS_WAITING
        end
        if Sync.OnSent then pcall(Sync.OnSent, msg) end
    end
    if fromReplay and not retry and approvalReplay then
        approvalReplay.index = approvalReplay.index + 1
        approvalReplay.message = nil
    end
    if not later(delay, function()
        sending = false
        pump(delay)
    end) then
        sending = false
    end
end

local function enqueue(msg)
    if not ensureGuild() then return false, "no-guild" end
    if type(msg) ~= "string" or msg == "" then return false end
    local cap = (GW.Compat and GW.Compat.MAX_MESSAGE) or 255
    -- Never blindly truncate: a mid-message cut corrupts the record.
    if #msg > cap then
        return false, "size"
    end
    local i
    for i = 1, #queue do
        if queue[i] == msg then
            return true, "queued"
        end
    end
    if #queue >= MAX_QUEUE then
        return false, "queue"
    end
    local ok, reason = canSend()
    if not ok then
        if reason == "unavailable" then setUnavailable(reason) end
        return false
    end
    queue[#queue + 1] = msg
    pump()
    return true
end

-- Comma list that keeps empty entries ("a,,b" -> {"a","","b"}).
local function splitKeep(csv)
    local out, rest = {}, csv or ""
    if rest == "" then return out end
    while true do
        local comma = rest:find(",", 1, true)
        if not comma then out[#out + 1] = rest; break end
        out[#out + 1] = rest:sub(1, comma - 1)
        rest = rest:sub(comma + 1)
    end
    return out
end
Sync._SplitKeep = splitKeep

local function needsText(n)
    if type(n) ~= "table" then return "" end
    return string.format("%d,%d,%d", tonumber(n.tank) or 0, tonumber(n.healer) or 0, tonumber(n.damage) or 0)
end

local encodeC
function Sync.EncodeActivity(act, op)
    -- One value only (callers pass it straight on as a message).
    return (encodeC(act, op))
end

encodeC = function(act, op)
    act = act or {}
    op = op or "C"
    if op == "X" then
        return pack({ Sync.PROTO, "X", act.id or "", act.rev or 1, act.author or "" })
    end
    local approval = act.approvalRequired == true
    -- Approval-only activities are invisible to older releases. They
    -- cannot misrepresent requests as confirmed seats.
    if approval and not samePlayer(act.author, playerName()) then return nil end
    -- Names stay bare so older peers (alpha.12–14) still parse the
    -- signup list. Optional roles travel in a trailing field they ignore.
    local signups = act.signups or {}
    local csv, roles, stats, notes, i = {}, {}, {}, {}, 1
    local A = GW.Data and GW.Data.Activities
    for i = 1, #signups do
        local n, r = signups[i], ""
        if A and A.SignupName then
            n = A.SignupName(signups[i])
            r = A.SignupRole(signups[i]) or ""
        elseif type(signups[i]) == "table" then
            n = signups[i].name or ""
            r = signups[i].role or ""
        end
        if type(n) == "string" and n ~= "" then
            local idx = #csv + 1
            csv[idx] = n
            roles[idx] = r
            local st, nt = nil, nil
            if type(signups[i]) == "table" then st, nt = signups[i].status, signups[i].note end
            stats[idx] = (st == "tentative") and "t" or ""
            nt = (A and A.CleanNote and A.CleanNote(nt)) or ""
            notes[idx] = nt
        end
    end
    local function fields(k)
        local function first(t)
            local o, j = {}, nil
            for j = 1, k do o[j] = t[j] end
            return table.concat(o, ",")
        end
        return {
            Sync.PROTO, approval and "c" or "C",
            act.id or "",
            act.rev or 1,
            act.kind or "events",
            act.capacity or 0,
            act.state or "open",
            act.author or "",
            act.when or "",
            act.title or "",
            act.where or "",
            first(csv),
            act.description or "",
            first(roles),
            -- 0.1.0-alpha.35: realm epoch start, or "" for free-text times.
            -- Older peers ignore trailing fields; it is never trimmed.
            (GW.Time and GW.Time.Sanitize and GW.Time.Sanitize(act.startAt)) or "",
            -- 0.1.0-alpha.36: size, level range, roles needed, weekly,
            -- tentative flags; sign-up notes (trimmed first); and the
            -- full sign-up count, so a raid list too long for one
            -- message is known to continue in "S" parts.
            tonumber(act.size) or "",
            (act.levelMin or act.levelMax) and ((act.levelMin or "") .. "-" .. (act.levelMax or "")) or "",
            needsText(act.needs),
            (act.recur == "weekly") and ("w" .. ((act.series and act.series ~= act.id) and (":" .. act.series) or "")) or "",
            first(stats),
            first(notes),
            #csv,
            -- Older clients ignore this optional organizer confirmation.
            (samePlayer(act.author, playerName()) and act.completedAt) or nil,
        }
    end
    -- Whole names only: as many sign-ups as fit with the title intact.
    local keep = { [5] = true, [6] = true, [7] = true, [8] = true, [21] = true, [9] = true, [10] = true, [11] = true, [12] = true, [14] = true, [15] = true, [16] = true,
        [17] = true, [18] = true, [19] = true, [20] = true, [22] = true, [23] = true }
    local k
    for k = #csv, 0, -1 do
        local msg = pack(fields(k), keep)
        if msg then return msg, k, #csv end
    end
    keep[9], keep[10], keep[11] = nil, nil, nil
    return pack(fields(0), keep), 0, #csv
end

-- 0.1.0-alpha.36: the whole sign-up list in parts, for raids:
-- 1|S|id|rev|part|parts|name~role~t~note^name~role~~^...
Sync.SIGNUP_CHUNK = 190
function Sync.SignupMessages(act)
    local out = {}
    if type(act) ~= "table" or type(act.signups) ~= "table" then return out end
    local A = GW.Data and GW.Data.Activities
    local entries, i = {}, nil
    for i = 1, #act.signups do
        local s = A and A.ParseSignup(act.signups[i])
        if s and s.name ~= "" then
            entries[#entries + 1] = s.name .. "~" .. (s.role or "") .. "~" .. ((s.status == "tentative") and "t" or "")
                .. "~" .. (s.note or "")
        end
    end
    local chunks, cur = {}, ""
    local opcode = act.approvalRequired and "f" or "S"
    local keep = { [5] = true, [6] = true, [7] = true }
    -- Reserve three digits for part counts and measure escaped wire bytes.
    -- A chunk is whole entries, never a cropped name, role or note.
    for i = 1, #entries do
        local candidate = cur == "" and entries[i] or (cur .. "^" .. entries[i])
        if not pack({ Sync.PROTO, opcode, act.id or "", act.rev or 1, 999, 999, candidate }, keep) then
            if cur ~= "" then chunks[#chunks + 1] = cur end
            cur = entries[i]
            if not pack({ Sync.PROTO, opcode, act.id or "", act.rev or 1, 999, 999, cur }, keep) then return {} end
        else cur = candidate end
    end
    if cur ~= "" then chunks[#chunks + 1] = cur end
    for i = 1, #chunks do
        local m = pack({ Sync.PROTO, opcode, act.id or "", act.rev or 1, i, #chunks, chunks[i] }, keep)
        if m then out[#out + 1] = m end
    end
    return out
end

-- The activity, plus the rest of a long sign-up list.
function Sync.ActivityMessages(act, op)
    local msg, k, n = encodeC(act, op)
    if not msg then return {} end
    local out = { msg }
    if (op or "C") == "C" and k and n and k < n then
        local extra, i = Sync.SignupMessages(act), nil
        for i = 1, #extra do out[#out + 1] = extra[i] end
    end
    return out
end

function Sync.EncodeJoin(id, name, op, role, status, note)
    op = op or "J"
    if op == "J" and ((status and status ~= "") or (note and note ~= "")) then
        -- 0.1.0-alpha.36: status ("t" = tentative, "c" = confirmed) and
        -- a short note ride after the role; older peers read the role.
        local A = GW.Data and GW.Data.Activities
        local nt = (A and A.CleanNote and A.CleanNote(note)) or ""
        return pack({ Sync.PROTO, "J", id or "", name or "", role or "", (status == "tentative") and "t" or "c", nt })
    end
    if op == "J" and role and role ~= "" then
        return pack({ Sync.PROTO, "J", id or "", name or "", role })
    end
    return pack({ Sync.PROTO, op, id or "", name or "" })
end

local function requestFields(req, op)
    req = req or {}
    op = op or "R"
    if op == "K" then
        return { Sync.PROTO, "K", req.id or "", req.rev or 1, req.author or "" }
    end
    local offers, i = {}, 1
    if type(req.offers) == "table" then
        for i = 1, #req.offers do
            local o = req.offers[i]
            local n = type(o) == "table" and o.name or o
            local st = type(o) == "table" and (o.state or "offered") or "offered"
            if n then offers[#offers + 1] = n .. ":" .. st end
        end
    end
    return {
        Sync.PROTO, "R",
        req.id or "",
        req.rev or 1,
        req.category or "other",
        req.state or "open",
        req.author or "",
        req.title or "",
        req.window or "",
        req.accepted or "",
        table.concat(offers, ","),
        req.description or "",
        -- 0.1.0-alpha.37: end time and the crafter asked (kept whole;
        -- the description shrinks first when the message is full).
        req.expires and tostring(req.expires) or "",
        req.target or "",
    }
end

-- Exact request serialization: never shorten stored text or offers to fit.
local function requestBody(req, op)
    local fields = requestFields(req, op)
    for i = 1, #fields do fields[i] = esc(fields[i]) end
    return packed(fields)
end
function Sync.EncodeRequest(req, op)
    local body = requestBody(req, op)
    if #body <= ((GW.Compat and GW.Compat.MAX_MESSAGE) or 255) then return body end
    return nil, "size"
end

-- Integrity token separates snapshots with the same id/revision but different
-- contents. This is a corruption check, not authentication; sender authority
-- remains the store's responsibility after the complete record is assembled.
local function requestToken(body)
    local hash = 0
    for i = 1, #body do hash = (hash * 131 + body:byte(i)) % 4294967291 end
    return tostring(#body) .. "." .. string.format("%.0f", hash)
end
function Sync.RequestMessages(req, op)
    local body = requestBody(req, op)
    local cap = (GW.Compat and GW.Compat.MAX_MESSAGE) or 255
    if #body <= cap then return { body } end
    if (op and op ~= "R") or #body > REQUEST_MAX_BYTES or #(req.offers or {}) > 200 then return nil, "size" end
    local chunks, pos, token = {}, 1, requestToken(body)
    local prefix = packed({ esc(Sync.PROTO), "u", esc(req.id), esc(req.rev or 1), token }) .. "|"
    -- Reserve three digits for each part number, as in the original envelope.
    local room = cap - #prefix - #"999|999|"
    if room < 1 then return nil, "size" end
    while pos <= #body do
        local take = math.min(200, room, #body - pos + 1)
        local payload = esc(body:sub(pos, pos + take - 1))
        if #payload > room then
            -- Escaping a longer prefix cannot shorten it. Find the largest fit.
            local low, high = 0, take - 1
            while low < high do
                local mid = math.floor((low + high + 1) / 2)
                if #esc(body:sub(pos, pos + mid - 1)) <= room then
                    low = mid
                else
                    high = mid - 1
                end
            end
            take = low
            payload = esc(body:sub(pos, pos + take - 1))
        end
        if take == 0 or #chunks >= REQUEST_MAX_PARTS then return nil, "size" end
        chunks[#chunks + 1] = payload
        pos = pos + take
    end
    local out = {}
    for i = 1, #chunks do
        out[i] = prefix .. i .. "|" .. #chunks .. "|" .. chunks[i]
    end
    return out
end

function Sync.EncodeOffer(id, name, op)
    return pack({ Sync.PROTO, op or "O", id or "", name or "" })
end

function Sync.EncodeHello(requestId)
    -- alpha.34: the version rides in a trailing field older peers ignore.
    local fields = { Sync.PROTO, "Q", playerName() or "", GW.VERSION or "" }
    if requestId then fields[5] = requestId end
    return pack(fields)
end

-- Version compare: "0.1.0-alpha.34" < "0.1.0-beta.1" < "0.1.0".
-- Returns -1, 0, 1, or nil when either side is not a version.
local STAGE = { alpha = 1, beta = 2, rc = 3 }
local function parseVersion(v)
    if GW.Compat and GW.Compat.Plain then v = GW.Compat.Plain(v) end
    if type(v) ~= "string" then return nil end
    local a, b, c, rest = v:match("^(%d+)%.(%d+)%.(%d+)(.*)$")
    if not a then return nil end
    local stage, parts = 4, {}
    if rest ~= "" then
        local st, suffix = rest:match("^%-(%a+)(.*)$")
        stage = st and STAGE[string.lower(st)] or nil
        if not stage then return nil end
        if suffix ~= "" then
            if suffix:sub(1, 1) == "." then suffix = suffix:sub(2) end
            if suffix == "" or suffix:find("[^%d%.]") or suffix:find("..", 1, true)
                or suffix:sub(-1) == "." then return nil end
            for n in suffix:gmatch("%d+") do parts[#parts + 1] = tonumber(n) end
        end
    end
    local out = { tonumber(a), tonumber(b), tonumber(c), stage }
    for i = 1, #parts do out[#out + 1] = parts[i] end
    return out
end

function Sync.CompareVersions(x, y)
    local a, b = parseVersion(x), parseVersion(y)
    if not a or not b then return nil end
    for i = 1, math.max(#a, #b) do
        local av, bv = a[i] or 0, b[i] or 0
        if av < bv then return -1 end
        if av > bv then return 1 end
    end
    return 0
end

-- Remember who runs which version; tell the player once per session
-- when a guildmate runs a newer Guild Gate.
function Sync.NotePeerVersion(name, version)
    if GW.Compat and GW.Compat.Plain then
        name = GW.Compat.Plain(name)
        version = GW.Compat.Plain(version)
    end
    if type(name) ~= "string" or name == "" then return end
    if type(version) ~= "string" or version == "" or #version > 32 then return end
    peerInfo[name] = { version = version, at = now() }
    local cmp = Sync.CompareVersions(version, GW.VERSION)
    if cmp == 1 and not newerNoticed then
        newerNoticed = version
        local L = GW.L or {}
        if GW.Print then
            GW.Print(string.format(L.SYNC_NEWER or "%s has a newer Guild Gate (%s). Sharing still works; update when you can.", name, version))
        end
        notify()
    end
end

function Sync.PeerVersion(name)
    local i = peerInfo[name]
    return i and i.version or nil
end

function Sync.NewerVersionSeen()
    return newerNoticed or nil
end

-- Extra wire ops (the sharing check). fn(parts, sender, isSelf).
function Sync.RegisterOp(op, fn)
    if type(op) == "string" and type(fn) == "function" then
        opHandlers[op] = fn
    end
end

-- A co-host packet contains only structured fields. Truncating any of
-- them could invalidate an identity, guild, action or revision.
local function packRaw(fields)
    local op = fields[2]
    if op ~= "b" and op ~= "x" and op ~= "l" and op ~= "HO" and op ~= "HR"
        and op ~= "HC" and op ~= "HA" then return pack(fields) end
    local keep = {}
    for i = 5, #fields do keep[i] = true end
    return pack(fields, keep)
end

-- Send a raw, already-packed body through the throttled queue.
function Sync.SendRaw(fields)
    local msg = packRaw(fields)
    if not msg then return false, "size" end
    return enqueue(msg)
end

-- A short answer to someone else's sharing check. Guildmates must be
-- able to answer while their window is closed, so this bypasses the
-- queue (which waits for an open window) but still spends from the
-- same token bucket. No retries: if the game is busy the answer is
-- dropped and the asker simply sees "not answered". The check caps
-- answers at a few per minute.
function Sync.SendReply(fields)
    local msg = pack(fields)
    if not msg then return false, "size" end
    refill()
    if tokens < 1 or byteTokens < #msg then return false, "throttle" end
    local ok, reason = false, "unavailable"
    if GW.Compat and GW.Compat.SendAddonMessage then
        ok, reason = GW.Compat.SendAddonMessage(GW.PREFIX, msg, "GUILD")
    end
    if not ok then return false, reason end
    tokens = tokens - 1
    byteTokens = byteTokens - #msg
    sentLog[#sentLog + 1] = msg
    while #sentLog > 32 do table.remove(sentLog, 1) end
    if Sync.OnSent then pcall(Sync.OnSent, msg) end
    return true
end

function Sync.BroadcastActivity(act, op)
    local list, ok, i = Sync.ActivityMessages(act, op), false, nil
    for i = 1, #list do
        local r = enqueue(list[i])
        if i == 1 then ok = r end
    end
    return ok
end

function Sync.BroadcastApprovalRequest(id, request)
    return Sync.SendRaw(approvalRequestFields(id, request))
end

function Sync.BroadcastApprovalDecision(id, name, seq, decision)
    return Sync.SendRaw({ Sync.PROTO, "d", id, name, string.format("%.0f", seq), decision })
end

function Sync.BroadcastJoin(id, name, op, role, status, note)
    -- Always send status for a 0.1.0-alpha.36 join so a guildmate who
    -- switches from tentative to going is heard.
    if op == "J" and status == nil and note == nil then status = "c" end
    return enqueue(Sync.EncodeJoin(id, name, op, role, status, note))
end

local function requestMessages(req, op)
    local messages, reason = Sync.RequestMessages(req, op)
    local id = req and req.id
    if id and not messages then
        if not unsentRequests[id] and GW.Print then
            GW.Print("Help request saved here, but not shared: it exceeds the safe sharing limit. Nothing has been removed.")
        end
        unsentRequests[id] = true
        notify()
    elseif id and unsentRequests[id] then
        unsentRequests[id] = nil
        notify()
    end
    return messages, reason
end
function Sync.BroadcastRequest(req, op)
    if not ensureGuild() then return false, "no-guild" end
    local messages, reason = requestMessages(req, op)
    if not messages then return false, reason end
    local available, why = canSend()
    if not available then return false, why end
    -- Stage the whole set before pumping. The active queue has 64 slots;
    -- a complete large request must not lose its tail at that boundary.
    for i = 1, #messages do
        if not queueSnapshot(messages[i]) then return false, "queue" end
    end
    pump()
    return true, "queued"
end

function Sync.BroadcastOffer(id, name, op)
    return enqueue(Sync.EncodeOffer(id, name, op))
end

-- 0.1.0-alpha.37: my professions (summary), and the recipe lists of the
-- professions that just changed (at most 24 parts each; anyone missing
-- the rest asks with "Z").
function Sync.BroadcastCrafting(profKeys)
    local Cr = GW.Data and GW.Data.Crafting
    if not (Cr and Cr.SummaryFields) then return false end
    local f = Cr.SummaryFields(playerName())
    local m = f and pack(f)
    if not m then return false end
    local ok = enqueue(m)
    local i, j
    for i = 1, #(profKeys or {}) do
        local list = Cr.ChunkFields(playerName(), profKeys[i])
        for j = 1, math.min(#list, 24) do
            local mm = pack(list[j])
            if mm then enqueue(mm) end
        end
    end
    return ok
end

function Sync.AskRecipes(owner, key, hash, cursor)
    local m = pack({ Sync.PROTO, "Z", owner or "", key or "", hash or "", cursor or 1 })
    if not m then return false end
    return enqueue(m)
end

-- 0.1.0-alpha.38: the officers' welcome card.
function Sync.BroadcastWelcome()
    local Wd = GW.Data and GW.Data.Welcome
    if not (Wd and Wd.Messages) then return false end
    local list, ok, i = Wd.Messages(), false, nil
    for i = 1, #list do
        local m = pack(list[i])
        if m and enqueue(m) and i == 1 then ok = true end
    end
    return ok
end

-- 0.1.0-alpha.39: Guild Hall (trophies "V", spotlight "M", the
-- getting-started list "B"); all only accepted from an officer.
local function sendList(list)
    local ok, i = false, nil
    for i = 1, #(list or {}) do
        local m = pack(list[i])
        if m and enqueue(m) and i == 1 then ok = true end
    end
    return ok
end

function Sync.BroadcastTodo(rec)
    local Td = GW.Data and GW.Data.Todo
    if not (Td and Td.Message) then return false end
    local f = Td.Message(rec)
    if not f then return false end
    return sendList({ f })
end

function Sync.BroadcastAttendance(actId)
    local At = GW.Data and GW.Data.Attendance
    if not (At and At.Messages) then return false end
    return sendList(At.Messages(actId))
end

function Sync.BroadcastRules()
    local Ru = GW.Data and GW.Data.GuildRules
    if not (Ru and Ru.Message) then return false end
    local f = Ru.Message()
    if not f then return false end
    return sendList({ f })
end

-- 0.1.0-alpha.41: polls "o", votes "v", mentors "m", pairings "k",
-- recruitment "r" (all on the guild channel).
local function sendOne(f) if not f then return false end return sendList({ f }) end
function Sync.BroadcastPoll(p)
    local P = GW.Data and GW.Data.Polls
    return P and sendOne(P.Message(p)) or false
end
function Sync.BroadcastVotes(id, name)
    local P = GW.Data and GW.Data.Polls
    if not P then return false end
    return sendList(P.VoteMessages(id, name))
end
function Sync.BroadcastMentor(e)
    local Mn = GW.Data and GW.Data.Mentors
    return Mn and sendOne(Mn.Message(e)) or false
end
function Sync.BroadcastPair(r)
    local Mn = GW.Data and GW.Data.Mentors
    return Mn and sendOne(Mn.PairMessage(r)) or false
end
function Sync.BroadcastRecruit()
    local Rc = GW.Data and GW.Data.Recruit
    return Rc and sendOne(Rc.Message()) or false
end

-- 0.1.0-alpha.42: organizer recaps "s" and thanks "h" (guild channel).
function Sync.BroadcastRecap(r)
    local Rp = GW.Data and GW.Data.Recaps
    return Rp and sendOne(Rp.Message(r)) or false
end
function Sync.BroadcastThanks(r)
    local Th = GW.Data and GW.Data.Thanks
    return Th and sendOne(Th.Message(r)) or false
end

function Sync.BroadcastTrophy(rec)
    local T = GW.Data and GW.Data.Trophies
    if not (T and T.Message) then return false end
    local f = T.Message(rec)
    if not f then return false end
    return sendList({ f })
end

function Sync.BroadcastSpotlight()
    local Sp = GW.Data and GW.Data.Spotlight
    if not (Sp and Sp.Message) then return false end
    local f = Sp.Message()
    if not f then return false end
    return sendList({ f })
end

function Sync.BroadcastOnboarding()
    local O = GW.Data and GW.Data.Onboarding
    if not (O and O.Messages) then return false end
    return sendList(O.Messages())
end

function Sync.BroadcastWishlist()
    local Wl = GW.Data and GW.Data.Wishlist
    if not (Wl and Wl.Messages) then return false end
    local list, ok, i = Wl.Messages(playerName()), false, nil
    for i = 1, #list do
        local m = pack(list[i])
        if m and enqueue(m) and i == 1 then ok = true end
    end
    return ok
end

-- True when the record's author is online and already known as a GW
-- peer, so they will send their own records in response to a hello.
local function authorWillDump(author)
    if type(author) ~= "string" or author == "" then return false end
    if samePlayer(author, playerName()) then return true end
    local b = bucket()
    if not (b and type(b.peers) == "table") then return false end
    local name, t, cutoff = nil, nil, now() - 15 * 60
    local known = false
    for name, t in pairs(b.peers) do
        if samePlayer(name, author) and type(t) == "number" and t >= cutoff then
            known = true
            break
        end
    end
    if not known then return false end
    if GW.Data and GW.Data.Members and GW.Data.Members.Get then
        local m = GW.Data.Members.Get(author)
        if m and m.online then return true end
        return false
    end
    return true
end

local function shouldDumpRecord(rec, authorOnline)
    if type(rec) ~= "table" then return false end
    if samePlayer(rec.author, playerName()) then return true end
    if rec.approvalRequired then return false end
    local author = rec.author or ""
    if authorOnline[author] == nil then authorOnline[author] = authorWillDump(author) end
    return not authorOnline[author]
end

-- Stage a snapshot without losing later records at the active queue cap.
-- One snapshot is pending at a time; duplicates already queued are skipped.
queueSnapshot = function(msg)
    if not ensureGuild() then return false, "no-guild" end
    if type(msg) ~= "string" or msg == "" then return false end
    if #msg > ((GW.Compat and GW.Compat.MAX_MESSAGE) or 255) then return false end
    if not canSend() then return false end
    for i = 1, #queue do if queue[i] == msg then return true end end
    if snapshotPending[msg] then return true end
    snapshotLast = snapshotLast + 1
    snapshotQueue[snapshotLast], snapshotPending[msg] = msg, true
    return true
end

-- Preflight a small transaction before staging any of its messages. The
-- existing paced snapshot queue preserves order beyond the active queue cap.
-- This is local queue admission, not a claim of delivery to another player.
function Sync.SendControlBatch(items)
    if type(items) ~= "table" or #items == 0 or #items > 256
        or not ensureGuild() or not canSend() then return false end
    local messages = {}
    local cap = (GW.Compat and GW.Compat.MAX_MESSAGE) or 255
    for i, item in ipairs(items) do
        local msg = type(item) == "table" and packRaw(item) or item
        if type(msg) ~= "string" or msg == "" or #msg > cap then return false end
        messages[i] = msg
    end
    for _, msg in ipairs(messages) do
        if not queueSnapshot(msg) then return false end
    end
    pump()
    return true
end

local function dumpAll(force)
    -- A new hello must not restart a partly sent snapshot and starve its tail.
    if snapshotFirst <= snapshotLast then return true, "pending" end
    if not force and lastDumpAt > 0 and (now() - lastDumpAt) < DUMP_COOLDOWN then
        return false, "cooldown"
    end
    lastDumpAt = now()
    local n, authorOnline = 0, {}
    if GW.Data and GW.Data.Activities and GW.Data.Activities.Query then
        local acts = GW.Data.Activities.Query({ includeCancelled = true }) or {}
        local i
        for i = 1, #acts do
            local A = GW.Data.Activities
            local cohosts = GW.Data.Cohosts
            local grant = cohosts and cohosts.SnapshotFields(acts[i].id)
            local request = A.MyApprovalRequest and A.MyApprovalRequest(acts[i].id)
            if request then queueSnapshot(pack(approvalRequestFields(acts[i].id, request))) end
            if shouldDumpRecord(acts[i], authorOnline) and not (GW.Data.GuildRules and GW.Data.GuildRules.IsStale(acts[i], "activity")) then
                local list, j = Sync.ActivityMessages(acts[i], "C"), nil
                if queueSnapshot(list[1]) then
                    n = n + 1
                end
                for j = 2, #list do queueSnapshot(list[j]) end
                -- 0.1.0-alpha.36: the roster, when there is one.
                local R = GW.Data and GW.Data.Roster
                if R and R.Messages and acts[i].roster and (tonumber(acts[i].roster.rev) or 0) > 0 then
                    local list, k = R.Messages(acts[i]), nil
                    for k = 1, #list do
                        local m = pack(list[k])
                        if m then queueSnapshot(m) end
                    end
                end
            end
            if grant then queueSnapshot(packRaw(grant)) end
        end
    end
    local handoffs = GW.Data and GW.Data.Handoffs
    if handoffs then
        for _, fields in ipairs(handoffs.SnapshotFields()) do queueSnapshot(packRaw(fields)) end
    end
    -- 0.1.0-alpha.37: my own professions summary and wishlist (each
    -- member shares only their own; recipe lists go on request).
    if GW.Data and GW.Data.Crafting and GW.Data.Crafting.SummaryFields then
        local f = GW.Data.Crafting.SummaryFields(playerName())
        local m = f and (tonumber(f[4]) or 0) > 0 and pack(f)
        if m then queueSnapshot(m) end
    end
    if GW.Data and GW.Data.Wishlist and GW.Data.Wishlist.Messages then
        local list, k = GW.Data.Wishlist.Messages(playerName()), nil
        for k = 1, #list do
            local m = (tonumber(list[k][4]) or 0) > 0 and pack(list[k])
            if m then queueSnapshot(m) end
        end
    end
    -- 0.1.0-alpha.38: officers pass on the welcome card (it is only
    -- accepted from an officer).
    if GW.Data and GW.Data.Welcome and GW.Data.Welcome.Messages and GW.Permissions
        and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() then
        local list, k = GW.Data.Welcome.Messages(), nil
        for k = 1, #list do
            local m = pack(list[k])
            if m then queueSnapshot(m) end
        end
    end
    -- 0.1.0-alpha.39: officers pass on the Guild Hall: trophies, the
    -- spotlight, the getting-started list and the join days they saw.
    if GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() then
        local T, Sp, Ob = GW.Data and GW.Data.Trophies, GW.Data and GW.Data.Spotlight, GW.Data and GW.Data.Onboarding
        local list, k = {}, nil
        local projects = GW.Data and GW.Data.Projects
        if projects then
            for _, fields in ipairs(projects.Messages()) do list[#list + 1] = fields end
        end
        if T and T.Messages then
            local l = T.Messages()
            for k = 1, #l do list[#list + 1] = l[k] end
        end
        if Sp and Sp.Message then
            local m = Sp.Message()
            if m then list[#list + 1] = m end
        end
        if Ob and Ob.Messages then
            local l = Ob.Messages()
            for k = 1, #l do list[#list + 1] = l[k] end
        end
        if Sp and Sp.JoinMessages then
            local l = Sp.JoinMessages()
            for k = 1, #l do list[#list + 1] = l[k] end
        end
        -- 0.1.0-alpha.40: guild rules (guild channel), the to-do board
        -- and attendance (officer channel only).
        local Ru, Td, At = GW.Data and GW.Data.GuildRules, GW.Data and GW.Data.Todo, GW.Data and GW.Data.Attendance
        if Ru and Ru.Message then
            local m = Ru.Message()
            if m then list[#list + 1] = m end
        end
        if Td and Td.Messages then
            local l = Td.Messages()
            for k = 1, #l do list[#list + 1] = l[k] end
        end
        if At and At.AllMessages then
            local l = At.AllMessages()
            for k = 1, #l do list[#list + 1] = l[k] end
        end
        for k = 1, #list do
            local m = pack(list[k])
            if m then queueSnapshot(m) end
        end
    end
    local volunteers = GW.Data and GW.Data.Volunteers
    local profile = volunteers and volunteers.MyMessage()
    if profile then queueSnapshot(pack(profile)) end
    -- 0.1.0-alpha.41: my own polls, votes and mentor entry; officers
    -- also pass on everyone's, the pairings and the recruitment page.
    do
        local P, Mn, Rc = GW.Data and GW.Data.Polls, GW.Data and GW.Data.Mentors, GW.Data and GW.Data.Recruit
        local list, k = {}, nil
        if P and P.AllMessages then for _, m in ipairs(P.AllMessages()) do list[#list + 1] = m end end
        if Mn and Mn.AllMessages then for _, m in ipairs(Mn.AllMessages()) do list[#list + 1] = m end end
        -- 0.1.0-alpha.42: my own recaps and thanks (officers: everyone's).
        local Rp, Th = GW.Data and GW.Data.Recaps, GW.Data and GW.Data.Thanks
        if Rp and Rp.AllMessages then for _, m in ipairs(Rp.AllMessages()) do list[#list + 1] = m end end
        if Th and Th.AllMessages then for _, m in ipairs(Th.AllMessages()) do list[#list + 1] = m end end
        if Rc and Rc.Message and GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() then
            local m = Rc.Message()
            if m then list[#list + 1] = m end
        end
        for k = 1, #list do
            local m = pack(list[k])
            if m then queueSnapshot(m) end
        end
    end
    if GW.Data and GW.Data.Requests and GW.Data.Requests.Query then
        local reqs = GW.Data.Requests.Query({ includeClosed = true }) or {}
        local i
        for i = 1, #reqs do
            if shouldDumpRecord(reqs[i], authorOnline) and not (GW.Data.GuildRules and GW.Data.GuildRules.IsStale(reqs[i], "request")) then
                local messages = requestMessages(reqs[i], "R")
                if messages then
                    for j = 1, #messages do if queueSnapshot(messages[j]) then n = n + 1 end end
                end
            end
        end
    end
    pump()
    return n > 0, n
end

local function scheduleDump()
    if not windowOpen() then deferredDump = true; return end
    if pendingDump then return end
    pendingDump = true
    local name, h, i = playerName() or "z", 0, 1
    for i = 1, #name do
        h = h + string.byte(name, i)
    end
    local stagger = 0.3 + (h % 16) * 0.2
    local epoch = timerEpoch
    local function run()
        if not ensureGuild() or epoch ~= timerEpoch then return end
        pendingDump = false
        if not windowOpen() then deferredDump = true; return end
        dumpAll(false)
    end
    if GW.Compat and GW.Compat.After then
        GW.Compat.After(stagger, run)
    else
        run()
    end
end

function Sync.RequestSnapshot()
    if not ensureGuild() then return false, "no-guild" end
    if approvalReplay == nil then
        approvalReplay = { owner = playerName(), realm = replayRealm() }
    end
    if lastHelloAt > 0 and (now() - lastHelloAt) < HELLO_COOLDOWN then
        return true, "cooldown"
    end
    local helloPrefix = tostring(Sync.PROTO) .. "|Q|"
    for _, message in ipairs(queue) do
        if message:sub(1, #helloPrefix) == helloPrefix then return true, "queued" end
    end
    -- Legacy clients ignore the extra field. Each accepted request has
    -- its own identity, so their ordinary duplicate suppression works.
    local seq = helloSequence + 1
    local ok, reason = enqueue(Sync.EncodeHello(now() .. "." .. seq))
    if ok then helloSequence, lastHelloAt = seq, now() end
    return ok, reason
end

-- Apply a raw message body. Exposed for the harness (two-client
-- simulation) and for the CHAT_MSG_ADDON handler.
local function pruneRequestParts()
    local t = now()
    for key, item in pairs(requestParts) do
        if t - item.started >= REQUEST_TTL then requestParts[key] = nil end
    end
end
local function pendingRequestStats()
    local count, bytes = 0, 0
    for _, item in pairs(requestParts) do count = count + 1; bytes = bytes + item.bytes end
    return count, bytes
end
function Sync._RequestParts()
    pruneRequestParts()
    return pendingRequestStats()
end
local applyOp
local function receiveRequestPart(p, sender)
    pruneRequestParts()
    local id, rev, token = p[3], tonumber(p[4]), p[5]
    local part, total, payload = tonumber(p[6]), tonumber(p[7]), p[8]
    local bytes, checksum
    if type(token) == "string" then bytes, checksum = token:match("^(%d+)%.(%d+)$") end
    bytes, checksum = tonumber(bytes), tonumber(checksum)
    local senderKey = GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(sender)
    if #p ~= 8 or not senderKey or type(id) ~= "string" or #id == 0 or #id > 24
        or id:find("[|\n\r]") or not rev or rev < 1 or rev > 2147483647 or rev ~= math.floor(rev)
        or not bytes or bytes < 1 or bytes > REQUEST_MAX_BYTES or not checksum or checksum >= 4294967291
        or not part or not total or part ~= math.floor(part) or total ~= math.floor(total)
        or part < 1 or part > total or total > REQUEST_MAX_PARTS
        or type(payload) ~= "string" or #payload == 0 or #payload > 255 then return false, "parts" end
    local key = senderKey .. "\n" .. id .. "\n" .. tostring(rev) .. "\n" .. token
    local item = requestParts[key]
    local pending, used = pendingRequestStats()
    if not item then
        if pending >= REQUEST_MAX_PENDING or used + #payload > REQUEST_TOTAL_BYTES then return false, "parts-limit" end
        item = { started = now(), parts = {}, count = 0, bytes = 0, total = total, length = bytes }
        requestParts[key] = item
    elseif item.total ~= total or item.length ~= bytes then
        requestParts[key] = nil
        return false, "parts-conflict"
    end
    if item.parts[part] then
        if item.parts[part] ~= payload then requestParts[key] = nil; return false, "parts-conflict" end
        return true, "part-duplicate"
    end
    if used + #payload > REQUEST_TOTAL_BYTES or item.bytes + #payload > item.length then
        requestParts[key] = nil
        return false, "parts-limit"
    end
    item.parts[part], item.count, item.bytes = payload, item.count + 1, item.bytes + #payload
    if item.count < total then return true, "part-pending" end
    requestParts[key] = nil
    local body = table.concat(item.parts)
    if #body ~= bytes or requestToken(body) ~= token then return false, "parts-integrity" end
    local fields = splitPipe(body)
    if #fields ~= 14 or tonumber(fields[1]) ~= Sync.PROTO or fields[2] ~= "R"
        or fields[3] ~= id or tonumber(fields[4]) ~= rev then return false, "parts-record" end
    local ok, reason = applyOp(fields, sender, "GUILD")
    return ok, ok and "request-complete" or reason
end
applyOp = function(p, sender, channel)
    local op = p[2]
    if op == "u" then return receiveRequestPart(p, sender) end
    if op == "Q" then
        -- A peer (often a late login) is asking for current state.
        -- Do not reply with another Q. Stagger so a login wave does
        -- not make every client send at once.
        lastQAt = now()
        Sync.NotePeerVersion(sender, p[4])
        scheduleDump()
        notify()
        return true, "hello"
    end
    if op == "b" or op == "x" or op == "l" then
        local hosts = GW.Data and GW.Data.Cohosts
        if not hosts then return false, "no-store" end
        if op == "b" then return hosts.ApplyAnnouncement(p,sender) end
        if op == "x" then return hosts.ApplyReply(p,sender) end
        return hosts.ApplyRosterCommand(p,sender)
    end
    if op == "j" or op == "d" then
        local A = GW.Data and GW.Data.Activities
        if not A then return false, "no-store" end
        if op == "j" then
            return A.ReceiveApprovalRequest(p[3], sender, tonumber(p[4]), p[5], p[6], p[7], p[8])
        end
        return A.ApplyApprovalDecision(p[3], sender, p[4], tonumber(p[5]), p[6])
    end
    if op == "C" or op == "c" then
        local csv, roleCsv, signups = p[12] or "", p[14] or "", {}
        local roleList, rest, comma = {}, roleCsv, nil
        if rest ~= "" then
            while true do
                comma = rest:find(",", 1, true)
                if not comma then
                    roleList[#roleList + 1] = rest
                    break
                end
                roleList[#roleList + 1] = rest:sub(1, comma - 1)
                rest = rest:sub(comma + 1)
            end
        end
        if csv ~= "" then
            local name, idx = nil, 0
            for name in string.gmatch(csv, "[^,]+") do
                idx = idx + 1
                local r = roleList[idx] or ""
                if r ~= "" then
                    signups[#signups + 1] = { name = name, role = r }
                else
                    signups[#signups + 1] = name
                end
            end
        end
        local rec = {
            id = p[3],
            rev = tonumber(p[4]) or 1,
            kind = p[5],
            capacity = tonumber(p[6]) or 0,
            state = p[7],
            author = p[8],
            when = p[9],
            title = p[10],
            where = p[11],
            signups = signups,
            description = p[13] or "",
            completedAt = tonumber(p[23]),
            approvalRequired = op == "c",
            totalSignups = tonumber(p[22]),
        }
        -- Field 15 (a35+): the shared start moment. Absent (an older
        -- Guild Gate) leaves ours alone; present but empty or junk
        -- clears it.
        if p[15] ~= nil then
            rec.startAt = (GW.Time and GW.Time.Sanitize and GW.Time.Sanitize(p[15])) or false
        end
        -- Fields 16-21 (a36+). Absent: an older Guild Gate; leave ours.
        if p[16] ~= nil then
            rec.size = tonumber(p[16]) or false
            local lo, hi = tostring(p[17] or ""):match("^(%d*)%-(%d*)$")
            rec.levelMin = tonumber(lo) or false
            rec.levelMax = tonumber(hi) or false
            local nd = splitKeep(p[18] or "")
            rec.needs = { tank = tonumber(nd[1]) or 0, healer = tonumber(nd[2]) or 0, damage = tonumber(nd[3]) or 0 }
            local rc = tostring(p[19] or "")
            if rc:sub(1, 1) == "w" then
                rec.recur = "weekly"
                local series = rc:match("^w:(.+)$")
                rec.series = series or rec.id
            else
                rec.recur = false
            end
            local st, nt = splitKeep(p[20] or ""), splitKeep(p[21] or "")
            local i
            for i = 1, #signups do
                local sgn = signups[i]
                if type(sgn) ~= "table" then sgn = { name = sgn, role = "" }; signups[i] = sgn end
                sgn.status = (st[i] == "t") and "tentative" or nil
                if nt[i] and nt[i] ~= "" then sgn.note = nt[i] end
            end
            rec.extras = true
        end
        if GW.Data and GW.Data.Activities then
            return GW.Data.Activities.ApplyRemote(rec, sender)
        end
        return false, "no-store"
    end
    if op == "S" or op == "f" then
        if not (GW.Data and GW.Data.Activities and GW.Data.Activities.MergeSignups) then return false end
        local list, entry = {}, nil
        for entry in string.gmatch(p[7] or "", "[^%^]+") do
            local n, r, t, nt = entry:match("^([^~]*)~([^~]*)~([^~]*)~(.*)$")
            if n and n ~= "" then
                list[#list + 1] = { name = n, role = r, status = (t == "t") and "tentative" or nil, note = nt ~= "" and nt or nil }
            end
            if #list >= 40 then break end
        end
        if op == "f" then
            return GW.Data.Activities.MergeApprovalSignups(p[3], list, sender, tonumber(p[4]), tonumber(p[5]), tonumber(p[6]))
        end
        return GW.Data.Activities.MergeSignups(p[3], list, sender, tonumber(p[4]))
    end
    if op == "G" then
        if GW.Data and GW.Data.Roster and GW.Data.Roster.ApplyRemote then
            return GW.Data.Roster.ApplyRemote(p, sender)
        end
        return false
    end
    if op == "X" then
        if GW.Data and GW.Data.Activities then
            return GW.Data.Activities.Cancel(p[3], {
                remote = true, rev = tonumber(p[4]), sender = sender,
            })
        end
        return false
    end
    if op == "J" or op == "W" then
        if not (GW.Data and GW.Data.Activities) then return false end
        local id, name = p[3], p[4]
        if not name or name == "" then name = sender end
        if op == "J" then
            local o = { remote = true, name = name, sender = sender, role = p[5] }
            if p[6] ~= nil then
                o.extras = true
                o.status = (p[6] == "t") and "tentative" or nil
                o.note = p[7]
            end
            return GW.Data.Activities.SignUp(id, o)
        end
        return GW.Data.Activities.Withdraw(id, { remote = true, name = name, sender = sender })
    end
    if op == "R" then
        local offers, csv, token = {}, p[11] or "", nil
        if csv ~= "" then
            for token in string.gmatch(csv, "[^,]+") do
                local n, st = token:match("^([^:]+):?(.*)$")
                if n and n ~= "" then
                    offers[#offers + 1] = { name = n, state = (st ~= "" and st) or "offered" }
                end
            end
        end
        local rec = {
            id = p[3],
            rev = tonumber(p[4]) or 1,
            category = p[5],
            state = p[6],
            author = p[7],
            title = p[8],
            window = p[9],
            accepted = p[10] ~= "" and p[10] or nil,
            offers = offers,
            description = p[12] or "",
        }
        -- Fields 13-14 (a37+). Absent: an older Guild Gate; leave ours.
        if p[13] ~= nil then
            rec.expires = tonumber(p[13]) or false
            rec.target = (p[14] ~= nil and p[14] ~= "") and p[14] or false
        end
        if GW.Data and GW.Data.Requests then
            return GW.Data.Requests.ApplyRemote(rec, sender)
        end
        return false, "no-store"
    end
    if op == "K" then
        if GW.Data and GW.Data.Requests then
            -- Trust the addon-channel sender, never the author field
            -- inside the body (that would let anyone forge a close).
            return GW.Data.Requests.Close(p[3], {
                remote = true,
                rev = tonumber(p[4]),
                sender = sender,
            })
        end
        return false
    end
    -- 0.1.0-alpha.37: crafting directory and loot wishlist.
    -- "F" (not "P": P and T belong to the sharing check).
    if op == "F" then
        local Cr = GW.Data and GW.Data.Crafting
        if not (Cr and Cr.ApplySummary) then return false end
        return Cr.ApplySummary(p, sender)
    end
    if op == "Y" then
        local Cr = GW.Data and GW.Data.Crafting
        if not (Cr and Cr.ApplyChunk) then return false end
        return Cr.ApplyChunk(p, sender)
    end
    if op == "Z" then
        local Cr = GW.Data and GW.Data.Crafting
        if not (Cr and Cr.ShouldAnswer) then return false end
        -- Only while our window is open (the queue waits otherwise),
        -- and only lists we hold whole.
        if not windowOpen() then return true, "closed" end
        if Cr.ShouldAnswer(p[3], p[4], p[5], authorWillDump(p[3]) and not samePlayer(p[3], playerName()), tonumber(p[6]) or 1) then
            local list, i = Cr.ChunkFields(p[3], p[4]), nil
            local cursor = math.floor(tonumber(p[6]) or 1)
            if cursor < 1 or cursor > #list then return false, "bad" end
            for i = cursor, math.min(#list, cursor + 11) do
                local m = pack(list[i])
                if m then enqueue(m) end
            end
            return true, "answered"
        end
        return true, "skip"
    end
    if op == "H" then
        local Wd = GW.Data and GW.Data.Welcome
        if not (Wd and Wd.ApplyRemote) then return false end
        return Wd.ApplyRemote(p, sender)
    end
    if op == "E" then
        local Td = GW.Data and GW.Data.Todo
        if not (Td and Td.ApplyRemote) then return false end
        return Td.ApplyRemote(p, sender, channel)
    end
    if op == "I" then
        local At = GW.Data and GW.Data.Attendance
        if not (At and At.ApplyRemote) then return false end
        return At.ApplyRemote(p, sender, channel)
    end
    if op == "g" then
        local Ru = GW.Data and GW.Data.GuildRules
        if not (Ru and Ru.ApplyRemote) then return false end
        return Ru.ApplyRemote(p, sender, channel)
    end
    if op == "o" or op == "v" then
        local P = GW.Data and GW.Data.Polls
        if not P then return false end
        if op == "o" then return P.ApplyRemote(p, sender) end
        return P.ApplyVotes(p, sender)
    end
    if op == "m" or op == "k" then
        local Mn = GW.Data and GW.Data.Mentors
        if not Mn then return false end
        if op == "m" then return Mn.ApplyRemote(p, sender) end
        return Mn.ApplyPair(p, sender)
    end
    if op == "s" then
        local Rp = GW.Data and GW.Data.Recaps
        if not (Rp and Rp.ApplyRemote) then return false end
        return Rp.ApplyRemote(p, sender)
    end
    if op == "h" then
        local Th = GW.Data and GW.Data.Thanks
        if not (Th and Th.ApplyRemote) then return false end
        return Th.ApplyRemote(p, sender)
    end
    if op == "r" then
        local Rc = GW.Data and GW.Data.Recruit
        if not (Rc and Rc.ApplyRemote) then return false end
        return Rc.ApplyRemote(p, sender, channel)
    end
    if op == "n" then
        local volunteers = GW.Data and GW.Data.Volunteers
        if not volunteers then return false, "no-store" end
        return volunteers.ApplyRemote(p, sender)
    end
    if op == "a" then
        local projects = GW.Data and GW.Data.Projects
        if not projects then return false, "no-store" end
        return projects.ApplyRemote(p, sender)
    end
    if op == "V" then
        local T = GW.Data and GW.Data.Trophies
        if not (T and T.ApplyRemote) then return false end
        return T.ApplyRemote(p, sender)
    end
    if op == "M" then
        local Sp = GW.Data and GW.Data.Spotlight
        if not (Sp and Sp.ApplyRemote) then return false end
        return Sp.ApplyRemote(p, sender)
    end
    if op == "N" then
        local Sp = GW.Data and GW.Data.Spotlight
        if not (Sp and Sp.ApplyJoins) then return false end
        return Sp.ApplyJoins(p, sender)
    end
    if op == "B" then
        local Ob = GW.Data and GW.Data.Onboarding
        if not (Ob and Ob.ApplyRemote) then return false end
        return Ob.ApplyRemote(p, sender)
    end
    if op == "L" then
        local Wl = GW.Data and GW.Data.Wishlist
        if not (Wl and Wl.ApplyRemote) then return false end
        return Wl.ApplyRemote(p, sender)
    end
    if op == "O" or op == "A" or op == "D" or op == "U" then
        if not (GW.Data and GW.Data.Requests) then return false end
        local id, name = p[3], p[4]
        if not name or name == "" then name = sender end
        if op == "O" then
            return GW.Data.Requests.Offer(id, { remote = true, name = name, sender = sender })
        end
        if op == "U" then
            return GW.Data.Requests.WithdrawOffer(id, { remote = true, name = name, sender = sender })
        end
        return GW.Data.Requests.Decide(id, name, op == "A", { remote = true, sender = sender })
    end
    return false, "op"
end

local PARK_OPS = { b = true, f = true, d = true, J = true, W = true, X = true, K = true, O = true, U = true, A = true, D = true, S = true, G = true }

local function prunePark()
    local cutoff, id, list = now() - PARK_TTL, nil, nil
    for id, list in pairs(parked) do
        local keep = {}
        local k
        for k = 1, #list do
            if list[k].at >= cutoff then keep[#keep + 1] = list[k] end
        end
        parkedCount = parkedCount - (#list - #keep)
        if #keep == 0 then parked[id] = nil else parked[id] = keep end
    end
end

local function park(p, sender)
    local id = p[3]
    if type(id) ~= "string" or id == "" then return false end
    prunePark()
    if parkedCount >= PARK_MAX then return false end
    parked[id] = parked[id] or {}
    table.insert(parked[id], { p = p, sender = sender, at = now() })
    parkedCount = parkedCount + 1
    return true
end

local function replay(id)
    local list = parked[id]
    if not list then return 0 end
    parked[id] = nil
    parkedCount = parkedCount - #list
    local k
    for k = 1, #list do
        pcall(applyOp, list[k].p, list[k].sender)
    end
    return #list
end

local CHOICE_OPS = { n=true, a=true, b=true, x=true, l=true, j=true, d=true, f=true, J=true, W=true, O=true, U=true, A=true, D=true, G=true }

local function applyMessage(message, sender, channel)
    if not ensureGuild() then return false, "no-guild" end
    if GW.Compat and GW.Compat.Plain then
        message, sender, channel = GW.Compat.Plain(message), GW.Compat.Plain(sender), GW.Compat.Plain(channel)
    end
    if type(sender) ~= "string" or sender == "" then return false, "sender" end
    if type(message) ~= "string" or message == "" then return false, "empty" end
    if channel ~= "GUILD" and channel ~= "OFFICER" then
        return false, "channel"
    end
    -- Officer ops only on the officer channel; nothing else on it.
    do
        local op = message:match("^%d+|(%a)|")
        local isOff = op and OFFICER_OPS[op] or false
        if isOff and channel ~= "OFFICER" then return false, "channel" end
        if channel == "OFFICER" and not isOff then return false, "channel" end
    end
    -- Ignore our own echo if the client delivers it. The sharing
    -- check does want to know the game delivered its own ping back.
    if sender and samePlayer(sender, playerName()) then
        if next(opHandlers) ~= nil and message:find("|", 1, true) then
            local sp = splitPipe(message)
            local h = opHandlers[sp[2]]
            if h and tonumber(sp[1]) == Sync.PROTO then pcall(h, sp, sender, true) end
        end
        return true, "self"
    end
    -- Dedupe per sender. Different peers can send identical acknowledgements.
    local seenKey = string.lower(sender) .. "\n" .. message
    local p = splitPipe(message)
    local proto, op = tonumber(p[1]), p[2]
    local controlHandler = proto == Sync.PROTO and opHandlers[op]
    if controlHandler then
        local hok, r1, r2 = pcall(controlHandler, p, sender, false)
        if not hok then return false, "error" end
        rememberPeer(sender)
        return r1, r2
    end
    -- Membership/offer choices can deliberately return to an earlier value.
    -- Roster parts also need complete retry after staging expires.
    -- Their stores handle immediate repeats; a text-only replay cache must not
    -- discard a join after withdrawal, role change, or a new offer.
    local choiceOp = CHOICE_OPS[op]
    if op ~= "u" and not choiceOp and alreadySeen(seenKey) then
        if sender then rememberPeer(sender) end
        return true, "dup"
    end
    if op ~= "u" and not choiceOp then markSeen(seenKey) end
    if sender then rememberPeer(sender) end
    if lastStatus ~= Sync.STATUS_UNAVAILABLE then
        lastStatus = Sync.STATUS_SHARING
    end
    if proto ~= Sync.PROTO then
        -- Unknown protocol: ignore, do not error the UI. A higher
        -- number means a guildmate runs a newer Guild Gate.
        if proto and proto > Sync.PROTO and not newerNoticed then
            newerNoticed = "newer"
            local L = GW.L or {}
            if GW.Print then
                GW.Print(L.SYNC_NEWER_PROTO or "A guildmate has a newer Guild Gate that shares in a newer format. Update Guild Gate to share with them.")
            end
            notify()
        end
        return false, "proto"
    end
    local r1, r2 = applyOp(p, sender, channel)
    if (not r1) and r2 == "missing" and PARK_OPS[op] then
        if park(p, sender) then return true, "parked" end
    end
    if r1 and (op == "C" or op == "c" or op == "R" or (op == "u" and r2 == "request-complete")) then
        replay(p[3])
    end
    return r1, r2
end

function Sync.ApplyMessage(message, sender, channel)
    -- A corrupt message must never throw into the UI.
    local ok, a, b = pcall(applyMessage, message, sender, channel)
    if not ok then
        return false, "error"
    end
    return a, b
end

function Sync.OnAddonMessage(event, ...)
    -- Argument order is prefix, message, channel, sender on modern and
    -- classic-era clients. Be defensive about a swapped layout.
    local a, b, c, d = ...
    if GW.Compat and GW.Compat.Plain then
        a, b, c, d = GW.Compat.Plain(a), GW.Compat.Plain(b), GW.Compat.Plain(c), GW.Compat.Plain(d)
    end
    local prefix, message, channel, sender
    if type(a) == "string" and a == GW.PREFIX then
        prefix, message, channel, sender = a, b, c, d
    elseif type(b) == "string" and b == GW.PREFIX then
        -- Some clients fire (message, prefix, channel, sender) historically.
        message, prefix, channel, sender = a, b, c, d
    else
        return
    end
    if GW.Compat and GW.Compat.Plain then
        prefix = GW.Compat.Plain(prefix)
        message = GW.Compat.Plain(message)
        sender = GW.Compat.Plain(sender)
        channel = GW.Compat.Plain(channel)
    end
    -- Secret prefix or payload: skip. A secret sender is dropped
    -- (ApplyMessage still runs with a nil sender).
    if prefix ~= GW.PREFIX then return end
    if type(message) ~= "string" then return end
    Sync.ApplyMessage(message, sender, channel)
end

function Sync.Init()
    ensureGuild()
    if started then return true end
    started = true
    if GW.SyncCheck and GW.SyncCheck.Init then GW.SyncCheck.Init() end
    if GW.Compat and GW.Compat.RegisterPrefix then
        prefixOk = GW.Compat.RegisterPrefix(GW.PREFIX) and true or false
    end
    if GW.Events and GW.Events.On then
        GW.Events.On("CHAT_MSG_ADDON", function(event, ...)
            Sync.OnAddonMessage(event, ...)
        end, "sync")
        -- Retail-style club/community addon channel, if the client has it.
        GW.Events.On("CHAT_MSG_ADDON_LOGGED", function(event, ...)
            Sync.OnAddonMessage(event, ...)
        end, "sync")
        GW.Events.On("PLAYER_GUILD_UPDATE", function()
            ensureGuild()
            if GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild() then
                Sync.RequestSnapshot()
            end
        end, "sync")
        GW.Events.On("PLAYER_ENTERING_WORLD", function()
            ensureGuild()
            if GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild() then
                Sync.RequestSnapshot()
            end
        end, "sync")
    end
    -- Probe send path once so Status is honest even before a create.
    local ok, reason = canSend()
    if not ok and reason == "unavailable" then
        setUnavailable(reason)
    elseif GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild() then
        lastStatus = Sync.STATUS_WAITING
        Sync.RequestSnapshot()
    else
        lastStatus = Sync.STATUS_LOCAL
    end
    return true
end

-- Test helper: queued message bodies (not sent ones that already pumped
-- through Compat.After). The harness can also inspect ApplyMessage.
function Sync._QueueLength()
    return #queue + (snapshotLast - snapshotFirst + 1)
end

function Sync._SentMessages()
    return sentLog
end

function Sync.SeenCount()
    pruneSeen()
    local n, k = 0, nil
    for k in pairs(seen) do
        n = n + 1
    end
    return n
end

function Sync._DumpNow()
    return dumpAll(true)
end

function Sync.Resume()
    if not ensureGuild() then return end
    if not windowOpen() then return end
    if deferredDump then deferredDump = false; scheduleDump() end
    if lastHelloAt == 0 or now() - lastHelloAt >= REOPEN_COOLDOWN then Sync.RequestSnapshot() end
    pump()
end

function Sync.Pause()
    if pendingDump then deferredDump, pendingDump = true, false end
    timerEpoch = timerEpoch + 1
    sending = false
end

function Sync._Parked()
    return parkedCount
end

function Sync._Bucket()
    return tokens, byteTokens
end

function Sync._ResetForTest()
    approvalReplay = nil
    requestParts = {}
    tokens, byteTokens, refillAt = MSG_BURST, BYTE_BURST, nil
    tries = {}
    parked, parkedCount = {}, 0
    peerInfo, newerNoticed = {}, false
    queue = {}
    snapshotQueue, snapshotPending = {}, {}
    snapshotFirst, snapshotLast = 1, 0
    sending = false
    lastStatus = Sync.STATUS_LOCAL
    lastReason = nil
    lastHelloAt = 0
    lastDumpAt = 0
    lastQAt = 0
    pendingDump = false
    deferredDump = false
    seen = {}
    sentLog = {}
end
