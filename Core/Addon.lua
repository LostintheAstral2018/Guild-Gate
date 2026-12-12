-- Guild Gate — lifecycle, slash commands, chat printing.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local L = GW.L

local GOLD = "|cffD4AF37"
local WHITE = "|cffFFFFFF"
local RESET = "|r"

function GW.Print(msg)
    msg = tostring(msg or "")
    local chat = _G.DEFAULT_CHAT_FRAME
    if chat and chat.AddMessage then
        chat:AddMessage(GOLD .. GW.NAME .. ": " .. RESET .. WHITE .. msg .. RESET)
    end
end

local function usage()
    GW.Print(L.SLASH_HELP)
    GW.Print(L.SLASH_OPEN)
    GW.Print(L.SLASH_RESETPOS)
    GW.Print(L.SLASH_RESET)
    GW.Print(L.SLASH_CAPS)
    GW.Print(L.SLASH_STATUS)
    GW.Print(L.SLASH_CHECK)
    GW.Print(L.SLASH_TOOLS)
    GW.Print(L.SLASH_NEW)
    GW.Print(L.SLASH_CAL)
    GW.Print(L.SLASH_ADDONS or "/gg addons — which of your other addons Guild Gate knows about, and how they get along.")
    GW.Print(L.SLASH_WELCOME or "/gg welcome — show the guild's welcome card")
end

-- Open the window (lazily built) and one view of the check panel.
local function openPanel(which, run)
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then
        GW.Print(L.CHECK_COMBAT)
        return
    end
    if GW.Shell and GW.Shell.Show then GW.Shell.Show() end
    if not (GW.CheckPanel and GW.CheckPanel.Show and GW.CheckPanel.Show(which, run)) then
        -- No window (very early load): still run in chat.
        if which == "tools" and GW.SelfCheck then
            GW.SelfCheck.PrintResult(GW.SelfCheck.Run())
        end
    end
end

local function status()
    GW.Print(GW.NAME .. " " .. GW.VERSION)
    local ctx = GW.Identity.Context()
    if not ctx.inGuild then
        GW.Print(L.STATUS_NO_GUILD)
    else
        GW.Print((ctx.guildName or L.GUILD_NAME_UNKNOWN) .. " — " ..
            string.format(L.ONLINE_COUNT, tonumber(ctx.memberOnline) or 0, tonumber(ctx.memberTotal) or 0))
    end
end

local function slash(msg)
    msg = string.lower(strtrim and strtrim(msg) or (msg and msg:match("^%s*(.-)%s*$")) or "")
    if msg == "" or msg == "toggle" or msg == "open" then
        if GW.Toggle then GW.Toggle() end
        return
    end
    if msg == "welcome" then
        if GW.Welcome and GW.Welcome.ShowCard then
            local ok, why = GW.Welcome.ShowCard()
            if not ok and why == "combat" then GW.Print(L.WEL_AFTER_COMBAT or "The welcome card will show after combat.") end
        end
        return
    end
    if msg == "help" or msg == "?" then
        usage()
        return
    end
    if msg == "orig" or msg == "original" or msg == "blizzard" then
        -- These used to open the native guild window. That window is
        -- no longer used; open Guild Gate instead.
        if GW.Show then
            GW.Show()
        elseif GW.Shell and GW.Shell.Show then
            GW.Shell.Show()
        elseif GW.Toggle then
            GW.Toggle()
        end
        return
    end
    if msg == "resetpos" then
        if GW.Shell and GW.Shell.ResetPosition then GW.Shell.ResetPosition() end
        GW.Print(L.SETTINGS_RESETPOS)
        return
    end
    if msg == "reset" then
        GW.Storage.ResetPersonalSettings()
        if GW.Reminders and GW.Reminders.Reschedule then pcall(GW.Reminders.Reschedule) end
        if GW.Shell and GW.Shell.ApplySettings then GW.Shell.ApplySettings() end
        GW.Compat.SetGuildKeyHookEnabled(true)
        GW.Print(L.SETTINGS_RESET_DONE)
        return
    end
    if msg == "caps" or msg == "diag" or msg == "diagnostics" then
        GW.Compat.Probe()
        GW.Diagnostics.PrintToChat()
        return
    end
    if msg == "status" then
        status()
        return
    end
    if msg == "check" or msg == "sharing" or msg == "synccheck" then
        openPanel("sharing", true)
        return
    end
    if msg == "tools" or msg == "selfcheck" then
        openPanel("tools", true)
        return
    end
    if msg == "new" or msg == "whatsnew" or msg == "news" then
        openPanel("whatsnew", false)
        return
    end
    if msg == "addons" or msg == "compat" then
        if GW.Integrations and GW.Integrations.PrintReport then GW.Integrations.PrintReport() end
        return
    end
    if msg == "cal" or msg == "calendar" then
        if GW.Shell and GW.Shell.Show then
            GW.Shell.Show()
            if GW.Shell.ShowTab then GW.Shell.ShowTab("calendar") end
        end
        return
    end
    GW.Print(L.SLASH_UNKNOWN)
