-- Session-only evidence for the organizer reviewing an activity.
-- A successful encounter never edits an activity or records attendance.
local ADDON, GW = ...
local A, Loot, E, C = GW.Data.Activities, GW.Data.Loot, GW.Events, GW.Compat

-- Final encounters from the existing built-in raid templates. Match the
-- game-reported raid and encounter names exactly. Unknown names, including
-- localized names not listed here, leave manual confirmation available.
local finalBoss = {
    aq20 = "Ossirian the Unscarred",
    bwl = "Nefarian",
    mc = "Ragnaros",
    ony = "Onyxia",
    zg = "Hakkar",
}
local RUN_WINDOW = 4 * 60 * 60
local HINT_LIFETIME = 90 * 60
local recent, observedGuild = {}, nil

local Suggestions = {}
GW.Data.CompletionSuggestions = Suggestions

local function currentGuild()
    local guild = GW.Identity.GuildKey()
    if guild ~= observedGuild then
        recent = {}
        observedGuild = guild
    end
    return guild
end

function Suggestions.ForActivity(act)
    if not currentGuild() or not A.CanComplete(act) then return end
    local evidence = recent[act.template]
    if not evidence or act.id ~= evidence.id or act.rev ~= evidence.rev then return end
    local age = GW.Time.Now() - evidence.at
    if age >= 0 and age < HINT_LIFETIME then return evidence.boss end
end

local function withConfirmedGuildmate(act)
    local size = C.CallNamed("GetNumGroupMembers")
    if type(size) ~= "number" or size < 2 or size > 40 or size % 1 ~= 0 then return false end
    for i = 1, size do
        local unit = "raid" .. i
        if C.CallNamed("UnitIsInMyGuild", unit) == true then
            local name, realm = C.CallNamed("UnitFullName", unit)
            if type(name) == "string" and name ~= "" and type(realm) == "string" then
                if realm ~= "" then name = name .. "-" .. realm end
                if not A.SamePlayer(name, act.author) and A.SeatOf(act, name) == "going" then
                    return true
                end
            end
        end
    end
    return false
end

local function encounterEnded(_, encounterID, boss, _, _, success)
    if success ~= 1 or type(encounterID) ~= "number" or encounterID <= 0 then return end
    local guild = currentGuild()
    if not guild then return end
    local name, instanceType = C.CallNamed("GetInstanceInfo")
    if instanceType ~= "raid" then return end

    local template
    for id, final in pairs(finalBoss) do
        local raid = Loot.Get(id)
        if boss == final and raid and name == raid.name then
            template = id
            break
        end
    end
    if not template then return end

    local now = GW.Time.Now()
    local match
    for _, act in ipairs(A.InRange(now - RUN_WINDOW, now + 1)) do
        if act.kind == "runs" and act.template == template and A.CanComplete(act) then
            if match then return end
            match = act
        end
    end
    if not match or not withConfirmedGuildmate(match) then return end

    local last = recent[template]
    if last and last.id == match.id and last.rev == match.rev then return end
    recent[template] = { id = match.id, rev = match.rev, at = now, boss = boss }
    E.Dispatch("GW_COMPLETION_SUGGESTED")
end

-- Leave the hint inactive unless the client explicitly recognizes the
-- ordinary encounter event. Never subscribe to combat log events.
local ok, supported = C.PCallNS("C_EventUtils", "IsEventValid", "ENCOUNTER_END")
if ok and supported == true and E.On("ENCOUNTER_END", encounterEnded, Suggestions) then
    E.On("PLAYER_GUILD_UPDATE", currentGuild, Suggestions)
end
