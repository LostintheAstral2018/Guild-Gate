-- Guild Gate — native guild snapshot for the Home screen.
-- Never fabricates a guild or a message of the day.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Guild = {}
GW.Data.Guild = Guild

function Guild.Snapshot()
    local ctx = GW.Identity.Context()
    if not ctx.inGuild then
        return {
            inGuild = false,
            guildName = nil,
            motd = "",
            canEditMOTD = false,
            memberTotal = 0,
            memberOnline = 0,
            realm = ctx.realm,
            playerName = ctx.playerName,
            emptyReason = "no-guild",
        }
    end
    return {
        inGuild = true,
        guildName = ctx.guildName,
        motd = ctx.motd or "",
        canEditMOTD = ctx.permissions and ctx.permissions.editMOTD or false,
        memberTotal = ctx.memberTotal or 0,
        memberOnline = ctx.memberOnline or 0,
        realm = ctx.realm,
        playerName = ctx.playerName,
        rankName = ctx.rankName,
        guildKey = ctx.guildKey,
        emptyReason = nil,
    }
end

function Guild.SetMOTD(text)
    return GW.Compat.SetMOTD(text)
end
