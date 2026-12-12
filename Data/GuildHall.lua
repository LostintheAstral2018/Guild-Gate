-- Guild Gate — Guild Hall data (0.1.0-alpha.39).
--
-- Trophies: guild achievements Guild Gate notices from what the guild
-- shares (the first gathering, the first raid night, every trade
-- covered, …) plus trophies officers award by hand (op "V"). They are
-- about the guild as a whole: nobody is scored or ranked, and nothing
-- is granted in game.
--
-- Spotlight: an officer picks a member to highlight now and then, with
-- a short note (op "M"). Join anniversaries come from the join days
-- Guild Gate has recorded since alpha.38 (never guessed for the past);
-- officers pass on the join days they have seen (op "N", earliest wins).
--
-- Getting started: officers post a short, optional checklist for new
-- members (op "B", in parts). Each member's ticks stay on their own
-- computer and are never shared.
--
-- Everything here is only accepted from an officer. Nothing runs while
-- the window is closed: achievements are checked when the Guild Hall
-- is shown.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local T, S, O = {}, {}, {}
GW.Data.Trophies = T
GW.Data.Spotlight = S
GW.Data.Onboarding = O

local function L() return GW.L or {} end
local function str(k, fb) return L()[k] or fb end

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
        b.trophies = b.trophies or { auto = {}, list = {} }
        b.trophies.auto = b.trophies.auto or {}
        b.trophies.list = b.trophies.list or {}
        b.spotlight = b.spotlight or { rev = 0, history = {} }
        b.spotlight.history = b.spotlight.history or {}
        b.onboard = b.onboard or { rev = 0, items = {} }
        b.onboard.items = b.onboard.items or {}
        b.joins = b.joins or {}
    end
    return b, key
end

local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_HALL") end
end

local function count(t)
    local n, k = 0, nil
    for k in pairs(t or {}) do n = n + 1 end
    return n
end

local MAX_REV = 2147483647

-- ================================================================ trophies

T.MAX_TITLE = 40
T.MAX_NOTE = 80
T.MAX_AWARDS = 60
T.ICONS = { "cup", "star", "heart", "sword", "banner" }
local ICON_OK = { cup = true, star = true, heart = true, sword = true, banner = true }
T.ICON_FILE = {
    cup = "trophy_cup", star = "trophy_star", heart = "trophy_heart",
    sword = "trophy_sword", banner = "trophy_banner",
}

local RAIDS = { mc = true, ony = true, bwl = true, zg = true, aq20 = true }
local GATHERING = { "alchemy", "blacksmithing", "enchanting", "engineering", "herbalism",
    "leatherworking", "mining", "skinning", "tailoring" }

-- What the guild has shared, counted once per check.
function T.Facts()
    local b = bucket()
    local f = { acts = 0, raids = 0, mc = false, ony = false, helped = 0, crafters = 0,
        profs = {}, wishers = 0, welcome = false, joins = 0, members = 0,
        checklist = false, spotlight = false }
    if not b then return f end
    local Lo = GW.Data.Loot
    local _, a
    for _, a in pairs(b.activities or {}) do
        if type(a) == "table" and a.state ~= "cancelled" then
            f.acts = f.acts + 1
            local inst = Lo and Lo.ForActivity and Lo.ForActivity(a)
            local id = type(inst) == "table" and inst.id or nil
            if (id and RAIDS[id]) or (tonumber(a.size) or 0) >= 10 then f.raids = f.raids + 1 end
            if id == "mc" then f.mc = true end
            if id == "ony" then f.ony = true end
        end
    end
    local r
    for _, r in pairs(b.requests or {}) do
        if type(r) == "table" then
            local acc = r.accepted
            local hasAcc = (type(acc) == "string" and acc ~= "") or (type(acc) == "table" and next(acc) ~= nil)
            if r.state == "arranged" or (r.state == "closed" and hasAcc) then f.helped = f.helped + 1 end
        end
    end
    for _, r in pairs(b.crafters or {}) do
        if type(r) == "table" and type(r.profs) == "table" and next(r.profs) ~= nil then
            f.crafters = f.crafters + 1
            local k
            for k in pairs(r.profs) do f.profs[k] = true end
        end
    end
    for _, r in pairs(b.wishlists or {}) do
        if type(r) == "table" and type(r.items) == "table" and #r.items > 0 then f.wishers = f.wishers + 1 end
    end
    f.welcome = (tonumber(b.welcome and b.welcome.rev) or 0) > 0
    f.joins = count(b.joins)
    if GW.Data.Members and GW.Data.Members.Count then
        local ok, n = pcall(GW.Data.Members.Count)
        if ok and type(n) == "number" then f.members = n end
    end
    f.checklist = (tonumber(b.onboard.rev) or 0) > 0 and #b.onboard.items > 0
    f.spotlight = (tonumber(b.spotlight.rev) or 0) > 0
    return f
