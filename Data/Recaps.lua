-- Guild Gate — a richer Chronicle (0.1.0-alpha.42, Week 22).
-- Organizer recaps (op "s"): the organizer of an activity can write a
-- short note about how it went, once it has started. One per activity;
-- a new save replaces the old one. Officers can take one down.
-- Thanks (op "h"): anyone can thank a guildmate in a short line,
-- optionally for an activity. Thanks are optional, never counted per
-- person, never ranked, and the thanker can take theirs back.
-- Both are shown in the Chronicle next to what Guild Gate saw; nothing
-- here is read from the game or guessed.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Rp, Th = {}, {}
GW.Data.Recaps = Rp
GW.Data.Thanks = Th

local MAX_REV = 2147483647
Rp.MAX_TEXT = 120
Rp.MAX_TITLE = 32
Rp.MAX_KEEP = 60
Th.MAX_NOTE = 80
Th.MAX_KEEP = 100
Th.PER_DAY = 3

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
local function validId(s)
    s = plain(s)
    return type(s) == "string" and s ~= "" and #s <= 20 and not s:find("[%c|%^~\\:]")
end
local function int(v, lo, hi)
    v = tonumber(plain(v))
    if not v or v ~= math.floor(v) then return nil end
    if (lo and v < lo) or (hi and v > hi) then return nil end
    return v
