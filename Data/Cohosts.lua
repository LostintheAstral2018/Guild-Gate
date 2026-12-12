-- A co-host is a revocable roster/invite delegate. The act's organizer
-- remains its immutable protocol author and only they may grant access.
local _, GW = ...
local Cohosts = {}
GW.Data.Cohosts = Cohosts

local function actFor(id)
    if type(id) ~= "string" then return end
    local A = GW.Data.Activities
    local act = A._Raw(id)
    if act and not act._cacheRelay and not act.completedAt and act.state ~= "cancelled" then return act end
end

local function player()
    return GW.Compat.GetPlayerName()
end

local function same(a, b)
    return GW.Permissions.SameIdentity(a, b)
end

local function currentGuild()
    return GW.Identity and GW.Identity.GuildKey()
end

local function member(act, name)
    return GW.Permissions.IsGuildMemberName(name) and not same(name, act.author)
        and GW.Data.Activities.SeatOf(act, name) == "going"
end

local function version(v, minimum)
    v = tonumber(v)
    return v and v >= minimum and v <= 2147483647 and v == math.floor(v) and v or nil
end

local function changed()
    if GW.Data.Activities._Notify then GW.Data.Activities._Notify() end
end

function Cohosts.Get(id)
    local act = actFor(id)
    if not act then return nil end
    local c = act.cohost
    return c and { rev=c.rev, name=c.name, state=c.state,
        stale=c.state == "offered" and c.activityRev ~= (tonumber(act.rev) or 1),
        responding=act.cohostReply ~= nil } or { rev=0, state="none" }
end

function Cohosts.CanManage(id)
    local act = actFor(id)
    return act and same(act.author, player()) and true or false
end

function Cohosts.CanAssist(id, name)
    local act = actFor(id)
    local c = act and act.cohost
    return c and c.state == "active" and same(c.name, name or player())
        and c.activityRev <= (tonumber(act.rev) or 1) and member(act, c.name) and true or false
end