end

local function everyTrade(f)
    local i
    for i = 1, #GATHERING do
        if not f.profs[GATHERING[i]] then return false end
    end
    return true
end

-- Guild achievements, in the order they are shown when not yet earned.
T.AUTO = {
    { id = "first_act",  icon = "banner", title = "TRO_FIRST_ACT",  test = function(f) return f.acts >= 1 end },
    { id = "ten_acts",   icon = "banner", title = "TRO_TEN_ACTS",   test = function(f) return f.acts >= 10 end },
    { id = "first_raid", icon = "sword",  title = "TRO_FIRST_RAID", test = function(f) return f.raids >= 1 end },
    { id = "mc",         icon = "sword",  title = "TRO_MC",         test = function(f) return f.mc end },
    { id = "ony",        icon = "sword",  title = "TRO_ONY",        test = function(f) return f.ony end },
    { id = "first_help", icon = "heart",  title = "TRO_FIRST_HELP", test = function(f) return f.helped >= 1 end },
    { id = "ten_help",   icon = "heart",  title = "TRO_TEN_HELP",   test = function(f) return f.helped >= 10 end },
    { id = "workshop",   icon = "cup",    title = "TRO_WORKSHOP",   test = function(f) return f.crafters >= 5 end },
    { id = "trades",     icon = "cup",    title = "TRO_TRADES",     test = everyTrade },
    { id = "wishes",     icon = "star",   title = "TRO_WISHES",     test = function(f) return f.wishers >= 10 end },
    { id = "welcome",    icon = "banner", title = "TRO_WELCOME",    test = function(f) return f.welcome end },
    { id = "newface",    icon = "heart",  title = "TRO_NEWFACE",    test = function(f) return f.joins >= 1 end },
    { id = "m25",        icon = "cup",    title = "TRO_M25",        test = function(f) return f.members >= 25 end },
    { id = "m50",        icon = "cup",    title = "TRO_M50",        test = function(f) return f.members >= 50 end },
    { id = "m100",       icon = "cup",    title = "TRO_M100",       test = function(f) return f.members >= 100 end },
    { id = "checklist",  icon = "star",   title = "TRO_CHECKLIST",  test = function(f) return f.checklist end },
    { id = "spotlight",  icon = "star",   title = "TRO_SPOTLIGHT",  test = function(f) return f.spotlight end },
}

