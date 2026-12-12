-- Guild Gate — works with your other addons (0.1.0-alpha.42, Week 22).
-- * A launcher for any LibDataBroker display (Titan Panel, ChocolateBar,
--   Bazooka, minimap-button collectors). Guild Gate bundles no library:
--   the launcher only appears when another addon already provides
--   LibDataBroker-1.1. It creates no frames and no timers.
-- * "Put in chat box" goes through the game's own chat-open call, which
--   chat addons such as Prat, Chatter and ElvUI already follow.
-- * /gg addons lists the addons Guild Gate knows about and how they get
--   along. Read-only: it never loads, turns off or changes another addon.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local I = {}
GW.Integrations = I

-- names: folder names to look for; text: one plain line for players.
I.KNOWN = {
    { id = "qg",   names = { "QuestingGate" }, label = "Questing Gate",
      text = "Runs side by side. Separate saved data and messages; nothing is shared or overwritten." },
    { id = "grm",  names = { "Guild_Roster_Manager", "GuildRosterManager" }, label = "Guild Roster Manager",
      text = "Also changes the guild window. If J opens the wrong window, turn one of them off." },
    { id = "chat", names = { "Prat-3.0", "Chatter", "ElvUI", "WIM" }, label = "Chat addons",
      text = "Put in chat box fills your chat addon's box. Guild Gate never sends chat for you." },
    { id = "ldb",  names = { "Titan", "TitanPanel", "ChocolateBar", "Bazooka", "MinimapButtonBag" }, label = "Broker displays",
      text = "Guild Gate shows a launcher there when the display offers LibDataBroker." },
    { id = "tomtom", names = { "TomTom" }, label = "TomTom",
      text = "Not needed by Guild Gate; no clash." },
}

local function state(name)
    if GW.Compat and GW.Compat.AddOnState then return GW.Compat.AddOnState(name) end
    return "missing"
end

-- { { id, label, text, found = "loaded"|"installed"|nil, which = name } }
function I.Report()
    local out, _, k = {}, nil, nil
    for _, k in ipairs(I.KNOWN) do
        local found, which, j = nil, nil, nil
        for j = 1, #k.names do
            local st = state(k.names[j])
            if st == "loaded" then found, which = "loaded", k.names[j]; break end
            if st == "installed" and not found then found, which = "installed", k.names[j] end
        end
        out[#out + 1] = { id = k.id, label = k.label, text = k.text, found = found, which = which }
    end
    return out
end

local function libDataBroker()
    local LS = rawget(_G, "LibStub")
    if type(LS) ~= "table" and type(LS) ~= "function" then return nil end
    local ok, ldb = pcall(LS, "LibDataBroker-1.1", true)
    if ok and type(ldb) == "table" and type(ldb.NewDataObject) == "function" then return ldb end
    return nil
end

I.launcher = nil
function I.InitBroker()
    if I.launcher then return true end
    local ldb = libDataBroker()
    if not ldb then return false end
    local ok, obj = pcall(ldb.NewDataObject, ldb, "Guild Gate", {
        type = "launcher",
        label = "Guild Gate",
        icon = "Interface\\AddOns\\GuildWaystation\\Media\\crest",
        OnClick = function(_, button)
            if button == "RightButton" and GW.Shell and GW.Shell.Show then
                GW.Shell.Show()
                if GW.Shell.ShowTab then GW.Shell.ShowTab("chronicle") end
                return
            end
            if GW.Toggle then GW.Toggle() end
        end,
        OnTooltipShow = function(tt)
            if not (tt and tt.AddLine) then return end
            tt:AddLine("Guild Gate")
            tt:AddLine("Click: open or close", 1, 1, 1)
            tt:AddLine("Right-click: Chronicle", 1, 1, 1)
        end,
    })
    if ok and obj then I.launcher = obj; return true end
    return false
end

function I.Init()
    pcall(I.InitBroker)
end

function I.PrintReport()
    GW.Print("Other addons Guild Gate knows about:")
    local _, r
    local any = false
    for _, r in ipairs(I.Report()) do
        if r.found then
            any = true
            GW.Print(string.format("%s (%s%s): %s", r.label, r.which or "",
                r.found == "installed" and ", turned off" or "", r.text))
        end
    end
    if not any then GW.Print("None of the addons Guild Gate checks for are installed. Nothing to do.") end
    GW.Print(I.launcher and "Broker launcher: on." or "Broker launcher: no LibDataBroker display found.")
end
