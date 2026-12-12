-- Guild Gate — community data (0.1.0-alpha.41, Week 19).
--
-- Guild polls (op "o", votes op "v"): anyone in the guild can start a
-- short poll; every Guild Gate member sees it and can vote once (a new
-- vote replaces the old one). Results are vote counts per option; who
-- voted for what is never shown.
-- Mentor matching (op "m" own entry, op "k" officer pairings): members
-- say whether they can help or would like help, and with what. Matches
-- are listed alphabetically by shared topics, never ranked or scored.
-- Recruitment (op "r"): officers describe what the guild is looking
-- for; Guild Gate writes a ready-made message (255 bytes at most) that
-- anyone can copy or put in their chat box. Nothing is ever sent to
-- chat by Guild Gate; the player presses Enter themselves.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local P, Mn, Rc = {}, {}, {}
GW.Data.Polls = P
GW.Data.Mentors = Mn
GW.Data.Recruit = Rc

local MAX_REV = 2147483647

local function now()
    if GW.Time and GW.Time.Now then return GW.Time.Now() end
    if time then return time() end
    return 0
end
local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end
local function secret(v)
    if GW.Compat and GW.Compat.IsSecret then return GW.Compat.IsSecret(v) end
    return false
end
local function me()
    if GW.Compat and GW.Compat.GetPlayerName then return GW.Compat.GetPlayerName() end
    return nil
end
local function same(a, b)
    if GW.Data.Activities and GW.Data.Activities.SamePlayer then return GW.Data.Activities.SamePlayer(a, b) end
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return string.lower(a) == string.lower(b)
end
local function inGuild()
    return GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild() and true or false
end
local function isOfficer()
    return GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() and true or false
end
local function isOfficerSender(sender)
    if same(sender, me()) then return isOfficer() end
    return GW.Permissions and GW.Permissions.IsOfficerName and GW.Permissions.IsOfficerName(sender) and true or false
end
local function validName(n)
    n = plain(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c|%^~\\:]")
end
local function int(v, lo, hi)
    v = tonumber(plain(v))
    if not v or v ~= math.floor(v) then return nil end
    if (lo and v < lo) or (hi and v > hi) then return nil end
    return v
end
local function clean(s, max)
    if GW.Data.Welcome and GW.Data.Welcome.Clean then return GW.Data.Welcome.Clean(s, max) end
    s = plain(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("[%c|%^~\\]", " "):sub(1, max or 60))
end
local function bucket()
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil end
    local b = GW.Storage.GuildBucket()
    if b then
        b.polls = b.polls or {}
        b.mentors = b.mentors or {}
        b.pairs = b.pairs or {}
        b.recruit = b.recruit or { rev = 0 }
    end
    return b
end
local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_COMMUNITY") end
end
local function share(fn, ...)
    notify()
    if GW.Sync and GW.Sync[fn] then pcall(GW.Sync[fn], ...) end
end
local function hash(s)
    local h, i = 0, nil
    s = tostring(s or "")
    for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 4096 end
    return h
