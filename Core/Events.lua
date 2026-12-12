-- Guild Gate — event bus.
-- RegisterEvent is never called for a denied event, even inside pcall:
-- the Forever client can still show a blocked-action popup.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Events = {}
GW.Events = Events

local DENY = {
    COMBAT_LOG_EVENT_UNFILTERED = true,
    COMBAT_LOG_EVENT = true,
}

function Events.IsAllowed(event)
    if type(event) ~= "string" or event == "" then return false end
    if event:sub(1, 3) == "GW_" then return true end
    if DENY[event] then return false end
    if event:sub(1, 11) == "COMBAT_LOG" then return false end
    if GW.Compat and GW.Compat.HasNS("C_EventUtils", "IsEventValid") then
        local ok, valid = GW.Compat.PCallNS("C_EventUtils", "IsEventValid", event)
        if ok and valid == false then return false end
    end
    return true
end

local listeners = {} -- event -> { {fn, owner}, ... }
local registered = {}
local frame

local function ensureFrame()
    if frame then return frame end
    if not CreateFrame then return nil end
    frame = CreateFrame("Frame", "GuildWaystationEventFrame")
    frame:SetScript("OnEvent", function(_, event, ...)
        Events.Dispatch(event, ...)
    end)
    return frame
end

-- -- hotfix: secret-safe: event payloads that arrive secret are handed on as nil.
local function plainArgs(...)
    local C = GW.Compat
    local n = select("#", ...)
    if n == 0 or not (C and C.Plain) then return ... end
    local t = { ... }
    for i = 1, n do t[i] = C.Plain(t[i]) end
    return unpack(t, 1, n)
end

local dispatchList
function Events.Dispatch(event, ...)
    local list = listeners[event]
    if not list then return end
    return dispatchList(list, event, plainArgs(...))
end

dispatchList = function(list, event, ...)
    local i
    for i = 1, #list do
        local item = list[i]
        if item and item.fn then
            local ok, err = pcall(item.fn, event, ...)
            if not ok and GW.NoteError then
                GW.NoteError("event:" .. tostring(event), err)
            end
        end
    end
end

function Events.On(event, fn, owner)
    if not Events.IsAllowed(event) then
        return false
    end
    if type(fn) ~= "function" then return false end
    listeners[event] = listeners[event] or {}
    listeners[event][#listeners[event] + 1] = { fn = fn, owner = owner }
    if event:sub(1, 3) == "GW_" then return true end
    if not registered[event] then
        local f = ensureFrame()
        if f and f.RegisterEvent then
            -- Never wrap a denied event; IsAllowed already filtered.
            -- pcall here is only for unexpected invalid names, and we
            -- still skip anything C_EventUtils rejects.
            local ok = pcall(f.RegisterEvent, f, event)
            if ok then registered[event] = true end
            return ok
        end
        -- Harness / no CreateFrame: still keep the listener.
        registered[event] = true
    end
    return true
end

function Events.Off(event, owner)
    local list = listeners[event]
    if not list then return end
    local i
    for i = #list, 1, -1 do
        if list[i].owner == owner then
            table.remove(list, i)
        end
    end
end

function Events.OnUpdate(fn, owner)
    local f = ensureFrame()
    if not f then return false end
    -- A single shared OnUpdate is not started unless asked; modules
    -- should prefer events. Provided for timers if C_Timer is missing.
    f._updates = f._updates or {}
    f._updates[#f._updates + 1] = { fn = fn, owner = owner }
    GW.Compat.GuardedOnUpdate(f, function(_, elapsed)
        local list = f._updates
        local i
        -- A callback that errors is dropped after its first error.
        for i = #list, 1, -1 do
            local ok, err = pcall(list[i].fn, elapsed)
            if not ok then
                table.remove(list, i)
                if GW.NoteError then GW.NoteError("onupdate", err) end
            end
        end
        if #list == 0 then f:SetScript("OnUpdate", nil) end
    end, "noHide")
    return true
end
