-- Guild Gate — current player and guild identity.
-- Display names are never used alone as a universal key.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Identity = {}
GW.Identity = Identity

local lastGuildKey = nil

function Identity.PlayerKey()
    local guid = GW.Compat.GetPlayerGUID()
    if guid and guid ~= "" then return "guid:" .. guid end
    local name = GW.Compat.GetPlayerName() or "?"
    local realm = GW.Compat.GetRealmName() or ""
    return "name:" .. name .. "-" .. realm
end

function Identity.GuildKey()
    if not GW.Compat.IsInGuild() then return nil end
    local info = GW.Compat.GetPlayerGuildInfo()
    local name = info and info.name
    if type(name) ~= "string" or name == "" then return nil end
    local realm = (info and info.realm) or GW.Compat.GetRealmName() or ""
    -- A stable club/guild id is preferred when the client offers one.
    -- Forever's C_GuildInfo method list is probed at runtime; we look
    -- for a few common names and ignore them if they fail.
    local id
    if GW.Compat.HasNS("C_GuildInfo", "GetGuildGUID") then
        id = GW.Compat.CallNS("C_GuildInfo", "GetGuildGUID")
    end
    if type(id) ~= "string" or id == "" then
        if GW.Compat.HasNS("C_Club", "GetGuildClubId") then
            id = GW.Compat.CallNS("C_Club", "GetGuildClubId")
        end
    end
    if type(id) == "string" and id ~= "" then
        return "id:" .. id
    end
    return "name:" .. name .. ":" .. realm
end

function Identity.Context()
    local inGuild = GW.Compat.IsInGuild()
    local info = GW.Compat.GetPlayerGuildInfo()
    local key = Identity.GuildKey()
    local changed = (lastGuildKey ~= nil and key ~= lastGuildKey)
    -- If we moved to a different guild (or left one), Storage keeps
    -- previous notes under the old key and we simply stop showing them.
    lastGuildKey = key
    local total, online = GW.Compat.GetNumMembers()
    return {
        inGuild = inGuild,
        guildKey = key,
        guildName = info and info.name or nil,
        rankName = info and info.rankName or nil,
        rankIndex = info and info.rankIndex,
        realm = GW.Compat.GetRealmName(),
        playerName = GW.Compat.GetPlayerName(),
        playerGUID = GW.Compat.GetPlayerGUID(),
        playerKey = Identity.PlayerKey(),
        memberTotal = total,
        memberOnline = online,
        permissions = GW.Compat.PermissionSnapshot(),
        guildChanged = changed,
        motd = inGuild and GW.Compat.GetMOTD() or "",
    }
end
