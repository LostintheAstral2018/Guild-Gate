-- Guild Gate — "Invite all" for an activity's roster (0.1.0-alpha.36).
-- Only on a button press, only for the organizer or an officer. Invites
-- go out one at a time with a short gap. A party holds five; when more
-- are coming, Guild Gate waits for the first guildmate to join, turns
-- the party into a raid, then carries on. No timers once it's done.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Invite = {}
GW.Invite = Invite

Invite.STEP = 0.4       -- seconds between invites
Invite.WAIT_MAX = 60    -- seconds to wait for someone to join before a raid
Invite.MAX = 40

local run = nil
local token = 0

local function L_() return GW.L or {} end
local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end
local function call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    return plain(a), plain(b)
end
local function ns(nsName, fnName, ...)
    local t = rawget(_G, nsName)
    if type(t) ~= "table" or type(t[fnName]) ~= "function" then return nil, false end
    local ok, a = pcall(t[fnName], ...)
    if not ok then return nil, false end
    return plain(a), true
end
local function same(a, b)
    if GW.Compat and GW.Compat.NamesEqual then return GW.Compat.NamesEqual(a, b) end
    return a == b
end

function Invite.InRaid()
    local v = call("IsInRaid")
    if v ~= nil then return v and true or false end
    local n = call("GetNumRaidMembers")
    return (tonumber(n) or 0) > 0
end

function Invite.InGroup()
    local v = call("IsInGroup")
    if v ~= nil then return v and true or false end
    return Invite.InRaid() or (tonumber(call("GetNumPartyMembers")) or 0) > 0
end

-- Group size including me (1 when solo).
function Invite.GroupSize()
    local n = tonumber(call("GetNumGroupMembers"))
    if n then return (n < 1) and 1 or n end
    if Invite.InRaid() then return tonumber(call("GetNumRaidMembers")) or 1 end
    return (tonumber(call("GetNumPartyMembers")) or 0) + 1
end

function Invite.IsLeader()
    if not Invite.InGroup() then return true end
    local v = call("UnitIsGroupLeader", "player")
    if v ~= nil then
        if v then return true end
    else
        v = call("IsPartyLeader")
        if v then return true end
        v = call("IsRaidLeader")
        if v then return true end
    end
    -- Raid assistants may invite too.
    if Invite.InRaid() then
        local a = call("UnitIsGroupAssistant", "player")
        if a == nil then a = call("IsRaidOfficer") end
        if a then return true end
    end
    return false
end

local function inMyGroup(name)
    local v = call("UnitInRaid", name)
    if v then return true end
    v = call("UnitInParty", name)
    if v then return true end
    return false
end

function Invite.ConvertToRaid()
    local rv, okNs = ns("C_PartyInfo", "ConvertToRaid")
    if okNs then return rv ~= false end
    local fn = rawget(_G, "ConvertToRaid")
    if type(fn) == "function" then
        local ok, v = pcall(fn)
        return ok and plain(v) ~= false
    end
    return false
end

