-- Guild Gate — put an activity on the game's guild calendar
-- (0.1.0-alpha.35). Only when the player presses the button, only
-- when the client exposes C_Calendar's event-creation calls, and only
-- when the game says this rank may add guild events. Never automatic.
-- It never opens or reskins the native calendar window.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local GC = {}
GW.GameCalendar = GC

GC.TITLE_MAX = 31
GC.DESC_MAX = 255

local function ns()
    local c = rawget(_G, "C_Calendar")
    if type(c) == "table" then return c end
    return nil
end

local function has(c, name) return c ~= nil and type(c[name]) == "function" end

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function call(c, name, ...)
    if not has(c, name) then return false end
    local ok, v = pcall(c[name], ...)
    if not ok then return false end
    v = plain(v)
    if v == false then return false, false end
    return true, v
end

local function creator(c)
    if has(c, "CreateGuildSignUpEvent") then return "CreateGuildSignUpEvent" end
    if has(c, "CreateGuildAnnouncementEvent") then return "CreateGuildAnnouncementEvent" end
    return nil
end

-- The client has what we need (and a realm clock to convert to).
function GC.Available()
    local c = ns()
    if not c or not creator(c) then return false end
    if not (has(c, "EventSetTitle") and has(c, "EventSetDate") and has(c, "EventSetTime") and has(c, "AddEvent")) then
        return false
    end
    return GW.Time and GW.Time.RealmOffset and GW.Time.RealmOffset() ~= nil or false
end

-- Does the game let this character add guild events?
function GC.Permitted()
    if not (GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()) then return false, "no-guild" end
    local c = ns()
    if has(c, "CanAddEvent") then
        local ok, v = call(c, "CanAddEvent")
        if not ok or v ~= true then return false, "denied" end
    end
    local g = rawget(_G, "CanEditGuildEvent")
    if type(g) == "function" then
        local ok, v = pcall(g)
        if ok then
            if plain(v) then return true end
            return false, "denied"
        end
    end
    local gi = rawget(_G, "C_GuildInfo")
    if type(gi) == "table" and type(gi.CanEditGuildEvent) == "function" then
        local ok, v = pcall(gi.CanEditGuildEvent)
        if ok then
            if plain(v) then return true end
            return false, "denied"
        end
    end
    -- No explicit flag on this client: officers only.
    if GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() then return true end
    return false, "denied"
end

-- Shown at all? (Hidden quietly when the client has no calendar API.)
function GC.Offer(act)
    if not GC.Available() then return false end
    if type(act) ~= "table" or not act.startAt or act.completedAt or act.state == "cancelled" then return false end
    local ok = GC.Permitted()
    return ok and true or false
end

local function addedTable()
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    if not (GW.Storage and GW.Storage.char) then return {} end
    GW.Storage.char.calAdded = GW.Storage.char.calAdded or {}
    return GW.Storage.char.calAdded
end

function GC.WasAdded(act)
    if type(act) ~= "table" or not act.id then return false end
    return addedTable()[act.id] == act.startAt
end

local function clip(s, n)
    s = tostring(s or ""):gsub("[%c]", " ")
    if #s <= n then return s end
    -- If the next byte is a continuation byte, drop the incomplete character.
    while n > 0 do
        local nextByte = s:byte(n + 1)
        if nextByte < 128 or nextByte >= 192 then break end
        n = n - 1
    end
    s = s:sub(1, n)
    return s
end

-- Realm date and time for the calendar, from the shared epoch.
function GC.RealmWhen(act)
    if not (act and act.startAt and GW.Time and GW.Time.RealmParts) then return nil end
    return GW.Time.RealmParts(act.startAt)
end

-- Press handler. Returns true, or false and a reason word.
function GC.Add(act)
    if type(act) ~= "table" or not act.startAt then return false, "no-time" end
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then return false, "combat" end
    if not GC.Available() then return false, "unavailable" end
    local ok, why = GC.Permitted()
    if not ok then return false, why end
    if act.state == "cancelled" then return false, "cancelled" end
    local now = GW.Time and GW.Time.Now and GW.Time.Now() or 0
    if act.startAt <= now then return false, "past" end
    if GC.WasAdded(act) then return false, "already" end
    local rp = GC.RealmWhen(act)
    if not rp then return false, "unavailable" end
    local c = ns()
    local L = GW.L or {}
    local title = act.title or ""
    if GW.Story and GW.Story.Mask then title = GW.Story.Mask(title, true) end
    local desc = act.description or ""
    if GW.Story and GW.Story.Mask then desc = GW.Story.Mask(desc, true) end
    local parts = {}
    if act.where and act.where ~= "" then parts[#parts + 1] = (L.CAL_WHERE or "Where") .. ": " .. act.where end
    if desc ~= "" then parts[#parts + 1] = desc end
    parts[#parts + 1] = L.CAL_FROM_GG or "Posted from Guild Gate."
    if not call(c, creator(c)) then return false, "failed" end
    if not call(c, "EventSetTitle", clip(title, GC.TITLE_MAX)) then return false, "failed" end
    if has(c, "EventSetDescription") and not call(c, "EventSetDescription", clip(table.concat(parts, " "), GC.DESC_MAX)) then return false, "failed" end
    local enum = rawget(_G, "Enum")
    if has(c, "EventSetType") and type(enum) == "table" and type(enum.CalendarEventType) == "table" and enum.CalendarEventType.Other then
        if not call(c, "EventSetType", enum.CalendarEventType.Other) then return false, "failed" end
    end
    -- Month, day, year; then hour, minute — realm time, as the game wants.
    if not call(c, "EventSetDate", rp.month, rp.day, rp.year) then return false, "failed" end
    if not call(c, "EventSetTime", rp.hour, rp.min) then return false, "failed" end
    if not call(c, "AddEvent") then return false, "failed" end
    addedTable()[act.id] = act.startAt
    GC._lastAdded = { title = clip(title, GC.TITLE_MAX), month = rp.month, day = rp.day, year = rp.year, hour = rp.hour, min = rp.min }
    return true
end