local FALLBACK = {
    TRO_FIRST_ACT = { "First gathering", "The guild posted its first activity." },
    TRO_TEN_ACTS = { "Busy calendar", "Ten activities posted for the guild." },
    TRO_FIRST_RAID = { "Raid night", "The guild planned its first raid." },
    TRO_MC = { "Into the Core", "A Molten Core run was planned." },
    TRO_ONY = { "Dragon's lair", "An Onyxia's Lair run was planned." },
    TRO_FIRST_HELP = { "A helping hand", "A guildmate's request found a helper." },
    TRO_TEN_HELP = { "Many hands", "Ten requests found a helper." },
    TRO_WORKSHOP = { "Workshop open", "Five members share their professions." },
    TRO_TRADES = { "Every trade", "All nine main professions are covered in the guild." },
    TRO_WISHES = { "Wish upon a drop", "Ten members keep a loot wishlist." },
    TRO_WELCOME = { "Open doors", "Officers wrote a welcome card for new members." },
    TRO_NEWFACE = { "New face", "Guild Gate saw a new member join." },
    TRO_M25 = { "Growing guild", "The guild reached 25 members." },
    TRO_M50 = { "Bustling hall", "The guild reached 50 members." },
    TRO_M100 = { "A great company", "The guild reached 100 members." },
    TRO_CHECKLIST = { "Clear path", "Officers posted a getting-started list." },
    TRO_SPOTLIGHT = { "In the spotlight", "The first member spotlight." },
}

function T.Label(key)
    local fb = FALLBACK[key] or { key, "" }
    return str(key, fb[1]), str(key .. "_DESC", fb[2])
end