end

-- /gg is the current command. /gw and /guildwaystation stay as aliases
-- so existing muscle memory still works. The SlashCmdList key and the
-- folder name are unchanged.
SLASH_GUILDWAYSTATION1 = "/gg"
SLASH_GUILDWAYSTATION2 = "/gw"
SLASH_GUILDWAYSTATION3 = "/guildgate"
SLASH_GUILDWAYSTATION4 = "/guildwaystation"
SlashCmdList = SlashCmdList or {}
SlashCmdList["GUILDWAYSTATION"] = slash

local function onReady()
    GW.Compat.Probe()
    GW.Storage.Init()
    -- Register the GWYS prefix and start activity/request sync.
    if GW.Sync and GW.Sync.Init then
        GW.Sync.Init()
        if GW.DiplomacySync and GW.DiplomacySync.Init then GW.DiplomacySync.Init() end
    else
        GW.Compat.RegisterPrefix(GW.PREFIX)
    end
    -- Hooks are always on. The native guild window cannot be opened.
    -- The flag is safe to set in combat (the override itself waits).
    GW.Compat.InstallGuildKeyHook()
    GW.Compat.SetGuildKeyHookEnabled(true)
    -- Do not build the 1100x640 shell (every tab page, hundreds of
    -- frames and textures) at login. Shell.Show / Toggle create it
    -- on first open. Roster is still requested so the first paint
    -- has data.
    -- Request a roster so Home and Members can show real data.
    if GW.Compat.IsInGuild() then
        GW.Compat.EnsureOfflineVisible()
        GW.Compat.RequestRoster()
        if GW.Compat.RequestGuildEventLog then
            GW.Compat.RequestGuildEventLog()
        end
    end
    GW.Print(string.format(L.LOADED, GW.NAME, GW.VERSION))
    if GW.Compat.IsInGuild() and GW.Reminders and GW.Reminders.Schedule then
        GW.Reminders.Schedule()
    end
    -- Timed nudges: one timer for the next one, none if nothing is
    -- scheduled. A few seconds in, so the guild bucket is known.
    if GW.Reminders and GW.Reminders.Start then
        GW.Compat.After(6, function()
            -- Weekly activities the player organizes: post next week's.
            if GW.Data and GW.Data.Activities and GW.Data.Activities.RollRecurring then
                pcall(GW.Data.Activities.RollRecurring)
            end
            pcall(GW.Reminders.Start)
            -- 0.1.0-alpha.37: read my professions (skill lines only;
            -- recipes when I open my own profession window).
            if GW.Data and GW.Data.Crafting and GW.Data.Crafting.Init then pcall(GW.Data.Crafting.Init) end
            -- 0.1.0-alpha.38: not in a guild yet? A guild later this
            -- session is a fresh join (welcome card).
            if GW.Welcome and GW.Welcome.AfterLogin then pcall(GW.Welcome.AfterLogin) end
            -- 0.1.0-alpha.40: tidy finished items when officers set a tidy-up rule.
            if GW.Data.GuildRules and GW.Data.GuildRules.Tidy then pcall(GW.Data.GuildRules.Tidy) end
        end)
    end
    if GW.Invite and GW.Invite.Init then GW.Invite.Init() end
    -- 0.1.0-alpha.42: a Broker launcher, only if another addon offers LibDataBroker.
    if GW.Integrations and GW.Integrations.Init then GW.Integrations.Init() end
end

local ready = false
local function readyOnce()
    if ready then return end
    ready = true
    local ok, err = pcall(onReady)
    if not ok then GW.NoteError("ready", err) end
end

GW.Events.On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    GW.Storage.Init()
end, "boot")

GW.Events.On("PLAYER_LOGIN", function()
    readyOnce()
    if GW.Compat.NoteBindEvent then
        GW.Compat.NoteBindEvent("PLAYER_LOGIN")
    end
    if GW.Compat.ScheduleGuildKeyRefresh then
        GW.Compat.ScheduleGuildKeyRefresh("PLAYER_LOGIN")
    elseif GW.Compat.RefreshGuildKeyOverride then
        GW.Compat.RefreshGuildKeyOverride()
    end
end, "boot")

GW.Events.On("PLAYER_ENTERING_WORLD", function()
    readyOnce()
    if GW.Compat.NoteBindEvent then
        GW.Compat.NoteBindEvent("PLAYER_ENTERING_WORLD")
    end
    if GW.Compat.ScheduleGuildKeyRefresh then
        GW.Compat.ScheduleGuildKeyRefresh("PLAYER_ENTERING_WORLD")
    elseif GW.Compat.RefreshGuildKeyOverride then
        GW.Compat.RefreshGuildKeyOverride()
    end
    if GW.Compat.IsInGuild() then
        GW.Compat.RequestRoster()
    end
    if GW.Shell and GW.Shell.IsShown and GW.Shell.IsShown() and GW.Shell.Refresh then
        GW.Shell.Refresh()
    end
end, "boot")

