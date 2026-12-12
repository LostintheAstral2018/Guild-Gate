-- Guild Gate — officer desk data (0.1.0-alpha.40).
--
-- To-do board: a shared list of officer tasks (op "E").
-- Attendance: who showed up to a run or event, marked by an officer
-- (op "I", in parts). A plain who-was-there list, never a score,
-- a total or a ranking.
-- Both travel on the game's OFFICER addon channel, so only people the
-- game lets into officer chat receive them, and they are only accepted
-- from that channel and from an officer.
--
-- Guild rules: simple guild-wide settings officers share (op "g", on
-- the guild channel so they take effect for everyone): who may post
-- activities, the longest a request may stay open, when finished
-- activities and requests are tidied away, and who may save activity
-- templates. Only officers see and change them.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Td, At, Ru = {}, {}, {}
GW.Data.Todo = Td
GW.Data.Attendance = At
GW.Data.GuildRules = Ru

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

local function playerName()
    if GW.Compat and GW.Compat.GetPlayerName then return GW.Compat.GetPlayerName() end
    return nil
end

local function samePlayer(a, b)
    if GW.Data.Activities and GW.Data.Activities.SamePlayer then
        return GW.Data.Activities.SamePlayer(a, b)
    end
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
    if samePlayer(sender, playerName()) then return isOfficer() end
    return GW.Permissions and GW.Permissions.IsOfficerName and GW.Permissions.IsOfficerName(sender) and true or false
end

local function validName(n)
    n = plain(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c|%^~\\]")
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
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil, nil end
    local b, key = GW.Storage.GuildBucket()
    if b then
        b.todo = b.todo or {}
        b.attendance = b.attendance or {}
        b.rules = b.rules or { rev = 0 }
    end
    return b, key
end

local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_OFFICER") end
end

-- Officer data only counts when it arrived on the officer channel.
local function officerChannel(channel) return channel == "OFFICER" end

-- ================================================================ to-do

Td.MAX_TITLE = 50
Td.MAX_NOTE = 50
Td.MAX_OPEN = 40
Td.MAX_DONE = 20

local function newId(prefix, t)
    local base = string.format("%s%X", prefix, math.floor(now()) % 0xFFFFFFF)
    local id, k = base, 0
    while t[id] and k < 99 do
        k = k + 1
        id = base .. string.format("%02d", k)
    end
    return id
end

