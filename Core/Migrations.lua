-- Guild Gate — non-destructive SavedVariables migrations.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Migrations = {}
GW.Migrations = Migrations

-- Each step receives (account, char) and returns the same tables,
-- mutated in place. Never delete unknown keys from an older or newer
-- future schema: unknown fields are left alone.
local steps = {}

-- Schema 0 -> 1: the initial shape. Fill happens in Storage.Init.
steps[1] = function(account, char)
    account.schema = 1
    char.schema = 1
    account.settings = account.settings or {}
    char.privateNotes = char.privateNotes or {}
    return account, char
end

-- Schema 1 -> 2: Scott's 12:35 PT decision, 12 Nov 2026. Guild Gate
-- replaces the native guild window by default. Alpha.1 wrote false as the
-- shipped default; there is no way to tell an explicit "off" from that
-- default, and alpha.1 was not installed on Scott's machine. Promote to on.
steps[2] = function(account, char)
    account.settings = account.settings or {}
    account.settings.replaceGuildKey = true
    account.schema = 2
    if char then char.schema = char.schema or 2 end
    return account, char
end

function Migrations.Run(account, char)
    if type(account) ~= "table" then account = {} end
    if type(char) ~= "table" then char = {} end
    local current = tonumber(account.schema) or 0
    local target = GW.SCHEMA or 1
    local n
    for n = current + 1, target do
        if steps[n] then
            account, char = steps[n](account, char)
        end
        account.schema = n
        char.schema = char.schema or n
    end
    return account, char
end

function Migrations.BackupAdvice()
    -- Plain-language reminder, also in the README.
    return "To back up your data, copy the WTF/Account/<your account>/SavedVariables/GuildWaystation.lua file (and the GuildWaystation.lua inside your character folder) while the game is closed."
end