-- Who to invite: the roster's placed players if any, otherwise the
-- confirmed sign-ups. Never me, never someone already in my group.
function Invite.Targets(act)
    local out, skipped = {}, { offline = {}, here = {} }
    if type(act) ~= "table" then return out, skipped end
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    local names = {}
    local R = GW.Data and GW.Data.Roster
    local placed = false
    if R and type(act.roster) == "table" then
        local keys, k = {}, nil
        for k in pairs(act.roster.slots or {}) do keys[#keys + 1] = tonumber(k) end
        table.sort(keys)
        for _, k in ipairs(keys) do names[#names + 1] = act.roster.slots[k] end
        placed = #names > 0
    end
    if not placed then
        local seats = GW.Data.Activities.Seats(act)
        local i
        for i = 1, #seats.going do names[#names + 1] = seats.going[i].name end
    end
    local seen, i = {}, nil
    for i = 1, #names do
        local n = names[i]
        if type(n) == "string" and n ~= "" and not same(n, me) and not seen[string.lower(n)] then
            seen[string.lower(n)] = true
            local m = R and R.Member(n)
            if inMyGroup(n) then
                skipped.here[#skipped.here + 1] = n
            elseif m and m.online == false then
                skipped.offline[#skipped.offline + 1] = n
            else
                out[#out + 1] = n
            end
        end
    end
    return out, skipped
end

function Invite.Running() return run ~= nil end
function Invite.State()
    if not run then return nil end
    return { done = run.doneCount or 0, total = run.total, waiting = run.waiting, invited = #run.invited,
        failed = #run.failed, queue = #run.queue }
end

local function clock()
    local t = tonumber(call("GetTime"))
    return t or 0
end

-- One cancellable scheduler, created only by the explicit invite
-- action. Older clients use one reusable frame, with no OnUpdate
-- attached once the action ends.
local timerFrame
local function cancelTimers(r)
    for _, t in ipairs(r.timers or {}) do
        if not t.fired and t.handle then pcall(function() t.handle:Cancel() end) end
    end
    r.timers = {}
    if timerFrame then timerFrame:SetScript("OnUpdate", nil); timerFrame:Hide() end
end

local function schedule(sec, fn)
    if not run then return end
    local r, mine = run, token
    local t = { left = sec }
    r.timers = r.timers or {}
    r.timers[#r.timers + 1] = t
    local function fire()
        t.fired = true
        if run == r and mine == token then fn() end
    end
    t.fire = fire
    if Invite._after then Invite._after(sec, fire); return end
    local CT = rawget(_G, "C_Timer")
    if type(CT) == "table" and type(CT.NewTimer) == "function" then
        local ok, h = pcall(CT.NewTimer, sec, function() local okF, eF = pcall(fire); if not okF and GW.NoteError then GW.NoteError("invite", eF) end end)
        if ok and h then t.handle = h; return end
    end
    if not timerFrame then timerFrame = CreateFrame("Frame") end
    GW.Compat.GuardedOnUpdate(timerFrame, function(_, elapsed)
        if not run then timerFrame:SetScript("OnUpdate", nil); timerFrame:Hide(); return end
        local list = run.timers
        local ready = {}
        for _, item in ipairs(list) do
            if not item.fired and not item.handle then
                item.left = item.left - (GW.Compat.Num(elapsed) or 0)
                if item.left <= 0 then ready[#ready + 1] = item end
            end
        end
        for _, item in ipairs(ready) do if not item.fired then item.fire() end end
    end)
    timerFrame:Show()
end

local function finish(reason)
    if not run then return end
    local r = run
    cancelTimers(r)
    run = nil
    token = token + 1
    r.done = reason or "done"
    Invite._last = r
    local L = L_()
    if GW.Print then
        local msg = string.format(L.INVITE_DONE or "Invited %d of %d.", #r.invited, r.total)
        if #r.skipped.offline > 0 then msg = msg .. " " .. string.format(L.INVITE_OFFLINE or "%d offline.", #r.skipped.offline) end
        if #r.failed > 0 then msg = msg .. " " .. string.format(L.INVITE_FAILED or "%d the game refused.", #r.failed) end
        local extra = {
            timeout = L.INVITE_TIMEOUT or "Nobody joined in time to make a raid; the rest weren't invited.",
            stopped = L.INVITE_STOPPED or "Stopped.",
            full = L.INVITE_FULL or "The group is full.",
            convert = L.INVITE_CONVERT_FAIL or "The game didn't turn the party into a raid; the rest weren't invited.",
            cancelled = L.INVITE_CANCELLED or "The activity was cancelled.",
            ["guild-changed"] = L.INVITE_GUILD_CHANGED or "Your guild changed. Remaining invitations were stopped.",
            denied = L.INVITE_DENIED or "You can no longer arrange this activity.",
            leader = L.INVITE_LOST_LEAD or "You're no longer the group leader or an assistant.",
        }
        if extra[reason] then msg = msg .. " " .. extra[reason] end
        GW.Print(msg)
    end
    if Invite.OnChange then pcall(Invite.OnChange, r) end
end

local step

local function later(sec, fn) schedule(sec, fn) end

-- Invites sent in the last minute that haven't joined yet.
local function pending()
    local n, cutoff, i = 0, clock() - Invite.WAIT_MAX, nil
    for i = 1, #run.invited do
        local e = run.invited[i]
        if e.at >= cutoff and not inMyGroup(e.name) then n = n + 1 end
    end
    return n
end

-- Waiting for the game: someone to join (party full of invites) or
-- the raid conversion to land. One timeout per wait; group events
-- resume.
local function wait(kind, seconds, failReason)
    run.waiting = kind
    run.waitGeneration = (run.waitGeneration or 0) + 1
    local generation = run.waitGeneration
    schedule(seconds, function()
        if run and run.waiting == kind and run.waitGeneration == generation then
            finish(failReason)
        end
    end)
    if Invite.OnChange then pcall(Invite.OnChange, run) end
end

local function stillAllowed()
    local A = GW.Data and GW.Data.Activities
    local act = A and A.Get(run.act)
    if not act or act.state == "cancelled" then return "cancelled" end
    if not GW.Data.Roster.CanEdit(act) then return "denied" end
    if not Invite.IsLeader() then return "leader" end
    return nil
end

step = function()
    if not run then return end
    if run.guildKey ~= GW.Identity.GuildKey() then finish("guild-changed"); return end
    if run.waiting then return end
    -- The queue may outlive a player's own join (or somebody else's invite).
    -- Recheck immediately before sending, not only when the button was pressed.
    local roster = GW.Data.Roster
    while #run.queue > 0 do
        local name = run.queue[1]
        local member = roster.Member(name)
        local skipped
        if inMyGroup(name) then
            skipped = run.skipped.here
        elseif member and member.online == false then
            skipped = run.skipped.offline
        else
            break
        end
        skipped[#skipped + 1] = table.remove(run.queue, 1)
        run.total = math.max(0, run.total - 1)
    end
    if #run.queue == 0 then finish("done"); return end
    local stop = stillAllowed()
    if stop then finish(stop); return end
    local inRaid = Invite.InRaid()
    local size = Invite.GroupSize() + pending()
    if not inRaid and size >= 5 then
        -- A party is five. Only a raid-sized plan converts.
        if not run.needRaid then finish("full"); return end
        if Invite.GroupSize() >= 2 then
            if run.converted then finish("convert"); return end
            if not Invite.ConvertToRaid() then finish("convert"); return end
            run.converted = true
            if Invite.InRaid() then later(Invite.STEP, step); return end
            wait("raid", 10, "convert")
            return
        end
        wait("join", Invite.WAIT_MAX, "timeout")
        return
    end
    if size >= Invite.MAX then finish("full"); return end
    local name = table.remove(run.queue, 1)
    local ok = GW.Compat and GW.Compat.InviteToGroup and GW.Compat.InviteToGroup(name)
    if ok then
        run.invited[#run.invited + 1] = { name = name, at = clock() }
    else
        run.failed[#run.failed + 1] = name
    end
    run.doneCount = #run.invited + #run.failed
    if Invite.OnChange then pcall(Invite.OnChange, run) end
    later(Invite.STEP, step)
end

-- Someone joined (or the raid formed): carry on if we were waiting.
function Invite.OnGroupChanged()
    if not run or not run.waiting then return end
    if run.waiting == "join" and Invite.GroupSize() >= 2 then
        run.waiting = nil
        later(Invite.STEP, step)
    elseif run.waiting == "raid" and Invite.InRaid() then
        run.waiting = nil
        later(Invite.STEP, step)
    end
end

-- Button press. Returns true, or false and a reason word.
function Invite.Start(act)
    if run then return false, "running" end
    if type(act) ~= "table" then return false, "missing" end
    local guildKey = GW.Identity.GuildKey()
    if not guildKey then return false, "denied" end
    local R = GW.Data and GW.Data.Roster
    if act.state == "cancelled" then return false, "cancelled" end
    if not (R and R.CanEdit(act)) then return false, "denied" end
    if not (GW.Compat and GW.Compat.InviteToGroup) then return false, "unavailable" end
    if not Invite.IsLeader() then return false, "leader" end
    local list, skipped = Invite.Targets(act)
    if #list == 0 then return false, "empty" end
    token = token + 1
    run = { act = act.id, guildKey = guildKey, title = act.title, queue = list, total = #list, invited = {}, failed = {},
        skipped = skipped, doneCount = 0,
        needRaid = R.Groups(act) > 1 and (Invite.GroupSize() + #list) > 5 }
    step()
    return true
end

function Invite.Stop()
    if run then finish("stopped") end
end

local registered = false
function Invite.Init()
    if registered or not (GW.Events and GW.Events.On) then return end
    registered = true
    local function onGroup() if run then Invite.OnGroupChanged() end end
    GW.Events.On("PLAYER_GUILD_UPDATE", function()
        if run and run.guildKey ~= GW.Identity.GuildKey() then finish("guild-changed") end
    end, "invite")
    GW.Events.On("GROUP_ROSTER_UPDATE", onGroup, "invite")
    GW.Events.On("PARTY_MEMBERS_CHANGED", onGroup, "invite")
    GW.Events.On("RAID_ROSTER_UPDATE", onGroup, "invite")
end