local function pruneTodo(b)
    local open, done, id, r = {}, {}, nil, nil
    local t = now()
    for id, r in pairs(b.todo) do
        if type(r) ~= "table" then
            b.todo[id] = nil
        elseif r.state == "x" then
            if t - (tonumber(r.at) or 0) > 30 * 86400 then b.todo[id] = nil end
        elseif r.state == "d" then
            done[#done + 1] = r
        else
            open[#open + 1] = r
        end
    end
    local function trim(list, max)
        if #list <= max then return end
        table.sort(list, function(x, y) return (x.at or 0) < (y.at or 0) end)
        local i
        for i = 1, #list - max do b.todo[list[i].id] = nil end
    end
    trim(open, Td.MAX_OPEN)
    trim(done, Td.MAX_DONE)
end

local function shareTask(r)
    notify()
    if GW.Sync and GW.Sync.BroadcastTodo then pcall(GW.Sync.BroadcastTodo, r) end
end

function Td.Add(title, note)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    title = clean(title, Td.MAX_TITLE)
    if title == "" then return false, "title" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local r = { id = newId("E", b.todo), rev = 1, by = playerName() or "", at = math.floor(now()),
        state = "o", owner = "", title = title, note = clean(note, Td.MAX_NOTE) }
    b.todo[r.id] = r
    pruneTodo(b)
    shareTask(r)
    return true, r.id
end

local function change(id, fn)
    if not isOfficer() then return false, "officer" end
    local b = bucket()
    local r = b and b.todo[id or ""]
    if not r or r.state == "x" then return false, "missing" end
    fn(r)
    r.rev = (tonumber(r.rev) or 1) + 1
    r.at = math.floor(now())
    r.by = playerName() or r.by
    if r.state == "x" then r.note = "" end
    pruneTodo(b)
    shareTask(r)
    return true
end

function Td.SetDone(id, done) return change(id, function(r) r.state = done and "d" or "o" end) end
-- Take a task (or hand it back when it is already mine).
function Td.Take(id)
    return change(id, function(r)
        if samePlayer(r.owner, playerName()) then r.owner = "" else r.owner = playerName() or "" end
    end)
end
function Td.Remove(id) return change(id, function(r) r.state = "x" end) end

function Td.Get(id)
    local b = bucket()
    return b and b.todo[id or ""] or nil
end

-- Open tasks first (newest first), then done ones (newest first).
function Td.List()
    local b = bucket()
    local open, done = {}, {}
    if not b then return open end
    local _, r
    for _, r in pairs(b.todo) do
        if type(r) == "table" and r.state == "o" then open[#open + 1] = r
        elseif type(r) == "table" and r.state == "d" then done[#done + 1] = r end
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

function Td.OpenCount()
    local n, i = 0, nil
    local l = Td.List()
    for i = 1, #l do if l[i].state == "o" then n = n + 1 end end
    return n
end

-- Wire: { 1, "E", id, rev, by, at, state, owner, title, note }.
function Td.Message(r)
    if type(r) ~= "table" or not validName(r.by) then return nil end
    return { 1, "E", r.id, r.rev, r.by, r.at, r.state, r.owner or "", r.title or "", r.note or "" }
end

function Td.Messages()
    local b = bucket()
    local out, _, r = {}, nil, nil
    if not b then return out end
    for _, r in pairs(b.todo) do
        local m = Td.Message(r)
        if m then out[#out + 1] = m end
    end
    table.sort(out, function(x, y) return tostring(x[3]) < tostring(y[3]) end)
    return out
end

function Td.ApplyRemote(p, sender, channel)
    if not officerChannel(channel) then return false, "channel" end
    if not isOfficer() then return false, "denied" end
    local i
    for i = 3, 10 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local id, by = plain(p[3]), plain(p[5])
    if type(id) ~= "string" or not id:match("^E[%w]+$") or #id > 16 then return false, "bad" end
    if not validName(by) then return false, "bad" end
    local rev, at = int(p[4], 1, MAX_REV), int(p[6], 0, MAX_REV)
    if not (rev and at) or at > now() + 86400 then return false, "bad" end
    local state = plain(p[7])
    if state ~= "o" and state ~= "d" and state ~= "x" then return false, "bad" end
    local owner = plain(p[8])
    if type(owner) ~= "string" or (owner ~= "" and not validName(owner)) then return false, "bad" end
    local title = clean(p[9], Td.MAX_TITLE)
    if state ~= "x" and title == "" then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.todo[id]
    if cur then
        local crev = tonumber(cur.rev) or 0
        if crev > rev then return true, "older" end
        if crev == rev and (not validName(cur.by) or string.lower(cur.by) >= string.lower(by)) then return true, "older" end
    end
    b.todo[id] = { id = id, rev = rev, by = by, at = at, state = state, owner = owner, title = title,
        note = (state == "x") and "" or clean(p[10], Td.MAX_NOTE) }
    pruneTodo(b)
    notify()
    return true
end

-- ================================================================ attendance

At.MAX_NAMES = 40
At.MAX_RECORDS = 60
At.MAX_PARTS = 20
At.MAX_TITLE = 40
At.WINDOW_DAYS = 30

local function call(fn, ...)
    local f = rawget(_G, fn)
    if type(f) ~= "function" then return nil end
    local ok, a, b = pcall(f, ...)
    if not ok then return nil end
    return a, b
end

local function shortName(n)
    n = plain(n)
    if secret(n) or type(n) ~= "string" then return nil end
    if validName(n) then return n end
    return nil
end

-- Who is in my party or raid right now (read from the game, nothing
-- sent). Used by "Mark my group".
function At.GroupNames()
    local out, seen = {}, {}
    local function add(n)
        n = shortName(n)
        if n and not seen[string.lower(n)] then
            seen[string.lower(n)] = true
            out[#out + 1] = n
        end
    end
    local inRaid = call("IsInRaid")
    local n = tonumber(plain(call("GetNumGroupMembers")) or 0) or 0
    local i
    if inRaid then
        for i = 1, math.min(n, 40) do add((call("GetRaidRosterInfo", i))) end
    else
        add(playerName())
        for i = 1, 4 do
            local name = call("UnitName", "party" .. i)
            if name then add(name) end
        end
    end
    return out
end

local function cleanNames(list)
    local out, seen, i = {}, {}, nil
    for i = 1, #(list or {}) do
        local n = shortName(list[i])
        if n and not seen[string.lower(n)] and #out < At.MAX_NAMES then
            seen[string.lower(n)] = true
            out[#out + 1] = n
        end
    end
    table.sort(out, function(x, y) return string.lower(x) < string.lower(y) end)
    return out
end

local function pruneAttendance(b)
    local list, id, r = {}, nil, nil
    for id, r in pairs(b.attendance) do
        if type(r) == "table" then list[#list + 1] = r else b.attendance[id] = nil end
    end
    if #list <= At.MAX_RECORDS then return end
    table.sort(list, function(x, y) return (x.at or 0) < (y.at or 0) end)
    local i
    for i = 1, #list - At.MAX_RECORDS do b.attendance[list[i].id] = nil end
end

function At.Get(actId)
    local b = bucket()
    return b and b.attendance[actId or ""] or nil
end

function At.IsPresent(actId, name)
    local r = At.Get(actId)
    if not r then return false end
    local i
    for i = 1, #(r.names or {}) do if samePlayer(r.names[i], name) then return true end end
    return false
end

-- Runs and events an officer can take attendance for: started in the
-- last 30 days (or starting within the hour), newest first, plus any
-- record already taken.
function At.Recent(nowE)
    nowE = nowE or now()
    local b = bucket()
    local out, seen = {}, {}
    if not b then return out end
    local _, a
    for _, a in pairs(b.activities or {}) do
        local s = type(a) == "table" and tonumber(a.startAt)
        if s and a.state ~= "cancelled" and s <= nowE + 3600 and s >= nowE - At.WINDOW_DAYS * 86400 then
            seen[a.id] = true
            local r = b.attendance[a.id]
            out[#out + 1] = { id = a.id, title = a.title or "", at = s, taken = r ~= nil, present = r and #(r.names or {}) or 0 }
        end
    end
    local id, r
    for id, r in pairs(b.attendance) do
        if type(r) == "table" and not seen[id] then
            out[#out + 1] = { id = id, title = r.title or "", at = r.at or 0, taken = true, present = #(r.names or {}) }
        end
    end
    table.sort(out, function(x, y)
        if x.at ~= y.at then return x.at > y.at end
        return tostring(x.id) < tostring(y.id)
    end)
    return out
end

-- Names to tick: the sign-ups, anyone already marked, and (optionally)
-- the people in my group. Alphabetical; nobody is ordered by attendance.
function At.Candidates(actId, withGroup)
    local b = bucket()
    local names = {}
    local A = GW.Data.Activities
    local act = b and b.activities and b.activities[actId or ""]
    local i
    if act and type(act.signups) == "table" and A and A.SignupName then
        for i = 1, #act.signups do names[#names + 1] = A.SignupName(act.signups[i]) end
    end
    local r = At.Get(actId)
    for i = 1, #((r and r.names) or {}) do names[#names + 1] = r.names[i] end
    if withGroup then
        local g = At.GroupNames()
        for i = 1, #g do names[#names + 1] = g[i] end
    end
    local out, seen = {}, {}
    for i = 1, #names do
        local n = shortName(names[i])
        if n and not seen[string.lower(n)] then
            seen[string.lower(n)] = true
            out[#out + 1] = n
        end
    end
    table.sort(out, function(x, y) return string.lower(x) < string.lower(y) end)
    return out
end

-- Officers only: save who was there and share it with the officers.
function At.Save(actId, names)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local act = b.activities and b.activities[actId or ""]
    local old = b.attendance[actId or ""]
    if not act and not old then return false, "missing" end
    local rev = math.max(((old and tonumber(old.rev)) or 0) + 1, math.floor(now()))
    b.attendance[actId] = { id = actId, rev = rev, by = playerName() or "",
        at = tonumber(act and act.startAt) or (old and old.at) or math.floor(now()),
        title = clean((act and act.title) or (old and old.title) or "", At.MAX_TITLE),
        names = cleanNames(names) }
    pruneAttendance(b)
    notify()
    if GW.Sync and GW.Sync.BroadcastAttendance then pcall(GW.Sync.BroadcastAttendance, actId) end
    return true
end

-- Where one member was marked present (newest first). A list of runs,
-- not a total.
function At.Of(name)
    local b = bucket()
    local out = {}
    if not (b and validName(name)) then return out end
    local _, r
    for _, r in pairs(b.attendance) do
        if type(r) == "table" then
            local i
            for i = 1, #(r.names or {}) do
                if samePlayer(r.names[i], name) then
                    out[#out + 1] = { id = r.id, title = r.title or "", at = r.at or 0 }
                    break
                end
            end
        end
    end
    table.sort(out, function(x, y) return x.at > y.at end)
    return out
end

-- Wire: { 1, "I", rev, by, actId, at, part, parts, title, chunk } with
-- chunk a slice of "name~name~…".
function At.Messages(actId)
    local r = At.Get(actId)
    if not (r and validName(r.by)) then return {} end
    local s = table.concat(r.names or {}, "~")
    local fixed = #tostring(r.rev) + #r.by + #r.id + #tostring(r.at) + #(r.title or "") + 24
    local room = math.max(40, math.min(200, 255 - fixed))
    local chunks, pos = {}, 1
    repeat
        chunks[#chunks + 1] = s:sub(pos, pos + room - 1)
        pos = pos + room
    until pos > #s
    local out, i = {}, nil
    for i = 1, math.min(#chunks, At.MAX_PARTS) do
        out[i] = { 1, "I", r.rev, r.by, r.id, r.at, i, #chunks, r.title or "", chunks[i] }
    end
    return out
end

function At.AllMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local ids, id = {}, nil
    for id in pairs(b.attendance) do ids[#ids + 1] = id end
    table.sort(ids)
    local i, k
    for i = 1, #ids do
        local l = At.Messages(ids[i])
        for k = 1, #l do out[#out + 1] = l[k] end
    end
    return out
end

local pendingI = {}

function At.ApplyRemote(p, sender, channel)
    if not officerChannel(channel) then return false, "channel" end
    if not isOfficer() then return false, "denied" end
    local i
    for i = 3, 10 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local rev, by, id = int(p[3], 1, MAX_REV), plain(p[4]), plain(p[5])
    local at, part, parts = int(p[6], 0, MAX_REV), int(p[7], 1, At.MAX_PARTS), int(p[8], 1, At.MAX_PARTS)
    if not (rev and at and part and parts) or part > parts then return false, "bad" end
    if not validName(by) or type(id) ~= "string" or id == "" or #id > 24 or id:find("[^%w]") then return false, "bad" end
    if at > now() + 86400 * 2 then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.attendance[id]
    if cur then
        local crev = tonumber(cur.rev) or 0
        if crev > rev then return true, "older" end
        if crev == rev and (not validName(cur.by) or string.lower(cur.by) >= string.lower(by)) then return true, "older" end
    end
    local k = string.lower(sender) .. "\n" .. id .. "\n" .. rev
    local n, kk = 0, nil
    for kk in pairs(pendingI) do n = n + 1 end
    if not pendingI[k] and n >= 8 then pendingI = {} end
    local buf = pendingI[k]
    if not buf or buf.parts ~= parts then
        buf = { parts = parts, got = {}, n = 0 }
        pendingI[k] = buf
    end
    if not buf.got[part] then
        local chunk = plain(p[10])
        if type(chunk) ~= "string" then chunk = "" end
        if #chunk > 220 then pendingI[k] = nil; return false, "size" end
        buf.got[part] = chunk
        buf.n = buf.n + 1
    end
    if buf.n < buf.parts then return true, "part" end
    pendingI[k] = nil
    local s = table.concat(buf.got, "", 1, buf.parts)
    local names, nm = {}, nil
    for nm in string.gmatch(s, "[^~]+") do names[#names + 1] = nm end
    b.attendance[id] = { id = id, rev = rev, by = by, at = at, title = clean(p[9], At.MAX_TITLE), names = cleanNames(names) }
    pruneAttendance(b)
    notify()
    return true
end

-- ================================================================ guild rules

Ru.POST = { "game", "officers" }       -- who may post activities
Ru.REQ_MAX = { "1d", "3d", "1w", "2w" } -- longest a request stays open
Ru.TIDY = { 3, 7, 14, 30 }              -- days before finished items are tidied away
Ru.TPL = { "all", "officers" }          -- who may save activity templates
Ru.DEFAULTS = { post = "game", reqMax = "2w", tidy = 30, tpl = "all" }

local function oneOf(v, list, default)
    local i
    for i = 1, #list do if list[i] == v then return v end end
    return default
end

function Ru.Get()
    local b = bucket()
    local r = (b and b.rules) or {}
    return {
        post = oneOf(r.post, Ru.POST, Ru.DEFAULTS.post),
        reqMax = oneOf(r.reqMax, Ru.REQ_MAX, Ru.DEFAULTS.reqMax),
        tidy = oneOf(tonumber(r.tidy), Ru.TIDY, Ru.DEFAULTS.tidy),
        tpl = oneOf(r.tpl, Ru.TPL, Ru.DEFAULTS.tpl),
        rev = tonumber(r.rev) or 0, by = r.by, at = r.at,
    }
end

function Ru.Save(t)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    t = t or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = Ru.Get()
    b.rules = {
        post = oneOf(t.post or cur.post, Ru.POST, cur.post),
        reqMax = oneOf(t.reqMax or cur.reqMax, Ru.REQ_MAX, cur.reqMax),
        tidy = oneOf(tonumber(t.tidy) or cur.tidy, Ru.TIDY, cur.tidy),
        tpl = oneOf(t.tpl or cur.tpl, Ru.TPL, cur.tpl),
        rev = math.max(cur.rev + 1, math.floor(now())), by = playerName() or "", at = math.floor(now()),
    }
    notify()
    if GW.Sync and GW.Sync.BroadcastRules then pcall(GW.Sync.BroadcastRules) end
    Ru.Tidy()
    return true
end

-- Wire: { 1, "g", rev, by, at, post, reqMax, tidy, tpl }.
function Ru.Message()
    local r = Ru.Get()
    if r.rev <= 0 or not validName(r.by) then return nil end
    return { 1, "g", r.rev, r.by, r.at or 0, r.post, r.reqMax, r.tidy, r.tpl }
end

function Ru.ApplyRemote(p, sender, channel)
    if channel and channel ~= "GUILD" then return false, "channel" end
    local i
    for i = 3, 9 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local rev, at, by = int(p[3], 1, MAX_REV), int(p[5], 0, MAX_REV), plain(p[4])
    if not (rev and at and validName(by)) then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local crev = tonumber(b.rules.rev) or 0
    if crev > rev then return true, "older" end
    if crev == rev and (not validName(b.rules.by) or string.lower(b.rules.by) >= string.lower(by)) then return true, "older" end
    local was = b.rules.tidy
    b.rules = {
        post = oneOf(plain(p[6]), Ru.POST, Ru.DEFAULTS.post),
        reqMax = oneOf(plain(p[7]), Ru.REQ_MAX, Ru.DEFAULTS.reqMax),
        tidy = oneOf(tonumber(plain(p[8])), Ru.TIDY, Ru.DEFAULTS.tidy),
        tpl = oneOf(plain(p[9]), Ru.TPL, Ru.DEFAULTS.tpl),
        rev = rev, by = by, at = at,
    }
    notify()
    if b.rules.tidy ~= was then Ru.Tidy() end
    return true
end

-- Rule checks used by the stores.
function Ru.CanPostActivities()
    if Ru.Get().post == "officers" then return isOfficer() end
    return true
end

function Ru.CanSaveTemplates()
    if Ru.Get().tpl == "officers" then return isOfficer() end
    return true
end

function Ru.MaxRequestSecs()
    local R = GW.Data.Requests
    local id = Ru.Get().reqMax
    if R and R.ExpirySeconds then return R.ExpirySeconds(id) end
    return 14 * 86400
end

-- A finished activity or request older than the tidy-up period.
function Ru.IsStale(rec, kind, nowE)
    if type(rec) ~= "table" then return false end
    nowE = nowE or now()
    local rules = Ru.Get()
    if rules.rev <= 0 then return false end
    local cutoff = nowE - rules.tidy * 86400
    if kind == "activity" then
        if rec.recur == "weekly" and rec.state ~= "cancelled" then return false end
        local s = tonumber(rec.startAt)
        if rec.state == "cancelled" then return (tonumber(rec.updated) or 0) < cutoff end
        return s ~= nil and s < cutoff
    end
    if rec.state == "closed" or rec.state == "cancelled" or rec.state == "expired" then
        local t = math.max(tonumber(rec.updated) or 0, tonumber(rec.expires) or 0)
        return t < cutoff
    end
    return false
end

-- Remove stale finished items from this computer. Runs once after
-- login (in the existing deferred login step) and when the rules
-- change; never on a timer. Stale items are not passed on either.
function Ru.Tidy(nowE)
    local b = bucket()
    if not b then return 0 end
    local n, id, r = 0, nil, nil
    for id, r in pairs(b.activities or {}) do
        if Ru.IsStale(r, "activity", nowE) then b.activities[id] = nil; n = n + 1 end
    end
    for id, r in pairs(b.requests or {}) do
        if Ru.IsStale(r, "request", nowE) then b.requests[id] = nil; n = n + 1 end
    end
    if n > 0 and GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_ACTIVITIES")
        GW.Events.Dispatch("GW_REQUESTS")
    end
    return n
end

function Td._Reset() pendingI = {} end