-- Check the guild achievements. Returns the ones earned just now.
-- Called when the Guild Hall is shown, never on a timer.
function T.Evaluate()
    local b = bucket()
    if not b then return {} end
    local f = T.Facts()
    local fresh, i = {}, nil
    local t = math.floor(now())
    for i = 1, #T.AUTO do
        local a = T.AUTO[i]
        if not b.trophies.auto[a.id] then
            local ok, yes = pcall(a.test, f)
            if ok and yes then
                b.trophies.auto[a.id] = t
                fresh[#fresh + 1] = a
            end
        end
    end
    if #fresh > 0 then
        if GW.Data.Chronicle and GW.Data.Chronicle.Append then
            for i = 1, #fresh do
                local title = T.Label(fresh[i].title)
                GW.Data.Chronicle.Append({ kind = "trophy", text = title, t = t })
            end
        end
        notify()
    end
    return fresh
end

function T.EarnedCount()
    local b = bucket()
    local n, i = 0, nil
    for i = 1, #T.AUTO do
        if b and b.trophies.auto[T.AUTO[i].id] then n = n + 1 end
    end
    return n, #T.AUTO
end

-- The wall: officer trophies (newest first), then earned achievements
-- (newest first), then the ones still ahead (in order).
function T.Wall()
    local b = bucket()
    local out = {}
    if not b then return out end
    local awards, _, r = {}, nil, nil
    for _, r in pairs(b.trophies.list) do
        if type(r) == "table" and r.state ~= "x" then awards[#awards + 1] = r end
    end
    table.sort(awards, function(x, y)
        if (x.at or 0) ~= (y.at or 0) then return (x.at or 0) > (y.at or 0) end
        return tostring(x.id) < tostring(y.id)
    end)
    local i
    for i = 1, #awards do
        local a = awards[i]
        out[#out + 1] = { kind = "award", id = a.id, icon = a.icon, title = a.title,
            desc = a.note or "", earned = a.at, by = a.by }
    end
    local earned, ahead = {}, {}
    for i = 1, #T.AUTO do
        local a = T.AUTO[i]
        local title, desc = T.Label(a.title)
        local e = { kind = "auto", id = a.id, icon = a.icon, title = title, desc = desc,
            earned = b.trophies.auto[a.id], order = i }
        if e.earned then earned[#earned + 1] = e else ahead[#ahead + 1] = e end
    end
    table.sort(earned, function(x, y)
        if x.earned ~= y.earned then return x.earned > y.earned end
        return x.order < y.order
    end)
    for i = 1, #earned do out[#out + 1] = earned[i] end
    for i = 1, #ahead do out[#out + 1] = ahead[i] end
    return out
end

local function newTrophyId()
    local b = bucket()
    local base = string.format("V%X", math.floor(now()) % 0xFFFFFFF)
    local id, k = base, 0
    while b and b.trophies.list[id] and k < 99 do
        k = k + 1
        id = base .. string.format("%02d", k)
    end
    return id
end

local function pruneAwards(b)
    local live, id, r = {}, nil, nil
    local t = now()
    for id, r in pairs(b.trophies.list) do
        if type(r) ~= "table" then
            b.trophies.list[id] = nil
        elseif r.state == "x" then
            if t - (tonumber(r.at) or 0) > 30 * 86400 then b.trophies.list[id] = nil end
        else
            live[#live + 1] = r
        end
    end
    if #live > T.MAX_AWARDS then
        table.sort(live, function(x, y) return (x.at or 0) < (y.at or 0) end)
        local i
        for i = 1, #live - T.MAX_AWARDS do b.trophies.list[live[i].id] = nil end
    end
end

-- Officers only. fields: title, note, icon.
function T.Award(fields)
    fields = fields or {}
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    local title = clean(fields.title, T.MAX_TITLE)
    if title == "" then return false, "title" end
    local icon = ICON_OK[fields.icon or ""] and fields.icon or "cup"
    local b = bucket()
    if not b then return false, "no-guild" end
    local rec = { id = newTrophyId(), rev = 1, by = playerName() or "", at = math.floor(now()),
        icon = icon, title = title, note = clean(fields.note, T.MAX_NOTE), state = "ok" }
    b.trophies.list[rec.id] = rec
    pruneAwards(b)
    notify()
    if GW.Sync and GW.Sync.BroadcastTrophy then pcall(GW.Sync.BroadcastTrophy, rec) end
    return true, rec.id
end

function T.Remove(id)
    if not isOfficer() then return false, "officer" end
    local b = bucket()
    local r = b and b.trophies.list[id]
    if not r or r.state == "x" then return false, "missing" end
    r.state, r.rev, r.note = "x", (tonumber(r.rev) or 1) + 1, ""
    r.at = math.floor(now())
    notify()
    if GW.Sync and GW.Sync.BroadcastTrophy then pcall(GW.Sync.BroadcastTrophy, r) end
    return true
end

function T.Get(id)
    local b = bucket()
    return b and b.trophies.list[id] or nil
end

-- Wire: { 1, "V", id, rev, by, at, icon, state, title, note }.
function T.Message(r)
    if type(r) ~= "table" or not validName(r.by) then return nil end
    return { 1, "V", r.id, r.rev, r.by, r.at, r.icon, (r.state == "x") and "x" or "o",
        r.title or "", r.note or "" }
end

function T.Messages()
    local b = bucket()
    local out, _, r = {}, nil, nil
    if not b then return out end
    for _, r in pairs(b.trophies.list) do
        local m = T.Message(r)
        if m then out[#out + 1] = m end
    end
    table.sort(out, function(x, y) return tostring(x[3]) < tostring(y[3]) end)
    return out
end

function T.ApplyRemote(p, sender)
    local i
    for i = 3, 10 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local id, by = plain(p[3]), plain(p[5])
    if type(id) ~= "string" or not id:match("^V[%w]+$") or #id > 16 then return false, "bad" end
    if not validName(by) then return false, "bad" end
    local rev = int(p[4], 1, MAX_REV)
    local at = int(p[6], 0, MAX_REV)
    if not (rev and at) then return false, "bad" end
    if at > now() + 86400 then return false, "bad" end
    local icon = plain(p[7])
    if not ICON_OK[icon or ""] then icon = "cup" end
    local state = (plain(p[8]) == "x") and "x" or "ok"
    local title = clean(p[9], T.MAX_TITLE)
    if state ~= "x" and title == "" then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.trophies.list[id]
    if cur and (tonumber(cur.rev) or 0) >= rev then return true, "older" end
    b.trophies.list[id] = { id = id, rev = rev, by = by, at = at, icon = icon, title = title,
        note = (state == "x") and "" or clean(p[10], T.MAX_NOTE), state = state }
    pruneAwards(b)
    notify()
    return true
end

-- ================================================================ spotlight

S.MAX_NOTE = 110
S.MAX_HISTORY = 8
S.SOON_DAYS = 14
S.RECENT_DAYS = 30
-- Join days are only recorded from alpha.38 onward (Nov 2026).
S.JOIN_FLOOR = 1793491200 -- 2026-11-01 00:00 UTC

function S.Current()
    local b = bucket()
    local s = b and b.spotlight
    if not (s and (tonumber(s.rev) or 0) > 0 and validName(s.name)) then return nil end
    return { name = s.name, note = s.note or "", by = s.by, at = s.at, rev = s.rev }
end

function S.History()
    local b = bucket()
    local out, i = {}, nil
    if not b then return out end
    for i = 1, #b.spotlight.history do out[i] = b.spotlight.history[i] end
    return out
end

local function store(rev, by, at, name, note)
    local b = bucket()
    if not b then return false end
    local s = b.spotlight
    if validName(s.name) and not samePlayer(s.name, name) then
        table.insert(s.history, 1, { name = s.name, note = s.note or "", by = s.by, at = s.at })
        while #s.history > S.MAX_HISTORY do table.remove(s.history) end
    end
    s.rev, s.by, s.at, s.name, s.note = rev, by, at, name, note
    notify()
    return true
end

-- Officers only. name "" clears the spotlight.
function S.Set(name, note)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    name = plain(name)
    if type(name) == "string" then name = name:gsub("^%s+", ""):gsub("%s+$", "") end
    if name ~= "" then
        if not validName(name) then return false, "name" end
        local M = GW.Data.Members
        if M and M.Get and M.Count and (M.Count() or 0) > 0 then
            local m = M.Get(name)
            if not m then return false, "not-member" end
            name = m.shortName or m.name or name
            if type(name) == "string" then name = name:gsub("%-.*$", "") end
        end
    end
    local b = bucket()
    if not b then return false, "no-guild" end
    local rev = math.max((tonumber(b.spotlight.rev) or 0) + 1, math.floor(now()))
    store(rev, playerName() or "", math.floor(now()), name, clean(note, S.MAX_NOTE))
    if GW.Sync and GW.Sync.BroadcastSpotlight then pcall(GW.Sync.BroadcastSpotlight) end
    return true
end

-- A random member for officers who want an idea: never ranked or
-- scored, just someone not featured lately.
function S.Suggest(rng)
    local M = GW.Data.Members
    local list = (M and M.All and M.All()) or {}
    local skip = {}
    local cur = S.Current()
    if cur then skip[string.lower(cur.name)] = true end
    local h, i = S.History(), nil
    for i = 1, #h do if type(h[i].name) == "string" then skip[string.lower(h[i].name)] = true end end
    local pool = {}
    for i = 1, #list do
        local n = list[i].shortName or list[i].name
        if type(n) == "string" then
            n = n:gsub("%-.*$", "")
            if validName(n) and not skip[string.lower(n)] then pool[#pool + 1] = n end
        end
    end
    if #pool == 0 then return nil end
    rng = rng or (math and math.random)
    local k = rng and rng(1, #pool) or 1
    if type(k) ~= "number" or k < 1 or k > #pool then k = 1 end
    return pool[math.floor(k)]
end

-- Wire: { 1, "M", rev, by, at, name, note }.
function S.Message()
    local b = bucket()
    local s = b and b.spotlight
    if not (s and (tonumber(s.rev) or 0) > 0 and validName(s.by)) then return nil end
    return { 1, "M", s.rev, s.by, s.at or 0, s.name or "", s.note or "" }
end

function S.ApplyRemote(p, sender)
    local i
    for i = 3, 7 do if secret(p[i]) then return false, "secret" end end
    if secret(sender) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local rev, at = int(p[3], 1, MAX_REV), int(p[5], 0, MAX_REV)
    local by, name = plain(p[4]), plain(p[6])
    if not (rev and at and validName(by)) then return false, "bad" end
    if type(name) ~= "string" or (name ~= "" and not validName(name)) then return false, "bad" end
    if at > now() + 86400 then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local crev = tonumber(b.spotlight.rev) or 0
    if crev > rev then return true, "older" end
    if crev == rev and (not validName(b.spotlight.by) or string.lower(b.spotlight.by) >= string.lower(by)) then
        return true, "older"
    end
    store(rev, by, at, name, clean(p[7], S.MAX_NOTE))
    return true
end

-- ------------------------------------------------ join days and anniversaries

local function civil(at)
    local p = GW.Time.LocalParts(at)
    return p.year, p.month, p.day
end

local function isLeap(y) return (y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0 end

local function dayNo(y, m, d)
    if m == 2 and d == 29 and not isLeap(y) then d = 28 end
    return GW.Time.DaysFromCivil(y, m, d)
end

-- Is this name still in the guild? Unknown (no roster yet) counts as yes.
local function stillHere(name)
    local M = GW.Data.Members
    if not (M and M.Get and M.Count) then return true end
    local ok, n = pcall(M.Count)
    if not ok or (n or 0) == 0 then return true end
    return M.Get(name) ~= nil
end

-- { today = {name, years}, soon = {name, years, days}, recent = {name, days, at} }
function S.Anniversaries(nowE)
    local out = { today = {}, soon = {}, recent = {} }
    local b = bucket()
    if not (b and GW.Time and GW.Time.LocalParts) then return out end
    nowE = nowE or now()
    local ty, tm, td = civil(nowE)
    local today = dayNo(ty, tm, td)
    local _, j
    for _, j in pairs(b.joins) do
        local at = type(j) == "table" and tonumber(j.at)
        if at and validName(j.name) and stillHere(j.name) then
            local jy, jm, jd = civil(at)
            local since = today - dayNo(jy, jm, jd)
            if since >= 0 and since <= S.RECENT_DAYS then
                out.recent[#out.recent + 1] = { name = j.name, days = since, at = at }
            end
            local y = ty
            if dayNo(ty, jm, jd) < today then y = ty + 1 end
            if y <= jy then y = jy + 1 end
            local untilD = dayNo(y, jm, jd) - today
            local years = y - jy
            if untilD == 0 then
                out.today[#out.today + 1] = { name = j.name, years = years }
            elseif untilD > 0 and untilD <= S.SOON_DAYS then
                out.soon[#out.soon + 1] = { name = j.name, years = years, days = untilD }
            end
        end
    end
    table.sort(out.today, function(x, y) return string.lower(x.name) < string.lower(y.name) end)
    table.sort(out.soon, function(x, y)
        if x.days ~= y.days then return x.days < y.days end
        return string.lower(x.name) < string.lower(y.name)
    end)
    table.sort(out.recent, function(x, y)
        if x.at ~= y.at then return x.at > y.at end
        return string.lower(x.name) < string.lower(y.name)
    end)
    return out
end

-- My own anniversary today: years in the guild, or nil.
function S.MyAnniversary(nowE)
    local me = playerName()
    local a = S.Anniversaries(nowE)
    local i
    for i = 1, #a.today do
        if samePlayer(a.today[i].name, me) then return a.today[i].years end
    end
    return nil
end

-- Record a join day: the earliest one seen wins, within sane bounds.
function S.NoteJoinAt(name, at)
    name, at = plain(name), int(at, S.JOIN_FLOOR, MAX_REV)
    if not (validName(name) and at) then return false end
    if at > now() + 86400 then return false end
    local b = bucket()
    if not b then return false end
    local k = string.lower(name)
    local cur = b.joins[k]
    if type(cur) == "table" and tonumber(cur.at) and tonumber(cur.at) <= at then return true, "older" end
    b.joins[k] = { name = name, at = at }
    local maxJ = (GW.Data.Welcome and GW.Data.Welcome.MAX_JOINS) or 200
    if count(b.joins) > maxJ then
        local oldestK, oldestAt, kk, v = nil, nil, nil, nil
        for kk, v in pairs(b.joins) do
            if type(v) == "table" and (not oldestAt or (tonumber(v.at) or 0) < oldestAt) then
                oldestK, oldestAt = kk, tonumber(v.at) or 0
            end
        end
        if oldestK then b.joins[oldestK] = nil end
    end
    return true
end

-- Wire: { 1, "N", "name~at^name~at…" }, officers only, newest join days
-- first (within the last 400 days), at most 60 in all.
S.SHARE_MAX = 60
function S.JoinMessages()
    local b = bucket()
    local out = {}
    if not b then return out end
    local list, _, j = {}, nil, nil
    local floor = now() - 400 * 86400
    for _, j in pairs(b.joins) do
        if type(j) == "table" and validName(j.name) and tonumber(j.at) and j.at >= S.JOIN_FLOOR and j.at >= floor then
            list[#list + 1] = j
        end
    end
    table.sort(list, function(x, y)
        if x.at ~= y.at then return x.at > y.at end
        return string.lower(x.name) < string.lower(y.name)
    end)
    local buf, i = {}, nil
    local len = 0
    for i = 1, math.min(#list, S.SHARE_MAX) do
        local s = list[i].name .. "~" .. math.floor(list[i].at)
        if len + #s + 1 > 220 and #buf > 0 then
            out[#out + 1] = { 1, "N", table.concat(buf, "^") }
            buf, len = {}, 0
        end
        buf[#buf + 1] = s
        len = len + #s + 1
    end
    if #buf > 0 then out[#out + 1] = { 1, "N", table.concat(buf, "^") } end
    return out
end

function S.ApplyJoins(p, sender)
    if secret(sender) or secret(p[3]) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local s = plain(p[3])
    if type(s) ~= "string" or #s > 240 then return false, "bad" end
    local n, rec = 0, nil
    for rec in string.gmatch(s, "[^%^]+") do
        local name, at = rec:match("^([^~]+)~(%d+)$")
        if name and S.NoteJoinAt(name, tonumber(at)) then n = n + 1 end
        if n >= 30 then break end
    end
    if n > 0 then notify() end
    return true, n
end

-- ================================================================ onboarding

O.MAX_ITEMS = 8
O.MAX_ITEM = 60
O.MAX_PARTS = 4
O.NEW_DAYS = 30

local function charOnboard(create)
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    local ch = GW.Storage and GW.Storage.char
    local _, key = bucket()
    if not (ch and key) then return nil end
    ch.onboard = ch.onboard or {}
    if not ch.onboard[key] and create then ch.onboard[key] = { done = {} } end
    local st = ch.onboard[key]
    if st then st.done = st.done or {} end
    return st
end

local function itemKey(text) return string.lower(text or "") end

function O.Items()
    local b = bucket()
    local out, seen = {}, {}
    if not b then return out end
    for _, item in ipairs(b.onboard.items) do
        local key = itemKey(item)
        -- Completion is stored by text, so identical steps share one row.
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = item
        end
    end
    return out
end

function O.Raw()
    local b = bucket()
    return b and b.onboard or nil
end

function O.Has() return #O.Items() > 0 end

function O.IsDone(text)
    local st = charOnboard(false)
    return st and st.done[itemKey(text)] and true or false
end

function O.SetDone(text, on)
    local st = charOnboard(true)
    if not st or type(text) ~= "string" or text == "" then return false end
    st.done[itemKey(text)] = on and true or nil
    notify()
    return true
end

function O.Toggle(text) return O.SetDone(text, not O.IsDone(text)) end

function O.Progress()
    local items, n, i = O.Items(), 0, nil
    for i = 1, #items do if O.IsDone(items[i]) then n = n + 1 end end
    return n, #items
end

function O.Hidden()
    local st = charOnboard(false)
    return st and st.hidden and true or false
end

function O.SetHidden(on)
    local st = charOnboard(true)
    if not st then return false end
    st.hidden = on and true or nil
    notify()
    return true
end

-- Joined within the last 30 days (by a recorded join day).
function O.IsNewMember(nowE)
    local me = playerName()
    local W = GW.Data.Welcome
    local at = me and W and W.JoinedAt and W.JoinedAt(me)
    if not at then return false end
    return (nowE or now()) - at <= O.NEW_DAYS * 86400
end

-- Should Guild Gate point this member at the list?
function O.ShouldNudge(nowE)
    if not O.Has() or O.Hidden() or not O.IsNewMember(nowE) then return false end
    local d, t = O.Progress()
    return d < t
end

local function storeList(items, rev, by, at)
    local b = bucket()
    if not b then return false end
    b.onboard = { rev = rev, by = by, at = at, items = items }
    notify()
    return true
end

-- Officers only. An empty list takes the checklist down.
function O.Save(items)
    if not inGuild() then return false, "no-guild" end
    if not isOfficer() then return false, "officer" end
    local list, i = {}, nil
    for i = 1, #(items or {}) do
        local t = clean(items[i], O.MAX_ITEM)
        if t ~= "" and #list < O.MAX_ITEMS then list[#list + 1] = t end
    end
    local b = bucket()
    if not b then return false, "no-guild" end
    local rev = math.max((tonumber(b.onboard.rev) or 0) + 1, math.floor(now()))
    storeList(list, rev, playerName() or "", math.floor(now()))
    if GW.Sync and GW.Sync.BroadcastOnboarding then pcall(GW.Sync.BroadcastOnboarding) end
    return true
end

-- Wire: { 1, "B", rev, by, part, parts, chunk } with chunk a slice of
-- "item^item…" ("" when the list was taken down).
function O.Messages()
    local b = bucket()
    local w = b and b.onboard
    if not (w and (tonumber(w.rev) or 0) > 0 and validName(w.by)) then return {} end
    local s = table.concat(w.items or {}, "^")
    local room = math.min(200, 255 - (#w.by + #tostring(w.rev) + 14))
    local chunks, pos = {}, 1
    repeat
        chunks[#chunks + 1] = s:sub(pos, pos + room - 1)
        pos = pos + room
    until pos > #s
    local out, i = {}, nil
    for i = 1, math.min(#chunks, O.MAX_PARTS) do
        out[i] = { 1, "B", w.rev, w.by, i, #chunks, chunks[i] }
    end
    return out
end

local pendingB = {}

function O.ApplyRemote(p, sender)
    if secret(sender) or secret(p[4]) or secret(p[7]) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local by = plain(p[4])
    if not validName(by) then return false, "bad" end
    local rev, part, parts = int(p[3], 1, MAX_REV), int(p[5], 1, O.MAX_PARTS), int(p[6], 1, O.MAX_PARTS)
    if not (rev and part and parts) or part > parts then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local crev = tonumber(b.onboard.rev) or 0
    if crev > rev then return true, "older" end
    if crev == rev and (not validName(b.onboard.by) or string.lower(b.onboard.by) >= string.lower(by)) then
        return true, "older"
    end
    local k = string.lower(sender) .. "\n" .. string.lower(by) .. "\n" .. rev
    if not pendingB[k] and count(pendingB) >= 8 then pendingB = {} end
    local buf = pendingB[k]
    if not buf or buf.parts ~= parts then
        buf = { parts = parts, got = {}, n = 0 }
        pendingB[k] = buf
    end
    if not buf.got[part] then
        local chunk = plain(p[7])
        if type(chunk) ~= "string" then chunk = "" end
        if #chunk > 220 then pendingB[k] = nil; return false, "size" end
        buf.got[part] = chunk
        buf.n = buf.n + 1
    end
    if buf.n < buf.parts then return true, "part" end
    pendingB[k] = nil
    local s = table.concat(buf.got, "", 1, buf.parts)
    local list, f = {}, nil
    for f in string.gmatch(s .. "^", "([^%^]*)%^") do
        local t = clean(f, O.MAX_ITEM)
        if t ~= "" and #list < O.MAX_ITEMS then list[#list + 1] = t end
    end
    storeList(list, rev, by, now())
    return true
end

function T._Reset() pendingB = {} end