function Cohosts.Candidates(id)
    local act = actFor(id)
    local out = {}
    if act and same(act.author, player()) then
        for _, entry in ipairs(GW.Data.Activities.Seats(act).going) do
            if member(act, entry.name) then
                out[#out+1] = { id=entry.name, label=entry.name }
            end
        end
        table.sort(out, function(a,b) return a.label < b.label end)
    end
    return out
end

local function announcement(act)
    local c = act.cohost
    return {GW.Sync.PROTO, "b", act.id, c.rev, c.state, c.name or "", act.author, c.activityRev, currentGuild()}
end

local function cohostSet(act, state, name, rev)
    if rev >= 2147483647 then return false, "limit" end
    local nextState = {rev=rev+1,state=state,name=name,activityRev=tonumber(act.rev) or 1}
    local previous = act.cohost
    act.cohost = nextState
    if not GW.Sync or not GW.Sync.SendRaw or not GW.Sync.SendRaw(announcement(act)) then
        act.cohost = previous
        return false, "sharing"
    end
    changed()
    return true
end

function Cohosts.Offer(id, guild, rev, name)
    local act = actFor(id)
    if not act or not guild or currentGuild() ~= guild or not same(act.author, player())
        or not member(act, name) then return false, "denied" end
    if rev ~= (act.cohost and act.cohost.rev or 0) then return false, "changed" end
    return cohostSet(act, "offered", name, rev)
end

function Cohosts.Revoke(id, guild, rev)
    local act = actFor(id)
    local c = act and act.cohost
    if not c or not guild or currentGuild() ~= guild or not same(act.author, player()) then return false, "denied" end
    if c.rev ~= rev or c.state == "none" then return false, "changed" end
    return cohostSet(act, "none", nil, rev)
end

function Cohosts.Respond(id, guild, rev, accept)
    local act = actFor(id)
    local c = act and act.cohost
    if not c or not guild or currentGuild() ~= guild or c.rev ~= rev or c.state ~= "offered" or act.cohostReply
        or c.activityRev ~= (tonumber(act.rev) or 1) or not same(c.name, player()) or not member(act, c.name) then return false, "changed" end
    local fields = {GW.Sync.PROTO, "x", id, rev, accept and "yes" or "no", act.author, c.activityRev, currentGuild()}
    if not GW.Sync.SendRaw(fields) then return false, "sharing" end
    act.cohostReply = fields
    return true
end

function Cohosts.SnapshotFields(id)
    local act = actFor(id)
    local c = act and act.cohost
    if not c then return end
    if same(act.author, player()) then return announcement(act) end
    if c.state == "offered" and c.activityRev == (tonumber(act.rev) or 1) and same(c.name, player()) and member(act, c.name) then return act.cohostReply end
end

function Cohosts.ApplyAnnouncement(p, sender)
    if not currentGuild() or currentGuild() ~= p[9] then return false, "denied" end
    local act = actFor(p[3])
    if not act then return false, "missing" end
    local rev, state, name, actRev = version(p[4],1), p[5], p[6], version(p[8],1)
    if not rev or not actRev or not same(act.author, sender) or not same(act.author, p[7]) then return false, "denied" end
    if state ~= "none" and state ~= "offered" and state ~= "active" then return false, "bad" end
    if state ~= "none" and (not GW.Permissions.PlayerKey(name) or same(act.author,name)) then return false, "bad" end
    if act.cohost and rev <= act.cohost.rev then return true, "older" end
    act.cohost = {rev=rev,state=state,name=state ~= "none" and name or nil,activityRev=actRev}
    act.cohostReply = nil
    changed()
    return true
end

function Cohosts.ApplyReply(p, sender)
    if not currentGuild() or currentGuild() ~= p[8] then return false, "denied" end
    local act = actFor(p[3])
    local c = act and act.cohost
    if not c or not same(act.author, player()) or not same(act.author, p[6])
        or c.state ~= "offered" or version(p[4],1) ~= c.rev or not same(c.name,sender)
        or c.activityRev ~= (tonumber(act.rev) or 1) or version(p[7],1) ~= c.activityRev
        or not member(act, sender) or (p[5] ~= "yes" and p[5] ~= "no") then return false, "denied" end
    return cohostSet(act, p[5] == "yes" and "active" or "none", p[5] == "yes" and c.name or nil, c.rev)
end

function Cohosts.SendRosterCommand(act, action, name, slot)
    local c = act.cohost
    if not Cohosts.CanAssist(act.id) then return false, "denied" end
    local fields = {GW.Sync.PROTO, "l", act.id, c.rev, tonumber(act.rev) or 1,
        tonumber(act.roster and act.roster.rev) or 0, act.author, action, name or "", slot or "", currentGuild()}
    if not GW.Sync.SendRaw(fields) then return false, "sharing" end
    return true, "cohost-queued"
end

function Cohosts.ApplyRosterCommand(p, sender)
    if not currentGuild() or currentGuild() ~= p[11] then return false, "denied" end
    local act = actFor(p[3])
    local c = act and act.cohost
    if not c or not same(act.author, player()) or not same(act.author,p[7])
        or version(p[4],1) ~= c.rev or version(p[5],1) ~= (tonumber(act.rev) or 1)
        or version(p[6],0) ~= (tonumber(act.roster and act.roster.rev) or 0)
        or not Cohosts.CanAssist(act.id,sender) then return false, "denied" end
    local R = GW.Data.Roster
    if p[8] == "fill" then return R.AutoFill(act.id) end
    if p[8] == "clear" then return R.Clear(act.id) end
    if not GW.Permissions.PlayerKey(p[9]) or not GW.Data.Activities.IsSigned(act,p[9]) then return false, "not-signed" end
    if p[8] == "assign" then return R.Assign(act.id,p[9],version(p[10],1)) end
    if p[8] == "bench" then return R.ToBench(act.id,p[9]) end
    if p[8] == "unassign" then return R.Unassign(act.id,p[9]) end
    return false, "bad"
end