-- Shared UI refresh: at most once per REFRESH_MIN while the window
-- is open; zero timers and zero Shell.Refresh while it is closed.
-- Other addons can fire GUILD_ROSTER_UPDATE several times a second;
-- a 0.15s debounce still rebuilt the whole shell at that rate.
local REFRESH_MIN = 1.0
local lastRefreshAt = 0
local refreshQueued = false

local function nowTime()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and type(t) == "number" then return t end
    end
    return lastRefreshAt
end

local function windowOpen()
    return GW.Shell and GW.Shell.IsShown and GW.Shell.IsShown()
end

local function doRefresh()
    if windowOpen() and GW.Shell.Refresh then
        lastRefreshAt = nowTime()
        GW.Shell.Refresh()
    end
end

local function queueRefresh()
    -- Closed: do not schedule a timer. The cache is invalidated by
    -- the roster handler; the next Show paints from that.
    if not windowOpen() then
        return
    end
    local elapsed = nowTime() - lastRefreshAt
    if elapsed >= REFRESH_MIN then
        doRefresh()
        return
    end
    -- Too soon for another paint. Schedule a trailing pass, but only
    -- fire it if a real delay has passed — a synchronous After (the
    -- harness) or a zero-wait timer must not Refresh again on the
    -- same GetTime tick.
    if refreshQueued then return end
    refreshQueued = true
    local wait = REFRESH_MIN - elapsed
    if wait < 0 then wait = 0 end
    local function go()
        refreshQueued = false
        if (nowTime() - lastRefreshAt) >= REFRESH_MIN then
            doRefresh()
        end
    end
    if GW.Compat and GW.Compat.After then
        GW.Compat.After(wait, go)
    else
        go()
    end
end

GW.Events.On("PLAYER_GUILD_UPDATE", function()
    if GW.Compat.IsInGuild() then
        GW.Compat.RequestRoster()
    end
    queueRefresh()
end, "boot")

GW.Events.On("GUILD_ROSTER_UPDATE", function()
    -- Always drop the member cache so the next open is fresh.
    -- Do not rebuild, and do not start a timer, while hidden.
    if GW.Data and GW.Data.Members and GW.Data.Members.Invalidate then
        GW.Data.Members.Invalidate()
    end
    queueRefresh()
end, "boot")

GW.Events.On("GUILD_MOTD", function()
    queueRefresh()
end, "boot")

GW.Events.On("PLAYER_REGEN_DISABLED", function()
    if GW.Shell and GW.Shell.OnCombat then GW.Shell.OnCombat(true) end
end, "boot")

GW.Events.On("PLAYER_REGEN_ENABLED", function()
    if GW.Shell and GW.Shell.OnCombat then GW.Shell.OnCombat(false) end
end, "boot")

GW.Events.On("GW_ACTIVITIES", queueRefresh, "ui")
GW.Events.On("GW_REQUESTS", queueRefresh, "ui")
GW.Events.On("GW_CHRONICLE", queueRefresh, "ui")
GW.Events.On("GW_SYNC", queueRefresh, "ui")
GW.Events.On("GW_STORY", queueRefresh, "ui")
GW.Events.On("GW_CRAFTING", queueRefresh, "ui")
GW.Events.On("GW_WISHLIST", queueRefresh, "ui")
GW.Events.On("GW_WELCOME", queueRefresh, "ui")
GW.Events.On("GW_HALL", queueRefresh, "ui")
GW.Events.On("GW_OFFICER", queueRefresh, "ui")
GW.Events.On("GW_COMMUNITY", queueRefresh, "ui")
GW.Events.On("GW_DIPLOMACY", queueRefresh, "ui")

GW.Events.On("GUILD_EVENT_LOG_UPDATE", function()
    -- Ingest only while the window is open (and once on Show).
    -- The native log is re-read on the next open.
    if not windowOpen() then return end
    if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.IngestNative then
        local ok, err = pcall(GW.Data.Chronicle.IngestNative)
        if not ok and GW.NoteError then
            GW.NoteError("guild-news", err)
        end
    end
end, "boot")

function GW.Toggle()
    if GW.Compat and GW.Compat.RecordToggle then
        pcall(GW.Compat.RecordToggle, "slash")
    end
    local ok, err = true, nil
    if GW.Shell and GW.Shell.Toggle then
        ok, err = pcall(GW.Shell.Toggle, GW.Shell)
        if not ok then
            if GW.Compat and GW.Compat.ReportShowError then
                pcall(GW.Compat.ReportShowError, "GW.Toggle", err)
            end
        end
        return
    end
    GW.Print("The window is not ready yet.")
end

function GW.Show()
    if GW.Shell and GW.Shell.Show then GW.Shell.Show() end
end

function GW.Hide()
    if GW.Shell and GW.Shell.Hide then GW.Shell.Hide() end
end

-- If PLAYER_LOGIN already fired (late load), run ready on the next tick.
if type(IsLoggedIn) == "function" then
    local ok, logged = pcall(IsLoggedIn)
    if ok and logged then
        GW.Compat.After(0, readyOnce)
    end
end