end
-- Clean first, then cut on a UTF-8 boundary.
local function clean(s, max)
    if GW.Data.Welcome and GW.Data.Welcome.Clean then return GW.Data.Welcome.Clean(s, max) end
    s = plain(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("[%c|%^~\\]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if #s <= max then return s end
    local cut = max
    while cut > 0 do
        local c = s:byte(cut + 1)
        if not c or c < 128 or c >= 192 then break end
        cut = cut - 1
    end
    return s:sub(1, cut)
end
Rp._Clean = clean
local function bucket()
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil end
    local b = GW.Storage.GuildBucket()
    if b then
        b.recaps = b.recaps or {}
        b.thanks = b.thanks or {}
    end
    return b
end
local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_CHRONICLE") end
end
local function share(fn, ...)
    notify()
    if GW.Sync and GW.Sync[fn] then pcall(GW.Sync[fn], ...) end
end
local function activity(id)
    local A = GW.Data.Activities
    return A and A.Get and A.Get(id) or nil
end
local function started(act, t)
    if type(act) ~= "table" then return false end
    if act.state == "cancelled" then return false end
    local s = tonumber(act.startAt)
    if s then return s <= (t or now()) end
    -- No exact start (free-text time): once it was posted.
    return true
end
local function prune(tbl, keep, field)
    local list, id, r = {}, nil, nil
    for id, r in pairs(tbl) do list[#list + 1] = { id = id, at = tonumber(r[field]) or 0 } end
    if #list <= keep then return end
    table.sort(list, function(a, b) if a.at ~= b.at then return a.at > b.at end return a.id < b.id end)
    local i
    for i = keep + 1, #list do tbl[list[i].id] = nil end
end

-- ================================================================ recaps

-- My activities that have started and can take a recap (newest first).
function Rp.Writable()
    local A = GW.Data.Activities
    local out = {}
    if not (A and A.Query) then return out end
    local name, t = me(), now()
    local _, act
    for _, act in ipairs(A.Query({ filter = "all" })) do
        if same(act.author, name) and started(act, t) then out[#out + 1] = act end
    end
    table.sort(out, function(a, b)
        local x, y = tonumber(a.startAt) or tonumber(a.created) or 0, tonumber(b.startAt) or tonumber(b.created) or 0
        if x ~= y then return x > y end
        return (a.id or "") < (b.id or "")
    end)
    return out
end

function Rp.CanWrite(actId)
    local act = activity(actId)
    return act ~= nil and same(act.author, me()) and started(act) or false
end

function Rp.Get(actId)
    local b = bucket()
    local r = b and b.recaps[actId or ""]
    if r and r.state == "x" then return nil end
    return r
end

function Rp.Save(actId, text)
    if not inGuild() then return false, "no-guild" end
    local b = bucket()
    local act = activity(actId)
    if not (b and act) then return false, "missing" end
    if not same(act.author, me()) then return false, "organizer" end
    if not started(act) then return false, "early" end
    text = clean(text, Rp.MAX_TEXT)
    if text == "" then return false, "text" end
    local old = b.recaps[act.id]
    local rev = math.max(((old and tonumber(old.rev)) or 0) + 1, math.floor(now()))
    local r = { id = act.id, rev = rev, by = me(), at = math.floor(now()), state = "o",
        title = clean(act.title, Rp.MAX_TITLE), text = text }
    b.recaps[act.id] = r
    prune(b.recaps, Rp.MAX_KEEP, "at")
    share("BroadcastRecap", r)
    return true
end

function Rp.CanRemove(actId)
    local r = Rp.Get(actId)
    return r ~= nil and (same(r.by, me()) or isOfficer())
end

function Rp.Remove(actId)
    local b = bucket()
    local r = b and b.recaps[actId or ""]
    if not r or r.state == "x" then return false, "missing" end
    if not (same(r.by, me()) or isOfficer()) then return false, "denied" end
    r.rev = math.max((tonumber(r.rev) or 0) + 1, math.floor(now()))
    r.state, r.text = "x", ""
    share("BroadcastRecap", r)
    return true
end

function Rp.List()
    local b = bucket()
    local out = {}
    if not b then return out end
    local _, r
    for _, r in pairs(b.recaps) do
        if type(r) == "table" and r.state == "o" then out[#out + 1] = r end
    end
    table.sort(out, function(a, c) if a.at ~= c.at then return a.at > c.at end return a.id < c.id end)
    return out
end

-- Wire: { 1, "s", actId, rev, by, at, state, title, text }.
function Rp.Message(r)
    if type(r) ~= "table" or not validId(r.id) or not validName(r.by) then return nil end
    return { 1, "s", r.id, r.rev, r.by, r.at, r.state, r.title or "", r.text or "" }
end

function Rp.AllMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local mine, off = me(), isOfficer()
    local _, r
    for _, r in pairs(b.recaps) do
        if type(r) == "table" and (off or same(r.by, mine)) then
            local m = Rp.Message(r)
            if m then out[#out + 1] = m end
        end
    end
    table.sort(out, function(a, c) return a[3] < c[3] end)
    return out
end

function Rp.ApplyRemote(p, sender)
    local i
    for i = 3, 9 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    local id, by, state = plain(p[3]), plain(p[5]), plain(p[7])
    local rev, at = int(p[4], 1, MAX_REV), int(p[6], 0, MAX_REV)
    if not (validName(sender) and validName(by) and validId(id) and rev and at) then return false, "bad" end
    if rev > now() + 86400 or at > now() + 86400 then return false, "bad" end
    if state ~= "o" and state ~= "x" then return false, "bad" end
    local off = isOfficerSender(sender)
    if not (same(sender, by) or off) then return false, "denied" end
    -- Only the organizer writes one (when we know the activity).
    local act = activity(id)
    if state == "o" and act and not same(act.author, by) then return false, "denied" end
    if state == "o" and not same(sender, by) and not off then return false, "denied" end
    local text = clean(p[9], Rp.MAX_TEXT)
    if state == "o" and text == "" then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.recaps[id]
    -- A supplied author name is not permission to replace/delete another recap.
    -- Officers may remove records; normal members must own the existing record
    -- (or be the known organizer when the recap has not arrived yet).
    if cur and not same(cur.by, by) then return false, "denied" end
    if state == "x" and not off then
        local owner = cur and cur.by or (act and act.author)
        if not owner or not same(sender, owner) then return false, "denied" end
    end
    if cur and (tonumber(cur.rev) or 0) >= rev then return true, "older" end
    b.recaps[id] = { id = id, rev = rev, by = by, at = at, state = state,
        title = clean(p[8], Rp.MAX_TITLE), text = (state == "o") and text or "" }
    prune(b.recaps, Rp.MAX_KEEP, "at")
    notify()
    return true
end

-- ================================================================ thanks

local function newId(by, t)
    local h, s, i = 0, tostring(by) .. ":" .. tostring(t), nil
    for i = 1, #s do h = (h * 31 + s:byte(i)) % 1679616 end
    return string.format("%x%x", math.floor(t) % 1048576, h)
end

function Th.SentToday()
    local b = bucket()
    if not b then return 0 end
    local t, n, name = now(), 0, me()
    local _, r
    for _, r in pairs(b.thanks) do
        if type(r) == "table" and same(r.by, name) and (tonumber(r.at) or 0) > t - 86400 then n = n + 1 end
    end
    return n
end

function Th.Send(to, note, actId)
    if not inGuild() then return false, "no-guild" end
    local b = bucket()
    if not b then return false, "no-guild" end
    to = plain(to)
    if type(to) == "string" then to = to:gsub("^%s+", ""):gsub("%s+$", "") end
    if not validName(to) then return false, "name" end
    if same(to, me()) then return false, "self" end
    if GW.Data.Members and GW.Data.Members.All and GW.Data.Members.Get then
        local all = GW.Data.Members.All()
        if all and #all > 0 then
            local m = GW.Data.Members.Get(to)
            if not m then return false, "not-member" end
            local full = plain(m.name)
            if validName(full) then to = full end
        end
    end
    note = clean(note, Th.MAX_NOTE)
    if note == "" then return false, "note" end
    if Th.SentToday() >= Th.PER_DAY then return false, "cap" end
    if actId ~= nil and not (validId(actId) and activity(actId)) then actId = nil end
    local t = math.floor(now())
    local id = newId(me(), t)
    while b.thanks[id] do id = id .. "a" end
    local r = { id = id, rev = t, by = me(), at = t, state = "o", to = to, act = actId or "", note = note }
    b.thanks[id] = r
    prune(b.thanks, Th.MAX_KEEP, "at")
    share("BroadcastThanks", r)
    return true, id
end

function Th.CanWithdraw(id)
    local b = bucket()
    local r = b and b.thanks[id or ""]
    return r ~= nil and r.state == "o" and (same(r.by, me()) or isOfficer())
end

function Th.Withdraw(id)
    local b = bucket()
    local r = b and b.thanks[id or ""]
    if not r or r.state ~= "o" then return false, "missing" end
    if not (same(r.by, me()) or isOfficer()) then return false, "denied" end
    r.rev = math.max((tonumber(r.rev) or 0) + 1, math.floor(now()))
    r.state, r.note = "x", ""
    share("BroadcastThanks", r)
    return true
end

-- Newest first. Never totals per person.
function Th.List()
    local b = bucket()
    local out = {}
    if not b then return out end
    local _, r
    for _, r in pairs(b.thanks) do
        if type(r) == "table" and r.state == "o" then out[#out + 1] = r end
    end
    table.sort(out, function(a, c) if a.at ~= c.at then return a.at > c.at end return a.id < c.id end)
    return out
end

-- Wire: { 1, "h", id, rev, by, at, state, to, actId, note }.
function Th.Message(r)
    if type(r) ~= "table" or not validId(r.id) or not validName(r.by) or not validName(r.to) then return nil end
    return { 1, "h", r.id, r.rev, r.by, r.at, r.state, r.to, r.act or "", r.note or "" }
end

function Th.AllMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local mine, off = me(), isOfficer()
    local _, r
    for _, r in pairs(b.thanks) do
        if type(r) == "table" and (off or same(r.by, mine)) then
            local m = Th.Message(r)
            if m then out[#out + 1] = m end
        end
    end
    table.sort(out, function(a, c) return a[3] < c[3] end)
    return out
end

function Th.ApplyRemote(p, sender)
    local i
    for i = 3, 10 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    local id, by, state, to, act = plain(p[3]), plain(p[5]), plain(p[7]), plain(p[8]), plain(p[9])
    local rev, at = int(p[4], 1, MAX_REV), int(p[6], 0, MAX_REV)
    if not (validName(sender) and validName(by) and validName(to) and validId(id) and rev and at) then return false, "bad" end
    if rev > now() + 86400 or at > now() + 86400 then return false, "bad" end
    if state ~= "o" and state ~= "x" then return false, "bad" end
    if same(by, to) then return false, "bad" end
    -- Only the thanker sends their own; officers may pass on or take down.
    if not (same(sender, by) or isOfficerSender(sender)) then return false, "denied" end
    local note = clean(p[10], Th.MAX_NOTE)
    if state == "o" and note == "" then return false, "bad" end
    if type(act) ~= "string" or (act ~= "" and not validId(act)) then act = "" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.thanks[id]
    if cur and (tonumber(cur.rev) or 0) >= rev then return true, "older" end
    if cur and not same(cur.by, by) then return false, "denied" end
    b.thanks[id] = { id = id, rev = rev, by = by, at = at, state = state, to = to, act = act,
        note = (state == "o") and note or "" }
    prune(b.thanks, Th.MAX_KEEP, "at")
    notify()
    return true
end

-- ================================================================ history

-- One clear list for the Chronicle: what Guild Gate saw, recaps and
-- thanks, newest first, each with where it came from.
-- filter: "all", "notes" (recaps and thanks), "addon", "game".
function Rp.History(filter, limit)
    filter = filter or "all"
    limit = limit or 100
    local out = {}
    local Cs = GW.Data.Chronicle
    if filter ~= "notes" and Cs and Cs.Query then
        local q = { limit = limit }
        if filter == "game" or filter == "addon" then q.source = filter end
        local _, e
        for _, e in ipairs(Cs.Query(q)) do out[#out + 1] = e end
    end
    if filter == "all" or filter == "notes" then
        local _, r
        for _, r in ipairs(Rp.List()) do
            out[#out + 1] = { t = r.at, kind = "recap", text = (r.title ~= "" and (r.title .. ": ") or "") .. r.text,
                author = r.by, source = same(r.by, me()) and "local" or "sync", entity = r.id, recap = r.id }
        end
        local showThanks = not (GW.Storage and GW.Storage.Get and GW.Storage.Get("hideThanks", false))
        if showThanks then
            for _, r in ipairs(Th.List()) do
                out[#out + 1] = { t = r.at, kind = "thanks", text = r.by .. " thanked " .. r.to .. ": " .. r.note,
                    author = r.by, source = same(r.by, me()) and "local" or "sync", entity = r.act, thanks = r.id }
            end
        end
    end
    table.sort(out, function(a, c)
        local x, y = tonumber(a.t) or 0, tonumber(c.t) or 0
        if x ~= y then return x > y end
        return (a.kind or "") < (c.kind or "")
    end)
    while #out > limit do table.remove(out) end
    return out
end

-- The oldest thing Guild Gate has in its log, for an honest "seen since".
function Rp.SeenSince()
    local b = GW.Storage and GW.Storage.GuildBucket and GW.Storage.GuildBucket()
    local first, i = nil, nil
    if b and type(b.chronicle) == "table" then
        for i = 1, #b.chronicle do
            local t = tonumber(b.chronicle[i] and b.chronicle[i].t)
            if t and t > 0 and (not first or t < first) then first = t end
        end
    end
    return first
end