end
local function bits(mask, n)
    local out, i = {}, nil
    mask = tonumber(mask) or 0
    for i = 1, n do
        if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then out[#out + 1] = i end
    end
    return out
end
local function has(mask, i) return math.floor((tonumber(mask) or 0) / 2 ^ (i - 1)) % 2 == 1 end
P.Bits, P.Has = bits, has

-- ================================================================ polls

P.MAX_Q = 60
P.MAX_OPT = 20
P.MAX_OPTS = 4
P.MAX_POLLS = 20
P.MAX_OPEN_MINE = 2
P.MAX_VOTES = 200
P.HOURS = { 24, 72, 168 }
local HOURS_OK = { [24] = true, [72] = true, [168] = true }

function P.EndsAt(p) return (tonumber(p.at) or 0) + (tonumber(p.hours) or 24) * 3600 end
function P.IsOpen(p, t)
    return type(p) == "table" and p.state == "o" and (t or now()) < P.EndsAt(p)
end

local function prunePolls(b)
    local t, keep, id, p = now(), {}, nil, nil
    for id, p in pairs(b.polls) do
        if type(p) ~= "table" then
            b.polls[id] = nil
        elseif t - P.EndsAt(p) > 30 * 86400 then
            b.polls[id] = nil
        elseif p.state ~= "x" then
            keep[#keep + 1] = p
        end
    end
    if #keep > P.MAX_POLLS then
        table.sort(keep, function(x, y) return (x.at or 0) < (y.at or 0) end)
        local i
        for i = 1, #keep - P.MAX_POLLS do b.polls[keep[i].id] = nil end
    end
end

local function cleanOptions(list)
    local out, seen, i = {}, {}, nil
    for i = 1, #(list or {}) do
        local o = clean(list[i], P.MAX_OPT)
        if o ~= "" and not seen[string.lower(o)] and #out < P.MAX_OPTS then
            seen[string.lower(o)] = true
            out[#out + 1] = o
        end
    end
    return out
end

function P.Create(question, options, hours)
    if not inGuild() then return false, "no-guild" end
    local b = bucket()
    if not b then return false, "no-guild" end
    question = clean(question, P.MAX_Q)
    if question == "" then return false, "question" end
    local opts = cleanOptions(options)
    if #opts < 2 then return false, "options" end
    hours = tonumber(hours) or 72
    if not HOURS_OK[hours] then hours = 72 end
    local mine, _, p = 0, nil, nil
    for _, p in pairs(b.polls) do
        if same(p.by, me()) and P.IsOpen(p) then mine = mine + 1 end
    end
    if mine >= P.MAX_OPEN_MINE then return false, "too-many" end
    local base = string.format("o%X%03X", math.floor(now()) % 0xFFFFFFF, hash(me()))
    local id, k = base, 0
    while b.polls[id] and k < 99 do k = k + 1; id = base .. string.format("%02d", k) end
    local poll = { id = id, rev = 1, by = me() or "", at = math.floor(now()), hours = hours, state = "o",
        question = question, options = opts, votes = {} }
    b.polls[id] = poll
    prunePolls(b)
    share("BroadcastPoll", poll)
    return true, id
end

local function canManage(p) return p and (same(p.by, me()) or isOfficer()) end

local function setState(id, state)
    local b = bucket()
    local p = b and b.polls[id or ""]
    if not p or p.state == "x" then return false, "missing" end
    if not canManage(p) then return false, "denied" end
    if state == "c" and p.state ~= "o" then return false, "closed" end
    p.state = state
    p.rev = (tonumber(p.rev) or 1) + 1
    if state == "x" then p.question, p.options, p.votes = "", {}, {} end
    share("BroadcastPoll", p)
    return true
end
function P.Close(id) return setState(id, "c") end
function P.Remove(id) return setState(id, "x") end
function P.CanManage(id) local b = bucket(); return canManage(b and b.polls[id or ""]) and true or false end

function P.Get(id)
    local b = bucket()
    local p = b and b.polls[id or ""]
    if p and p.state ~= "x" then return p end
    return nil
end

-- Open polls first (newest first), then finished ones.
function P.List()
    local b = bucket()
    local open, done = {}, {}
    if not b then return open end
    local t, _, p = now(), nil, nil
    for _, p in pairs(b.polls) do
        if type(p) == "table" and p.state ~= "x" then
            if P.IsOpen(p, t) then open[#open + 1] = p else done[#done + 1] = p end
        end
    end
    local function newest(x, y)
        if (x.at or 0) ~= (y.at or 0) then return (x.at or 0) > (y.at or 0) end
        return tostring(x.id) < tostring(y.id)
    end
    table.sort(open, newest)
    table.sort(done, newest)
    local i
    for i = 1, #done do open[#open + 1] = done[i] end
    return open
end

function P.Vote(id, choice)
    local b = bucket()
    local p = b and b.polls[id or ""]
    if not p or p.state == "x" then return false, "missing" end
    local t = now()
    if not P.IsOpen(p, t) then return false, "closed" end
    choice = int(choice, 0, #p.options)
    if not choice then return false, "choice" end
    local name = me()
    if not validName(name) then return false, "name" end
    p.votes = p.votes or {}
    local key = string.lower(name)
    local previous = p.votes[key]
    local at = math.floor(t)
    if previous then
        -- Keep the existing wire timestamp strictly increasing per voter.
        at = math.max(at, (tonumber(previous.at) or 0) + 1)
    end
    if at > math.min(P.EndsAt(p), MAX_REV, t + 86400) then return false, "vote-order" end
    p.votes[key] = { name = name, c = choice, at = at }
    share("BroadcastVotes", id, name)
    return true
end

function P.MyVote(id)
    local p = P.Get(id)
    local v = p and p.votes and me() and p.votes[string.lower(me())]
    return v and v.c > 0 and v.c or nil
end

-- Counts per option and the total. Never who voted for what.
function P.Results(id)
    local p = P.Get(id)
    local counts, total = {}, 0
    if not p then return counts, 0 end
    local i, _, v
    for i = 1, #p.options do counts[i] = 0 end
    for _, v in pairs(p.votes or {}) do
        if v.c and v.c > 0 and counts[v.c] then counts[v.c] = counts[v.c] + 1; total = total + 1 end
    end
    return counts, total
end

-- Wire: { 1, "o", id, rev, by, at, hours, state, question, "opt~opt~.." }.
function P.Message(p)
    if type(p) ~= "table" or not validName(p.by) then return nil end
    return { 1, "o", p.id, p.rev, p.by, p.at, p.hours, p.state, p.question or "", table.concat(p.options or {}, "~") }
end

-- Votes: { 1, "v", pollId, "name:choice:at~name:choice:at" } in parts.
function P.VoteMessages(id, onlyName)
    local b = bucket()
    local p = b and b.polls[id or ""]
    local out = {}
    if not p or p.state == "x" then return out end
    local entries, _, v = {}, nil, nil
    for _, v in pairs(p.votes or {}) do
        if validName(v.name) and (not onlyName or same(v.name, onlyName)) then
            entries[#entries + 1] = string.format("%s:%d:%d", v.name, v.c, v.at)
        end
    end
    table.sort(entries)
    local cur, i = {}, nil
    local len = 0
    for i = 1, #entries do
        if len + #entries[i] + 1 > 200 and #cur > 0 then
            out[#out + 1] = { 1, "v", p.id, table.concat(cur, "~") }
            cur, len = {}, 0
        end
        cur[#cur + 1] = entries[i]; len = len + #entries[i] + 1
    end
    if #cur > 0 then out[#out + 1] = { 1, "v", p.id, table.concat(cur, "~") } end
    return out
end

-- For snapshots: my own polls and votes; officers also pass on everyone's.
function P.AllMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local off, ids, id, p = isOfficer(), {}, nil, nil
    for id, p in pairs(b.polls) do ids[#ids + 1] = id end
    table.sort(ids)
    local _
    for _, id in ipairs(ids) do
        p = b.polls[id]
        if off or same(p.by, me()) then
            local m = P.Message(p)
            if m then out[#out + 1] = m end
        end
    end
    for _, id in ipairs(ids) do
        p = b.polls[id]
        if p.state ~= "x" then
            local l, k = P.VoteMessages(id, (not off) and me() or nil), nil
            for k = 1, #l do out[#out + 1] = l[k] end
        end
    end
    return out
end

function P.ApplyRemote(p, sender)
    local i
    for i = 3, 10 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    local id, by = plain(p[3]), plain(p[5])
    if type(id) ~= "string" or not id:match("^o[%w]+$") or #id > 16 then return false, "bad" end
    if not validName(by) then return false, "bad" end
    if not (same(sender, by) or isOfficerSender(sender)) then return false, "denied" end
    local rev, at, hours = int(p[4], 1, MAX_REV), int(p[6], 0, MAX_REV), int(p[7], 1, 168)
    if not (rev and at and hours and HOURS_OK[hours]) or at > now() + 86400 then return false, "bad" end
    local state = plain(p[8])
    if state ~= "o" and state ~= "c" and state ~= "x" then return false, "bad" end
    local question = clean(p[9], P.MAX_Q)
    local raw, opts = plain(p[10]), {}
    if type(raw) == "string" and raw ~= "" then
        local o
        for o in string.gmatch(raw, "[^~]+") do opts[#opts + 1] = o end
    end
    opts = cleanOptions(opts)
    if state ~= "x" and (question == "" or #opts < 2) then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.polls[id]
    if cur then
        if not same(cur.by, by) then return false, "denied" end
        local crev = tonumber(cur.rev) or 0
        local rank = { o = 1, c = 2, x = 3 }
        if crev > rev or (crev == rev and (rank[cur.state] or 0) >= rank[state]) then return true, "older" end
    end
    local votes = (cur and cur.votes) or {}
    if state == "x" then question, opts, votes = "", {}, {} end
    b.polls[id] = { id = id, rev = rev, by = by, at = at, hours = hours, state = state,
        question = question, options = opts, votes = votes }
    prunePolls(b)
    notify()
    return true
end

function P.ApplyVotes(p, sender)
    if secret(p[3]) or secret(p[4]) or secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    local b = bucket()
    local poll = b and b.polls[plain(p[3]) or ""]
    if not poll or poll.state == "x" then return false, "missing" end
    local raw = plain(p[4])
    if type(raw) ~= "string" or raw == "" or #raw > 220 then return false, "bad" end
    local relay = isOfficerSender(sender)
    local n, entry = 0, nil
    poll.votes = poll.votes or {}
    local count = 0
    local _
    for _ in pairs(poll.votes) do count = count + 1 end
    for entry in string.gmatch(raw, "[^~]+") do
        local name, c, at = entry:match("^([^:]+):(%d+):(%d+)$")
        c, at = int(c, 0, #poll.options), int(at, 0, MAX_REV)
        if validName(name) and c and at and at <= now() + 86400 and at >= (poll.at or 0) - 3600
            and at <= P.EndsAt(poll) and (same(name, sender) or relay) then
            local key = string.lower(name)
            local old = poll.votes[key]
            if (old and at > (old.at or 0)) or (not old and count < P.MAX_VOTES) then
                if not old then count = count + 1 end
                poll.votes[key] = { name = name, c = c, at = at }
                n = n + 1
            end
        end
    end
    if n > 0 then notify() end
    return n > 0, n
end

-- ================================================================ mentors

Mn.TOPICS = { "Leveling", "Dungeons", "Raids", "Professions", "PvP", "My class" }
Mn.MAX_TOPICS = 63
Mn.MAX_NOTE = 60
Mn.MAX_PAIRS = 40

function Mn.TopicWords(mask)
    local out, _, i = {}, nil, nil
    for _, i in ipairs(bits(mask, #Mn.TOPICS)) do out[#out + 1] = Mn.TOPICS[i] end
    return out
end

function Mn.Mine()
    local b = bucket()
    local n = me()
    return b and n and b.mentors[string.lower(n)] or nil
end

-- role: "m" (I can help), "l" (I'd like help) or "x" (not now).
function Mn.SetMine(role, topics, note)
    if not inGuild() then return false, "no-guild" end
    local b = bucket()
    local name = me()
    if not (b and validName(name)) then return false, "no-guild" end
    if role ~= "m" and role ~= "l" and role ~= "x" then return false, "role" end
    topics = int(topics, 0, Mn.MAX_TOPICS) or 0
    if role ~= "x" and topics == 0 then return false, "topics" end
    local key = string.lower(name)
    local old = b.mentors[key]
    local rev = math.max(((old and tonumber(old.rev)) or 0) + 1, math.floor(now()))
    local e = { name = name, rev = rev, role = role, topics = (role == "x") and 0 or topics,
        note = (role == "x") and "" or clean(note, Mn.MAX_NOTE) }
    b.mentors[key] = e
    share("BroadcastMentor", e)
    return true
end

local function stillHere(name)
    if not (GW.Data.Members and GW.Data.Members.All) then return true end
    local all = GW.Data.Members.All()
    if not all or #all == 0 then return true end
    return GW.Data.Members.Get(name) ~= nil
end

-- Everyone listed (alphabetical). role: "m", "l" or nil for both.
function Mn.List(role)
    local b = bucket()
    local out = {}
    if not b then return out end
    local _, e
    for _, e in pairs(b.mentors) do
        if type(e) == "table" and (e.role == "m" or e.role == "l") and (not role or e.role == role) and stillHere(e.name) then
            out[#out + 1] = e
        end
    end
    table.sort(out, function(x, y) return string.lower(x.name) < string.lower(y.name) end)
    return out
end

-- People who match me: mentors if I'd like help, learners if I can
-- help, sharing at least one topic. Alphabetical; no ranking.
function Mn.Matches()
    local mine = Mn.Mine()
    local out = {}
    if not mine or (mine.role ~= "m" and mine.role ~= "l") then return out end
    local want = (mine.role == "l") and "m" or "l"
    local _, e
    for _, e in ipairs(Mn.List(want)) do
        if not same(e.name, mine.name) then
            local shared, k = {}, nil
            for k = 1, #Mn.TOPICS do
                if has(e.topics, k) and has(mine.topics, k) then shared[#shared + 1] = Mn.TOPICS[k] end
            end
            if #shared > 0 then out[#out + 1] = { entry = e, shared = shared } end
        end
    end
    return out
end

-- Wire: { 1, "m", rev, name, role, topics, note }.
function Mn.Message(e)
    if type(e) ~= "table" or not validName(e.name) then return nil end
    return { 1, "m", e.rev, e.name, e.role, e.topics or 0, e.note or "" }
end

function Mn.ApplyRemote(p, sender)
    local i
    for i = 3, 7 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    local name = plain(p[4])
    if not (validName(sender) and validName(name)) then return false, "bad" end
    if not (same(sender, name) or isOfficerSender(sender)) then return false, "denied" end
    local rev, topics, role = int(p[3], 1, MAX_REV), int(p[6], 0, Mn.MAX_TOPICS), plain(p[5])
    if not (rev and topics) or rev > now() + 86400 then return false, "bad" end
    if role ~= "m" and role ~= "l" and role ~= "x" then return false, "bad" end
    if role ~= "x" and topics == 0 then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local key = string.lower(name)
    local cur = b.mentors[key]
    if cur and (tonumber(cur.rev) or 0) >= rev then return true, "older" end
    b.mentors[key] = { name = name, rev = rev, role = role, topics = (role == "x") and 0 or topics,
        note = (role == "x") and "" or clean(p[7], Mn.MAX_NOTE) }
    notify()
    return true
end

-- Officer pairings.
local function prunePairs(b)
    local open, t, id, r = {}, now(), nil, nil
    for id, r in pairs(b.pairs) do
        if type(r) ~= "table" then b.pairs[id] = nil
        elseif r.state == "x" then
            if t - (tonumber(r.at) or 0) > 30 * 86400 then b.pairs[id] = nil end
        else open[#open + 1] = r end
    end
    if #open > Mn.MAX_PAIRS then
        table.sort(open, function(x, y) return (x.at or 0) < (y.at or 0) end)
        local i
        for i = 1, #open - Mn.MAX_PAIRS do b.pairs[open[i].id] = nil end
    end
end

function Mn.Pair(mentor, learner)
    if not isOfficer() then return false, "officer" end
    mentor, learner = clean(mentor, 48), clean(learner, 48)
    if not (validName(mentor) and validName(learner)) then return false, "name" end
    if same(mentor, learner) then return false, "same" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local _, r
    for _, r in pairs(b.pairs) do
        if r.state == "o" and same(r.mentor, mentor) and same(r.learner, learner) then return false, "already" end
    end
    local base = string.format("k%X", math.floor(now()) % 0xFFFFFFF)
    local id, k = base, 0
    while b.pairs[id] and k < 99 do k = k + 1; id = base .. string.format("%02d", k) end
    r = { id = id, rev = 1, by = me() or "", at = math.floor(now()), state = "o", mentor = mentor, learner = learner }
    b.pairs[id] = r
    prunePairs(b)
    share("BroadcastPair", r)
    return true, id
end

function Mn.CanEnd(r)
    return r and r.state == "o" and (isOfficer() or same(r.mentor, me()) or same(r.learner, me())) and true or false
end

function Mn.EndPair(id)
    local b = bucket()
    local r = b and b.pairs[id or ""]
    if not r or r.state ~= "o" then return false, "missing" end
    if not Mn.CanEnd(r) then return false, "denied" end
    r.state = "x"; r.rev = (tonumber(r.rev) or 1) + 1; r.at = math.floor(now()); r.by = me() or r.by
    share("BroadcastPair", r)
    return true
end

function Mn.Pairs(onlyMine)
    local b = bucket()
    local out = {}
    if not b then return out end
    local _, r
    for _, r in pairs(b.pairs) do
        if type(r) == "table" and r.state == "o" and (not onlyMine or same(r.mentor, me()) or same(r.learner, me())) then
            out[#out + 1] = r
        end
    end
    table.sort(out, function(x, y) return string.lower(x.learner) < string.lower(y.learner) end)
    return out
end

-- Wire: { 1, "k", id, rev, by, at, state, mentor, learner }.
function Mn.PairMessage(r)
    if type(r) ~= "table" or not validName(r.by) then return nil end
    return { 1, "k", r.id, r.rev, r.by, r.at, r.state, r.mentor, r.learner }
end

function Mn.ApplyPair(p, sender)
    local i
    for i = 3, 9 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    local id, by, state, mentor, learner = plain(p[3]), plain(p[5]), plain(p[7]), plain(p[8]), plain(p[9])
    if type(id) ~= "string" or not id:match("^k[%w]+$") or #id > 16 then return false, "bad" end
    if not (validName(by) and validName(mentor) and validName(learner)) or same(mentor, learner) then return false, "bad" end
    if state ~= "o" and state ~= "x" then return false, "bad" end
    local rev, at = int(p[4], 1, MAX_REV), int(p[6], 0, MAX_REV)
    if not (rev and at) or at > now() + 86400 then return false, "bad" end
    local off = isOfficerSender(sender)
    if state == "o" and not off then return false, "denied" end
    if state == "x" and not (off or same(sender, mentor) or same(sender, learner)) then return false, "denied" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.pairs[id]
    if cur then
        if not (same(cur.mentor, mentor) and same(cur.learner, learner)) then return false, "bad" end
        if (tonumber(cur.rev) or 0) > rev or ((tonumber(cur.rev) or 0) == rev and (cur.state == "x" or state == "o")) then return true, "older" end
    end
    b.pairs[id] = { id = id, rev = rev, by = by, at = at, state = state, mentor = mentor, learner = learner }
    prunePairs(b)
    notify()
    return true
end

function Mn.AllMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local off = isOfficer()
    local keys, k, e = {}, nil, nil
    for k in pairs(b.mentors) do keys[#keys + 1] = k end
    table.sort(keys)
    local _
    for _, k in ipairs(keys) do
        e = b.mentors[k]
        if off or same(e.name, me()) then
            local m = Mn.Message(e)
            if m then out[#out + 1] = m end
        end
    end
    if off then
        keys = {}
        for k in pairs(b.pairs) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local m = Mn.PairMessage(b.pairs[k])
            if m then out[#out + 1] = m end
        end
    end
    return out
end

-- ================================================================ recruitment

Rc.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
Rc.CLASS_NAMES = { "Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Shaman", "Mage", "Warlock", "Druid" }
Rc.ROLES = { "Tanks", "Healers", "Damage" }
Rc.FOCUS = { "Leveling", "Dungeons", "Raiding", "PvP", "Social" }
Rc.MAX_SCHEDULE = 30
Rc.MAX_PITCH = 70
Rc.MAX_MESSAGE = 255

local function cleanRecruit(t)
    t = type(t) == "table" and t or {}
    local contact = clean(t.contact, 48)
    if not validName(contact) then contact = "" end
    return {
        open = not (t.open == false or t.open == 0 or t.open == nil),
        classes = int(t.classes, 0, 511) or 0,
        roles = int(t.roles, 0, 7) or 0,
        focus = int(t.focus, 0, 31) or 0,
        contact = contact,
        schedule = clean(t.schedule, Rc.MAX_SCHEDULE),
        pitch = clean(t.pitch, Rc.MAX_PITCH),
    }
end

function Rc.Get()
    local b = bucket()
    local r = b and b.recruit or { rev = 0 }
    local out = cleanRecruit(r)
    out.rev = tonumber(r.rev) or 0
    out.by, out.at = r.by, r.at
    if out.rev == 0 then out.open = false end
    return out
end

function Rc.Save(t)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local r = cleanRecruit(t)
    r.rev = math.max((tonumber(b.recruit.rev) or 0) + 1, math.floor(now()))
    r.by = me() or ""
    r.at = math.floor(now())
    b.recruit = r
    share("BroadcastRecruit")
    return true
end

-- Wire: { 1, "r", rev, by, at, open, classes, roles, focus, contact, schedule, pitch }.
function Rc.Message()
    local b = bucket()
    local r = b and b.recruit
    if not r or (tonumber(r.rev) or 0) == 0 or not validName(r.by) then return nil end
    local c = cleanRecruit(r)
    return { 1, "r", r.rev, r.by, r.at, c.open and 1 or 0, c.classes, c.roles, c.focus, c.contact, c.schedule, c.pitch }
end

function Rc.ApplyRemote(p, sender, channel)
    if channel and channel ~= "GUILD" then return false, "channel" end
    local i
    for i = 3, 12 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) or not isOfficerSender(sender) then return false, "denied" end
    local rev, at = int(p[3], 1, MAX_REV), int(p[5], 0, MAX_REV)
    local by = plain(p[4])
    if not (rev and at and validName(by)) or at > now() + 86400 then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local crev = tonumber(b.recruit.rev) or 0
    if crev > rev or (crev == rev and validName(b.recruit.by) and string.lower(b.recruit.by) >= string.lower(by)) then
        return true, "older"
    end
    local r = cleanRecruit({ open = int(p[6], 0, 1) ~= 0, classes = p[7], roles = p[8], focus = p[9],
        contact = p[10], schedule = p[11], pitch = p[12] })
    r.rev, r.by, r.at = rev, by, at
    b.recruit = r
    notify()
    return true
end

local function cut(s, max)
    if #s <= max then return s end
    s = s:sub(1, max)
    while #s > 0 do
        local c = s:byte(#s)
        if c < 128 then break end
        -- Drop a partial UTF-8 sequence at the end.
        local i, lead = #s, nil
        while i > 0 and s:byte(i) >= 128 and s:byte(i) < 192 do i = i - 1 end
        lead = s:byte(i) or 0
        local need = (lead >= 240 and 4) or (lead >= 224 and 3) or (lead >= 192 and 2) or 1
        if #s - i + 1 >= need then break end
        s = s:sub(1, i - 1)
    end
    return s
end

local function words(list)
    if #list == 0 then return "" end
    if #list == 1 then return list[1] end
    return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

-- The ready-made message (255 bytes at most), or nil when the guild
-- isn't recruiting.
function Rc.BuildMessage(r)
    r = r or Rc.Get()
    if not r.open then return nil end
    local guild = (GW.Compat and GW.Compat.GetGuildName and GW.Compat.GetGuildName()) or "Our guild"
    local focus, classes, roles, _, i = {}, {}, {}, nil, nil
    for _, i in ipairs(bits(r.focus, #Rc.FOCUS)) do focus[#focus + 1] = string.lower(Rc.FOCUS[i]) end
    for _, i in ipairs(bits(r.classes, #Rc.CLASSES)) do classes[#classes + 1] = Rc.CLASS_NAMES[i] .. "s" end
    for _, i in ipairs(bits(r.roles, #Rc.ROLES)) do roles[#roles + 1] = string.lower(Rc.ROLES[i]) end
    local head = "<" .. guild .. ">"
    if #focus > 0 then head = head .. " (" .. table.concat(focus, ", ") .. ")" end
    head = head .. " is recruiting"
    local want
    if #classes > 0 and #roles > 0 then want = words(classes) .. ", especially " .. words(roles)
    elseif #classes > 0 then want = words(classes)
    elseif #roles > 0 then want = words(roles)
    else want = "all classes" end
    local parts = { head .. " " .. want .. "!" }
    if r.schedule ~= "" then parts[#parts + 1] = r.schedule .. "." end
    if r.pitch ~= "" then parts[#parts + 1] = r.pitch end
    local tail = (r.contact ~= "" and ("/w " .. r.contact .. " for an invite.")) or "Whisper any officer for an invite."
    local msg = table.concat(parts, " ") .. " " .. tail
    msg = msg:gsub("%.%.", "."):gsub("!%.", "!")
    if #msg > Rc.MAX_MESSAGE then
        -- Drop the pitch first, then the schedule, then trim.
        parts[3] = nil
        msg = table.concat(parts, " ") .. " " .. tail
        if #msg > Rc.MAX_MESSAGE then msg = parts[1] .. " " .. tail end
        msg = cut(msg, Rc.MAX_MESSAGE)
    end
    return msg
end
Rc._Cut = cut

-- Put the message in the player's chat box (Trade is /2). Nothing is
-- sent; the player reads it and presses Enter.
function Rc.PutInChatBox(prefix)
    local msg = Rc.BuildMessage()
    if not msg then return false, "closed" end
    if GW.Compat and GW.Compat.OpenChatWith then return GW.Compat.OpenChatWith((prefix or "") .. msg) end
    return false
end
