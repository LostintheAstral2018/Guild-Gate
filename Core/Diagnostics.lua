-- Guild Gate — concise diagnostics. Private notes and officer
-- notes are never included.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Diagnostics = {}
GW.Diagnostics = Diagnostics

GW._errors = GW._errors or {}

function GW.NoteError(where, err)
    local msg = tostring(where or "?") .. ": " .. tostring(err or "?")
    local i
    for i = 1, #GW._errors do
        if GW._errors[i].msg == msg then
            GW._errors[i].count = (GW._errors[i].count or 1) + 1
            return
        end
    end
    if #GW._errors > 40 then return end
    GW._errors[#GW._errors + 1] = { msg = msg, count = 1 }
    -- One short chat note, not a spam of traces.
    if GW._errorAnnounced then return end
    GW._errorAnnounced = true
    if GW.Print then
        GW.Print("Something went wrong. Type /gg diag for troubleshooting info.")
    end
end

local function line(out, s)
    out[#out + 1] = s
end

function Diagnostics.Build()
    local out = {}
    line(out, GW.NAME .. " " .. GW.VERSION)
    line(out, "Interface declared: 16001")
    -- Which frame template actually ran on this client (for Scott).
    if GW.Theme and GW.Theme.ChromeSummary then
        line(out, GW.Theme.ChromeSummary())
    elseif GW.ChromeInfo then
        line(out, "Chrome: template=" .. tostring(GW.ChromeInfo.template)
            .. " paint=" .. tostring(GW.ChromeInfo.chrome))
    else
        line(out, "Chrome: (window not created yet — open it, then /gw diag)")
    end
    local ctx = GW.Identity and GW.Identity.Context and GW.Identity.Context()
    if ctx then
        line(out, "In guild: " .. tostring(ctx.inGuild))
        line(out, "Guild name: " .. (ctx.guildName and "yes (hidden in this summary's raw form, shown as present)" or "none"))
        -- Actually showing the guild name is fine — it's not private. Show it.
        if ctx.guildName then line(out, "Guild: " .. ctx.guildName) end
        line(out, "Realm: " .. tostring(ctx.realm or "?"))
        line(out, "Members (total/online): " .. tostring(ctx.memberTotal) .. "/" .. tostring(ctx.memberOnline))
        local p = ctx.permissions or {}
        line(out, "Permissions: MOTD=" .. tostring(p.editMOTD)
            .. " invite=" .. tostring(p.guildInvite)
            .. " publicNote=" .. tostring(p.editPublicNote)
            .. " viewOfficer=" .. tostring(p.viewOfficerNote)
            .. " editOfficer=" .. tostring(p.editOfficerNote)
            .. " leader=" .. tostring(p.isGuildLeader))
        if GW.Permissions and GW.Permissions.IsOfficer then
            line(out, "IsOfficer: " .. tostring(GW.Permissions.IsOfficer()))
        end
    end
    if GW.Compat and GW.Compat.GuildKeyDiag then
        line(out, GW.Compat.GuildKeyDiag())
    end
    local caps = GW.Caps or (GW.Compat and GW.Compat.Probe and GW.Compat.Probe()) or {}
    local keys = {}
    local k
    for k in pairs(caps) do keys[#keys + 1] = k end
    table.sort(keys)
    line(out, "Capability probe:")
    local i
    for i = 1, #keys do
        k = keys[i]
        local v = caps[k]
        if type(v) == "table" then
            line(out, "  " .. k .. " = [" .. table.concat(v, ", ") .. "]")
        else
            line(out, "  " .. k .. " = " .. tostring(v))
        end
    end
    if GW._errors and #GW._errors > 0 then
        line(out, "Errors:")
        for i = 1, #GW._errors do
            local e = GW._errors[i]
            line(out, "  " .. e.msg .. " (x" .. tostring(e.count or 1) .. ")")
        end
    else
        line(out, "Errors: none recorded")
    end
    line(out, "Private notes: excluded")
    line(out, "Officer notes: excluded")
    return table.concat(out, "\n")
end

function Diagnostics.PrintToChat()
    local text = Diagnostics.Build()
    if GW.Print then
        local chunk
        for chunk in string.gmatch(text .. "\n", "([^\n]*)\n") do
            GW.Print(chunk)
        end
    end
    return text
end
