-- Guild Gate — permission helpers on top of Compatibility.
-- Native rank labels are not enough: each action uses the actual
-- Can* flag the client reports.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Permissions = {}
GW.Permissions = Permissions

function Permissions.Snapshot()
    return GW.Compat.PermissionSnapshot()
end

function Permissions.CanEditMOTD()
    return GW.Compat.Can("editMOTD")
end

function Permissions.CanViewOfficerNotes()
    return GW.Compat.Can("viewOfficerNote") or GW.Compat.Can("editOfficerNote")
end

function Permissions.CanEditPublicNote()
    return GW.Compat.Can("editPublicNote")
end

function Permissions.CanEditOfficerNote()
    return GW.Compat.Can("editOfficerNote")
end

-- A player may usually edit their own public note even without the
-- officer flag. The client decides; we try, and fail softly.
function Permissions.CanEditThisPublicNote(member, context)
    if Permissions.CanEditPublicNote() then return true end
    if not member or not context then return false end
    local a = member.name
    local b = context.playerName
    if GW.Compat and GW.Compat.NamesEqual and GW.Compat.NamesEqual(a, b) then
        return true
    elseif (not (GW.Compat and GW.Compat.NamesEqual)) and type(a) == "string" and type(b) == "string" then
        local _, short = GW.Compat.SplitQualifiedName(a)
        if short and (short == b or a == b) then return true end
    end
    return false
end

function Permissions.CanPromote()
    return GW.Compat.Can("promote")
end

function Permissions.CanDemote()
    return GW.Compat.Can("demote")
end

function Permissions.CanRemove()
    return GW.Compat.Can("remove")
end

function Permissions.CanGuildInvite()
    return GW.Compat.Can("guildInvite")
end

function Permissions.CanEditGuildInfo()
    return GW.Compat.Can("editGuildInfo")
end



-- An "officer" for addon-organized activities: any native officer
-- permission the game actually grants. Rank names alone are not enough.
function Permissions.CanOrganize()
    return Permissions.CanEditMOTD()
        or Permissions.CanGuildInvite()
        or Permissions.CanPromote()
        or Permissions.CanDemote()
        or Permissions.CanRemove()
        or Permissions.CanEditOfficerNote()
        or Permissions.CanEditGuildInfo()
end

-- True officer powers. CanEditMOTD and CanGuildInvite are NOT enough:
-- many guilds give every rank those two. Guild master is always an
-- officer. Viewing or editing officer notes, or officer-chat listen
-- or speak, also counts. Used to hide the Officer tab and page.
function Permissions.IsOfficer()
    if not GW.Compat or not GW.Compat.IsInGuild or not GW.Compat.IsInGuild() then
        return false
    end
    if GW.Compat.IsGuildLeader and GW.Compat.IsGuildLeader() then
        return true
    end
    if Permissions.CanViewOfficerNotes() or Permissions.CanEditOfficerNote() then
        return true
    end
    if GW.Compat.CanOfficerChat and GW.Compat.CanOfficerChat() then
        return true
    end
    return false
end

-- Wire authority must include realm. Unqualified names mean our realm;
-- never fall back to matching another realm's short name.
function Permissions.PlayerKey(name)
    if GW.Compat and GW.Compat.Plain then name = GW.Compat.Plain(name) end
    if type(name) ~= "string" or name == "" or #name > 40 or name:find("[%s,|~^:\n\r]") then return nil end
    local short, realm = name:match("^([^%-]+)%-(.+)$")
    short = short or name
    realm = realm or (GW.Compat and GW.Compat.GetRealmName and GW.Compat.GetRealmName())
    if type(realm) ~= "string" or realm == "" then
        -- Unknown realm can only match another identical unqualified name.
        return string.lower(name)
    end
    return string.lower(short .. "-" .. realm:gsub("[%s%-]", ""))
end
function Permissions.SameIdentity(a, b)
    local x, y = Permissions.PlayerKey(a), Permissions.PlayerKey(b)
    return x ~= nil and y ~= nil and x == y
end
local nameMatch = Permissions.SameIdentity
function Permissions.IsGuildMemberName(name)
    if not Permissions.PlayerKey(name) then return false end
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    if me and nameMatch(name, me) then return true end
    local list = GW.Data and GW.Data.Members and GW.Data.Members.All and GW.Data.Members.All() or {}
    for i = 1, #list do if nameMatch(name, list[i].name) then return true end end
    return false
end

-- Is this named guild member an officer? Used to trust a remote
-- cancel or close. Rank 0 (guild master) always counts. Other ranks
-- count when Compat.RankIsOfficer can read officer flags for that
-- rank (no GuildControlSetRank). An unknown name is not trusted.
function Permissions.IsOfficerName(name)
    if GW.Compat and GW.Compat.Plain then name = GW.Compat.Plain(name) end
    if type(name) ~= "string" or name == "" then return false end
    if not GW.Compat or not GW.Compat.IsInGuild or not GW.Compat.IsInGuild() then
        return false
    end
    local me = GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    if me and nameMatch(name, me) then
        return Permissions.IsOfficer()
    end
    if not (GW.Data and GW.Data.Members and GW.Data.Members.All) then
        return false
    end
    local list = GW.Data.Members.All() or {}
    local i
    for i = 1, #list do
        local m = list[i]
        if nameMatch(name, m.name) then
            if tonumber(m.rankIndex) == 0 then
                return true
            end
            if GW.Compat.RankIsOfficer and GW.Compat.RankIsOfficer(m.rankIndex) then
                return true
            end
            return false
        end
    end
    return false
end

-- Initial offline cache imports are allowed only for known guild members.
-- They never authorize later changes; actual organizer/officer takes precedence.
function Permissions.SnapshotAuthority(rec, sender, existing)
    if type(rec) ~= "table" or not Permissions.PlayerKey(rec.author) or not Permissions.PlayerKey(sender) then return nil end
    local rev = tonumber(rec.rev)
    if not rev or rev ~= rev or rev < 1 or rev > 2147483647 or rev ~= math.floor(rev) then return nil end
    for _, field in ipairs({ "signups", "offers" }) do
        local list = rec[field]
        if list ~= nil then
            if type(list) ~= "table" or #list > 200 then return nil end
            for i = 1, #list do
                local item = list[i]
                local name = type(item) == "table" and item.name or item
                if not Permissions.PlayerKey(name) then return nil end
            end
        end
    end
    if existing and not nameMatch(rec.author, existing.author) then return nil end
    if nameMatch(sender, rec.author) or Permissions.IsOfficerName(sender) then return "authoritative" end
    if not existing and Permissions.IsGuildMemberName(sender) and Permissions.IsGuildMemberName(rec.author) then return "cache" end
    return nil
end
