-- Guild Gate — namespace, version and constants.
-- Copyright (c) 2026 Scott Hinojosa. All rights reserved. See LICENSE.txt.
local ADDON, GW = ...

-- One public global, named so it cannot collide with Questing Gate or
-- Blizzard UI. All modules share this private addon table via `...`.
_G.GuildWaystation = GW

GW.ADDON   = ADDON
GW.NAME    = "Guild Gate"
GW.VERSION = "0.1.18"
GW.SCHEMA  = 2

-- Draw-layer sublevels on this client must be between -8 and 7.
-- Questing Gate beta.19 (and our alpha.19 copy of its chrome) used
-- -9 on the interior fill; CreateTexture then errors and the window
-- never opens. Always clamp before CreateTexture / SetDrawLayer /
-- CreateFontString.
function GW.ClampSublevel(sub)
    if sub == nil then return nil end
    local n = tonumber(sub)
    if n == nil then return sub end
    if n < -8 then return -8 end
    if n > 7 then return 7 end
    return n
end

-- Shown in Options > Key Bindings under its own "Guild Gate" header.
-- The J-key override does not use SetBinding; this entry is so the
-- player can also assign a key of their own. The header name is
-- GUILDGATE, not QUESTINGGATE, and Bindings.xml is not listed in the
-- TOC, so it is only loaded once. Set on _G explicitly for the
-- modern client's bindings UI.
_G["BINDING_HEADER_GUILDGATE"] = "Guild Gate"
_G["BINDING_NAME_GUILDGATE_TOGGLE"] = "Toggle Guild Gate"
BINDING_HEADER_GUILDGATE = _G["BINDING_HEADER_GUILDGATE"]
BINDING_NAME_GUILDGATE_TOGGLE = _G["BINDING_NAME_GUILDGATE_TOGGLE"]
function GuildWaystation_ToggleBinding()
    _G.GuildWaystation_ToggleBinding = GuildWaystation_ToggleBinding
    local ns = _G.GuildWaystation or GW
    if ns and ns.Compat and ns.Compat.RecordToggle then
        pcall(ns.Compat.RecordToggle, "binding")
    end
    if ns and ns.Compat and ns.Compat.NoteGuildOpenPath then
        pcall(ns.Compat.NoteGuildOpenPath, "binding")
    end
    local ok, err = true, nil
    if ns and ns.Shell and ns.Shell.Toggle then
        ok, err = pcall(ns.Shell.Toggle, ns.Shell)
    elseif ns and ns.Toggle then
        ok, err = pcall(ns.Toggle)
    else
        ok, err = false, "window not ready"
    end
    if not ok then
        if ns and ns.Compat and ns.Compat.ReportShowError then
            pcall(ns.Compat.ReportShowError, "binding", err)
        elseif ns and ns.NoteError then
            pcall(ns.NoteError, "binding", err)
        end
    end
end
_G.GuildWaystation_ToggleBinding = GuildWaystation_ToggleBinding
-- 0.1.0-alpha.37: singular / plural counts ("Need 1 more tank",
-- "Need 2 more healers"). one / many are locale keys; fallbacks are
-- used when the locale has no entry. Extra arguments follow n.
function GW.Plural(n, oneKey, manyKey, oneFb, manyFb, ...)
    local L = GW.L or {}
    n = tonumber(n) or 0
    local fmt
    if n == 1 then fmt = L[oneKey] or oneFb else fmt = L[manyKey] or manyFb end
    return string.format(fmt or "%d", n, ...)
end

GW.MEDIA   = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
-- Addon-message prefix, at most 16 characters. Activities and
-- requests are shared on the GUILD channel under this prefix.
GW.PREFIX  = "GWYS"

GW.TABS = {
    { id = "home",       label = "Home",       icon = "nav_home",       comingSoon = false },
    { id = "members",    label = "Members",    icon = "nav_members",    comingSoon = false },
    { id = "calendar",   label = "Calendar",   icon = "act_calendar",   comingSoon = false },
    { id = "activities", label = "Activities", icon = "nav_activities", comingSoon = false },
    { id = "requests",   label = "Requests",   icon = "nav_requests",   comingSoon = false },
    { id = "crafts",     label = "Crafts & Loot", icon = "nav_crafts",  comingSoon = false },
    { id = "hall", label = "Guild Hall", icon = "nav_hall", comingSoon = false },
    { id = "chronicle",  label = "Chronicle",  icon = "nav_chronicle",  comingSoon = false },
    { id = "officer",    label = "Officer",    icon = "nav_officer",    comingSoon = false },
    { id = "settings",   label = "Settings",   icon = "nav_settings",   comingSoon = false },
}
