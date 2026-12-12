-- Guild Gate — personal settings only.
-- The page is a scroll frame so Print diagnostics, Leave guild and
-- their help text stay inside the window instead of overflowing
-- onto the tabs.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Settings = {}
GW.Settings = Settings

local function position(widget, x, y, width, height)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", x, -y)
    if width then widget:SetWidth(width) end
    if height then widget:SetHeight(height) end
end

local function makeSurface(parent, fill, alpha, edgeAlpha, ornate)
    local surface = CreateFrame("Frame", nil, parent)
    surface.bg = surface:CreateTexture(nil, "BACKGROUND")
    surface.bg:SetAllPoints()
    Theme.SetColorTexture(surface.bg, fill, alpha)
    if ornate and GW.Lita and GW.Lita.HomePanel then
        surface.bg:Hide()
        GW.Lita.HomePanel(surface, 14)
        return surface
    end
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local edge = surface:CreateTexture(nil, "BORDER")
        Theme.SetColorTexture(edge, {0.68, 0.48, 0.30}, edgeAlpha)
        if side == "TOP" or side == "BOTTOM" then
            edge:SetPoint(side .. "LEFT")
            edge:SetPoint(side .. "RIGHT")
            edge:SetHeight(1)
        else
            edge:SetPoint("TOP" .. side, 0, -1)
            edge:SetPoint("BOTTOM" .. side, 0, 1)
            edge:SetWidth(1)
        end
    end
    return surface
end

local function makeToggle(parent, title, onChange, native)
    if native then return C.Check(parent, title, onChange) end
    local button = CreateFrame("Button", nil, parent)
    local label = C.Label(button, title, "label", Theme.Color.white)
    label:SetPoint("LEFT", 0, 0)
    button.label = label

    local track = CreateFrame("Frame", nil, button)
    track:SetSize(62, 23)
    track:SetPoint("RIGHT", 0, 0)
    local face = track:CreateTexture(nil, "BACKGROUND")
    face:SetAllPoints()
    local thumb = track:CreateTexture(nil, "ARTWORK")
    thumb:SetTexture(Theme.Media("sanctum_switch_bead"))
    thumb:SetSize(16, 16)
    local caption = C.Label(track, "", "help", Theme.Color.white)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    Theme.SetColorTexture(hover, {0.66, 0.30, 1.00}, 0.11)

    function button:SetChecked(value)
        self._checked = not not value
        local on = self._checked
        face:SetTexture(Theme.Media(on and "sanctum_switch_on" or "sanctum_switch_off"))
        thumb:SetAlpha(on and 1 or 0.70)
        thumb:ClearAllPoints()
        thumb:SetPoint(on and "RIGHT" or "LEFT", on and -4 or 4, 0)
        caption:ClearAllPoints()
        caption:SetPoint(on and "LEFT" or "RIGHT", on and 7 or -7, 0)
        Theme.SetText(caption, on and (GW.L.UI_E0049A66519C or "On") or (GW.L.UI_E3DE5AB0CA4C or "Off"), "help")
    end

    function button:GetChecked() return self._checked end
    button:SetScript("OnClick", function(self)
        local on = not self:GetChecked()
        self:SetChecked(on)
        local ok, err = pcall(onChange, on)
        if not ok and GW.NoteError then GW.NoteError("settings", err) end
    end)
    button:SetChecked(false)
    return button
end

local function titleCard(parent, title, icon, ornate)
    local bg = makeSurface(parent, {0.075, 0.039, 0.132}, 0.88, 0.72, ornate)
    local line = Theme.GiltRule(bg, 4, "ARTWORK", 0)
    local mark = bg:CreateTexture(nil, "ARTWORK")
    mark:SetTexture(Theme.Icon(icon))
    local caption = C.Label(bg, title, "section", Theme.Color.gold)
    return { bg = bg, line = line, mark = mark, caption = caption }
end

local function placeCard(card, x, y, width, height)
    position(card.bg, x, y, width, height)
    position(card.line, 8, 35, width - 16, 4)
    position(card.mark, 12, 8, 23, 23)
    position(card.caption, 43, 11, width - 57)
end

local function placeCheck(ui, widget, x, y, width)
    position(widget, x, y, width, 30)
    if widget.label and widget.label.SetWidth then
        widget.label:SetWidth(math.max(22, width - (ui.native and 28 or 71)))
        if widget.label.SetWordWrap then widget.label:SetWordWrap(false) end
    end
end

local function layoutSettings(ui)
    local width = ui.scroll:GetWidth()
    if not width or width <= 150 then return end
    local pad, gap, top = 8, 12, 61
    local wide = width >= 710
    local cardWidth = wide and math.floor((width - pad * 2 - gap) / 2) or width - pad * 2
    local second = wide and pad + cardWidth + gap or pad
    local lookY, reminderY = top, top + 192
    local experienceY = wide and top or reminderY + 246
    local supportY = wide and reminderY + 252 or experienceY + 370
    local dataY = wide and supportY or supportY + 394
    local inner = cardWidth - 32

    position(ui.title, pad + 10, 10, width - 36, 25)
    position(ui.version, pad + 10, 37, width - 36, 16)

    local function row(key, x, y, height)
        position(ui.rowSurfaces[key], x + 8, y, cardWidth - 16, height)
    end

    placeCard(ui.lookCard, pad, lookY, cardWidth, 180)
    row("text", pad, lookY + 43, 48)
    position(ui.text, pad + 16, lookY + 49, inner, 38)
    row("sound", pad, lookY + 98, 70)
    placeCheck(ui, ui.sound, pad + 16, lookY + 100, inner)
    position(ui.soundHelp, pad + 16, lookY + 129, inner, 32)

    placeCard(ui.reminderCard, pad, reminderY, cardWidth, 237)
    row("reminders", pad, reminderY + 43, 67)
    placeCheck(ui, ui.reminders, pad + 16, reminderY + 44, inner)
    position(ui.remindersHelp, pad + 16, reminderY + 74, inner, 32)
    row("soon", pad, reminderY + 117, 37)
    local leadWidth = math.min(84, math.floor(inner / 3))
    placeCheck(ui, ui.remindSoon, pad + 16, reminderY + 120, inner - leadWidth - 8)
    position(ui.remindLead, pad + cardWidth - 16 - leadWidth, reminderY + 122, leadWidth, 25)
    row("start", pad, reminderY + 160, 37)
    placeCheck(ui, ui.remindStart, pad + 16, reminderY + 163, inner)
    position(ui.nudgeHelp, pad + 16, reminderY + 204, inner, 28)

    placeCard(ui.experienceCard, second, experienceY, cardWidth, 358)
    row("alert", second, experienceY + 43, 37)
    placeCheck(ui, ui.remindAlert, second + 16, experienceY + 46, inner)
    row("alertSound", second, experienceY + 87, 37)
    placeCheck(ui, ui.remindSound, second + 16, experienceY + 90, inner)
    row("story", second, experienceY + 131, 112)
    placeCheck(ui, ui.story, second + 16, experienceY + 134, inner)
    position(ui.storyHelp, second + 16, experienceY + 165, inner, 72)
    row("greeter", second, experienceY + 250, 96)
    placeCheck(ui, ui.greeter, second + 16, experienceY + 253, inner)
    position(ui.greeterHelp, second + 16, experienceY + 284, inner, 58)

    placeCard(ui.supportCard, pad, supportY, cardWidth, 382)
    local buttons = {ui.tour, ui.welcomeCard, ui.resetpos, ui.guildInvite,
        ui.checkSharing, ui.checkTools, ui.whatsNew, ui.diag}
    for i, button in ipairs(buttons) do
        position(button, pad + 16, supportY + 47 + (i - 1) * 35, inner, 30)
    end
    position(ui.checkHelp, pad + 16, supportY + 330, inner, 44)

    placeCard(ui.accountCard, second, dataY, cardWidth, 424)
    position(ui.reset, second + 16, dataY + 47, inner)
    position(ui.resetHelp, second + 16, dataY + 81, inner, 62)
    position(ui.clearChr, second + 16, dataY + 151, inner)
    position(ui.clearHelp, second + 16, dataY + 185, inner, 60)
    position(ui.leave, second + 16, dataY + 253, inner)
    position(ui.leaveHelp, second + 16, dataY + 287, inner, 65)

    position(ui.transfer, second + 16, dataY + 370, inner, 30)
    ui.content:SetSize(width, dataY + 433)
    if ui._syncScroll then ui._syncScroll() end
end

local function resetPersonalSettings(ui)
    GW.Storage.ResetPersonalSettings()
    if GW.Reminders and GW.Reminders.Reschedule then pcall(GW.Reminders.Reschedule) end
    if GW.Compat and GW.Compat.SetGuildKeyHookEnabled then
        GW.Compat.SetGuildKeyHookEnabled(true)
    end
    if GW.Shell and GW.Shell.ApplySettings then GW.Shell.ApplySettings() end
    if Theme.SetTextScale then
        Theme.SetTextScale(tonumber(GW.Storage.Get("textScale", 1)) or 1)
    elseif GW.Shell and GW.Shell.ApplyTextScale then
        GW.Shell.ApplyTextScale()
    end
    if ui.native and Theme.RestyleFrame then Theme.RestyleFrame(ui.root) end
    Settings.Refresh(ui)
    GW.Print(L.SETTINGS_RESET_DONE)
end

local transferWindow
local function openTransfer(ui)
    local Transfer = GW.PreferencesTransfer
    if not Transfer then return end
    if not transferWindow then
        local f = CreateFrame("Frame", "GuildWaystationPreferencesTransfer", UIParent)
        f:SetSize(600, 420)
        f:SetPoint("CENTER")
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(160)
        f:SetToplevel(true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        GW.Lita.SanctumDialog(f, 18, 70)
        local function line(text, y, h, style)
            local fs = C.Label(f, text, style or "help", Theme.Color.white)
            position(fs, 22, y, 556, h)
            fs:SetJustifyH("LEFT")
            fs:SetJustifyV("TOP")
            fs:SetWordWrap(true)
            return fs
        end
        line("Transfer preferences", 16, 26, "title")
        line("The code includes text, sound, reminders, spoilers and welcome settings. Copy it to keep a backup, or paste a code to preview changes.", 50, 44)
        f.code = C.EditBox(f, 556, 49, Transfer.MAX_BYTES + 1)
        f.code:SetPoint("TOPLEFT", 22, -98)
        f.code:SetMultiLine(true)
        f.status = line("", 189, 23)
        f.rows = {}
        for i = 1, 10 do f.rows[i] = line("", 214 + (i - 1) * 15, 17) end
        local function showResult(preview, message)
            f.preview = preview
            Theme.SetText(f.status, message, "help")
            for i, row in ipairs(f.rows) do
                Theme.SetText(row, preview and preview.rows[i] or "", "help")
            end
            f.apply:SetEnabledLook(preview ~= nil and #preview.rows > 0)
        end
        f.resetPreview = showResult
        local export = C.Button(f, (GW.L.UI_5EDCFCB771A8 or "Select export code"), 162, 27, function()
            f.code:SetText(Transfer.Export())
            f.code:SetFocus()
            local edit = f.code:GetEditBox()
            if edit.HighlightText then edit:HighlightText() end
            showResult(nil, "Press Ctrl+C to copy the selected code.")
        end)
        export:SetPoint("TOPLEFT", 22, -154)
        local previewButton = C.Button(f, (GW.L.UI_D3F3EF51E589 or "Preview import"), 144, 27, function()
            f.code:ClearFocus()
            local report, why = Transfer.Preview(f.code:GetText())
            local status = report and (#report.rows > 0 and "Review the changes below." or "These preferences already match.")
                or why == "version" and "This is not a supported Guild Gate preferences code."
                or "The code is incomplete or contains an invalid preference."
            showResult(report, status)
        end, "blue")
        previewButton:SetPoint("LEFT", export, "RIGHT", 8, 0)
        local close = C.Button(f, (GW.L.UI_BBFA773E5A63 or "Close"), 104, 26, function() f:Hide() end)
        close:SetPoint("BOTTOMRIGHT", -22, 17)
        f.apply = C.Button(f, (GW.L.UI_80F845406453 or "Apply preferences"), 156, 26, function()
            if not f.preview or #f.preview.rows == 0 then return end
            local ok, changed = Transfer.Apply(f.code:GetText(), f.preview)
            if not ok then
                showResult(nil, "The code or your preferences changed. Preview again.")
                return
            end
            if changed.textScale and Theme.SetTextScale then Theme.SetTextScale(GW.Storage.Get("textScale", 1)) end
            if (changed.reminders or changed.remindSoon or changed.remindLead or changed.remindAtStart)
                and GW.Reminders and GW.Reminders.Reschedule then GW.Reminders.Reschedule() end
            if changed.storyMode and GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_STORY") end
            if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
            if f.owner then
                if f.owner.native and Theme.RestyleFrame then Theme.RestyleFrame(f.owner.root) end
                Settings.Refresh(f.owner)
            end
            showResult(nil, "Preferences applied.")
        end, "purple")
        f.apply:SetPoint("RIGHT", close, "LEFT", -8, 0)
        f.code:GetEditBox():HookScript("OnTextChanged", function()
            if f.preview then showResult(nil, "Preview the current code before applying.") end
        end)
        f:SetScript("OnHide", function()
            f.code:ClearFocus()
            f.code:SetText("")
            showResult(nil, "")
            f.owner = nil
        end)
        if UISpecialFrames then
            -- The dialog is created once, so registering this is idempotent.
            UISpecialFrames[#UISpecialFrames + 1] = "GuildWaystationPreferencesTransfer"
        end
        transferWindow = f
    end
    local f = transferWindow
    f.owner = ui
    f:SetScale(math.max(0.1, math.min(1, (UIParent:GetWidth() - 16) / 600, (UIParent:GetHeight() - 16) / 420)))
    f.code:SetText("")
    f.resetPreview(nil, "Select an export code or paste one to preview.")
    f:Show()
    f:Raise()
end

function Settings.Create(parent, native)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, native = native }

    local function openTool(action, needsShell, ...)
        if not action then return end
        if native then
            if GW.Compat.InCombat and GW.Compat.InCombat() then
                GW.Print("Open this Guild Gate tool after combat.")
                return
            end
            local panel = _G.SettingsPanel
            if not (panel and panel:IsShown()) then panel = _G.InterfaceOptionsFrame end
            if panel and panel:IsShown() and type(HideUIPanel) == "function" then
                pcall(HideUIPanel, panel)
            end
            if needsShell and GW.Shell and GW.Shell.Show then GW.Shell.Show() end
        end
        action(...)
    end
    if Theme.ApplyInset then Theme.ApplyInset(f) end
    if not native and GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(f, 18) end

    -- Viewport sits inside the 12px gold trim. Content is taller and scrolls.
    local scroll = Theme.CreateTemplate("ScrollFrame", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -16)
    scroll:SetPoint("BOTTOMRIGHT", -28, 16)
    if scroll.SetClipsChildren then pcall(scroll.SetClipsChildren, scroll, true) end
    ui.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    local innerW = 800
    content:SetWidth(innerW)
    content:SetHeight(640)
    if scroll.SetScrollChild then pcall(scroll.SetScrollChild, scroll, content) end
    ui.content = content

    -- The game owns its template scrollbar. If that template is absent,
    -- use the one Guild Gate scrollbar and keep it in sync with the viewport.
    local bar, isFallback = GW.Lita.ScrollBar(scroll, f)
    if isFallback then
        ui.slider = bar
        ui._syncScroll = function()
            local range = math.max(0, content:GetHeight() - scroll:GetHeight())
            local offset = math.max(0, math.min(range, scroll:GetVerticalScroll() or 0))
            bar:SetMinMaxValues(0, range)
            bar:SetValue(offset)
            if scroll:GetVerticalScroll() ~= offset then scroll:SetVerticalScroll(offset) end
        end
        if f.HookScript then f:HookScript("OnShow", ui._syncScroll) end
    end

    if f.EnableMouseWheel then f:EnableMouseWheel(true) end
    f:SetScript("OnMouseWheel", function(_, delta)
        local cur = (scroll.GetVerticalScroll and scroll:GetVerticalScroll()) or (ui.slider and ui.slider:GetValue()) or 0
        local ch = (content.GetHeight and content:GetHeight()) or 640
        local vh = (scroll.GetHeight and scroll:GetHeight()) or 424
        local maxOff = math.max(0, ch - vh)
        local v = cur - (delta * 32)
        if v < 0 then v = 0 end
        if v > maxOff then v = maxOff end
        if ui.slider then ui.slider:SetValue(v)
        elseif scroll.SetVerticalScroll then pcall(scroll.SetVerticalScroll, scroll, v) end
    end)

    local backing = CreateFrame("Frame", nil, content)
    backing:SetAllPoints()
    local p = CreateFrame("Frame", nil, content)
    p:SetAllPoints()
    local level = content:GetFrameLevel()
    p:SetFrameLevel(level + 5)
    ui.rowSurfaces = {}
    for _, key in ipairs({"text", "sound", "reminders", "soon", "start", "alert", "alertSound", "story", "greeter"}) do
        ui.rowSurfaces[key] = makeSurface(backing, {0.12, 0.064, 0.20}, 0.95, 0.53, not native)
    end
    -- Cards sit below the individual setting rows.
    local function card(title, icon)
        local surface = titleCard(backing, title, icon, not native)
        surface.bg:SetFrameLevel(level + 2)
        return surface
    end
    for _, surface in pairs(ui.rowSurfaces) do surface:SetFrameLevel(level + 3) end
    ui.lookCard = card("Reading and sound", "nav_settings")
    ui.reminderCard = card("Activity reminders", "act_calendar")
    ui.experienceCard = card("Alerts and welcome", "act_chat")
    ui.supportCard = card("Tools & support", "nav_officer")
    ui.accountCard = card("Account actions", "tip_gem")

    ui.title = C.Label(p, native and L.SETTINGS_PERSONAL or (L.NAV_SETTINGS or "Settings"), "title", Theme.Color.gold)
    if ui.title.SetWidth then ui.title:SetWidth(innerW - 32) end
    if ui.title.SetHeight then ui.title:SetHeight(20) end
    if ui.title.SetWordWrap then ui.title:SetWordWrap(false) end

    ui.version = C.Label(p, string.format(L.SETTINGS_VERSION, GW.VERSION), "help", Theme.Color.white)
    if ui.version.SetWidth then ui.version:SetWidth(innerW - 32) end
    if ui.version.SetHeight then ui.version:SetHeight(16) end
    if ui.version.SetWordWrap then ui.version:SetWordWrap(false) end

    -- Window scale was removed: the frame is one fixed size.
    -- A leftover ui.scale handle is a no-op stub so older Refresh
    -- lines cannot error.
    ui.scale = { SetValue = function() end, GetValue = function() return 1 end }
    local tmin = (Theme.TEXT_SCALE_MIN or 0.80)
    local tmax = (Theme.TEXT_SCALE_MAX or 1.30)
    local tstep = (Theme.TEXT_SCALE_STEP or 0.05)
    ui.text = C.Slider(p, L.SETTINGS_TEXT, tmin, tmax, tstep, function(v)
        if Theme.SetTextScale then
            Theme.SetTextScale(v)
        else
            GW.Storage.Set("textScale", v)
            if GW.Shell and GW.Shell.ApplyTextScale then
                GW.Shell.ApplyTextScale()
            elseif GW.Shell and GW.Shell.ApplySettings then
                GW.Shell.ApplySettings()
                if GW.Shell.Refresh then GW.Shell.Refresh() end
            end
        end
        if native and Theme.RestyleFrame then Theme.RestyleFrame(f) end
    end)


    local function check(title, onChange) return makeToggle(p, title, onChange, native) end
    ui.sound = check(L.SETTINGS_SOUND, function(on)
        GW.Storage.Set("sound", on)
        if on and GW.Compat and GW.Compat.PlayUISound then
            GW.Compat.PlayUISound()
        end
    end)
    ui.soundHelp = C.Label(p, L.SETTINGS_SOUND_HELP or "A short confirmation when you sign up, offer help, or a reminder is shown.", "help", Theme.Color.white)
    if ui.soundHelp.SetWordWrap then ui.soundHelp:SetWordWrap(true) end

    ui.reminders = check("Signed-up activity reminders", function(on)
        GW.Storage.Set("reminders", on)
        if GW.Reminders and GW.Reminders.Reschedule then pcall(GW.Reminders.Reschedule) end
    end)
    ui.remindersHelp = C.Label(p, (GW.L.UI_73733F420A51 or "At sign-in, see upcoming or undated activities you joined."), "help", Theme.Color.white)
    if ui.remindersHelp.SetWordWrap then ui.remindersHelp:SetWordWrap(true) end
    if ui.remindersHelp.SetWidth then ui.remindersHelp:SetWidth(innerW - 56) end
    if ui.remindersHelp.SetHeight then ui.remindersHelp:SetHeight(32) end

    -- 0.1.0-alpha.35: nudges at the real time.
    local function changed()
        if GW.Reminders and GW.Reminders.Reschedule then pcall(GW.Reminders.Reschedule) end
    end
    ui.remindSoon = check("Advance reminder", function(on)
        GW.Storage.Set("remindSoon", on); changed()
    end)
    ui.remindSoon:SetWidth(540)
    ui.remindSoon.label:SetWidth(510)
    ui.remindLead = C.Button(p, (GW.L.UI_1028D69A2FEE or "15 min"), 96, 22, function()
        local nextLead = GW.Reminders.NextLead(GW.Storage.Get("remindLead", 15))
        GW.Storage.Set("remindLead", nextLead)
        if ui.remindLead.SetLabel then ui.remindLead:SetLabel(string.format(L.SETTINGS_NUDGE_LEAD or "%d min", nextLead)) end
        changed()
    end, "purple")
    C.SetTooltip(ui.remindLead, L.TIP_NUDGE_LEAD or "How long before the start. Click to change: 5, 10, 15, 30 or 60 minutes.")
    ui.remindStart = check("Start reminder", function(on)
        GW.Storage.Set("remindAtStart", on); changed()
    end)
    ui.remindAlert = check(L.SETTINGS_NUDGE_ALERT or "Show an on-screen alert", function(on)
        GW.Storage.Set("remindAlert", on)
    end)
    ui.remindSound = check(L.SETTINGS_NUDGE_SOUND or "Play the alert sound", function(on)
        GW.Storage.Set("remindSound", on)
    end)
    for _, check in ipairs({ui.remindStart, ui.remindAlert, ui.remindSound}) do
        check:SetWidth(700)
        check.label:SetWidth(670)
    end
    ui.nudgeHelp = C.Label(p, (GW.L.UI_ADA9A2621CFD or "Advance and start alerts use the activity’s scheduled time."), "help", Theme.Color.white)
    if ui.nudgeHelp.SetWordWrap then ui.nudgeHelp:SetWordWrap(true) end
    if ui.nudgeHelp.SetWidth then ui.nudgeHelp:SetWidth(innerW - 56) end
    if ui.nudgeHelp.SetHeight then ui.nudgeHelp:SetHeight(32) end

    ui.story = check(L.SETTINGS_STORY or "Spoiler-free story mode", function(on)
        if GW.Story and GW.Story.SetOn then GW.Story.SetOn(on) end
    end)
    ui.storyHelp = C.Label(p, L.SETTINGS_STORY_HELP or "", "help", Theme.Color.white)
    if ui.storyHelp.SetWordWrap then ui.storyHelp:SetWordWrap(true) end
    if ui.storyHelp.SetWidth then ui.storyHelp:SetWidth(innerW - 56) end
    if ui.storyHelp.SetHeight then ui.storyHelp:SetHeight(32) end

    ui.tour = C.Button(p, L.SETTINGS_TOUR or "Show the welcome tour", 220, 26, function()
        openTool(GW.Walkthrough and GW.Walkthrough.Show, true, 1)
    end, "blue")
    -- 0.1.0-alpha.38
    ui.welcomeCard = C.Button(p, L.WEL_SHOW_BTN or "Show the welcome card", 220, 26, function()
        openTool(GW.Welcome and GW.Welcome.ShowCard, false)
    end)

    ui.greeter = check("Welcome greeter", function(on)
        GW.Storage.Set("greeter", on)
    end)
    ui.greeterHelp = C.Label(p, L.SETTINGS_GREETER_HELP or "A small prompt with a Say welcome button. Nothing is said in guild chat unless you press it.", "help", Theme.Color.white)
    if ui.greeterHelp.SetWordWrap then ui.greeterHelp:SetWordWrap(true) end

    ui.resetpos = C.Button(p, L.SETTINGS_RESETPOS, 200, 26, function()
        if GW.Shell and GW.Shell.ResetPosition then GW.Shell.ResetPosition() end
    end)

    ui.guildInvite = C.Button(p, L.OFFICER_INVITE or "Invite to Guild", 200, 26, function()
        openTool(GW.Shell and GW.Shell.OpenInvite, true)
    end)
    C.SetTooltip(ui.guildInvite, L.TIP_GUILD_INVITE or "Invite a player to the guild, if the game grants you that permission.")

    ui.reset = C.Button(p, L.SETTINGS_RESET, 220, 26, function()
        resetPersonalSettings(ui)
    end, "crimson")
    ui.resetHelp = C.Label(p, L.SETTINGS_RESET_HELP, "help", Theme.Color.white)
    if ui.resetHelp.SetWordWrap then ui.resetHelp:SetWordWrap(true) end
    if ui.resetHelp.SetWidth then ui.resetHelp:SetWidth(innerW - 32) end
    if ui.resetHelp.SetHeight then ui.resetHelp:SetHeight(36) end
    if ui.resetHelp.SetMaxLines then pcall(ui.resetHelp.SetMaxLines, ui.resetHelp, 3) end

    ui.clearChr = C.Button(p, L.SETTINGS_CLEAR_CHRONICLE or "Clear local Chronicle", 260, 26, function()
        C.Confirm(
            L.SETTINGS_CLEAR_CHRONICLE_TITLE or "Clear Chronicle?",
            L.SETTINGS_CLEAR_CHRONICLE_BODY or "Clear the local Chronicle log for this guild? This cannot be undone, except that guild news from the game can be read again.",
            L.CONFIRM_YES, L.CONFIRM_NO,
            function()
                if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.ClearLocal then
                    GW.Data.Chronicle.ClearLocal()
                end
                if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.IngestNative then
                    pcall(GW.Data.Chronicle.IngestNative)
                end
                if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
                GW.Print(L.SETTINGS_CLEAR_CHRONICLE_DONE or "Local Chronicle cleared.")
            end
        )
    end, "crimson")
    ui.clearHelp = C.Label(p, L.SETTINGS_CLEAR_CHRONICLE_HELP or "Removes this character's Chronicle for the current guild. Game news can be read again. Activities, requests and private notes are left alone.", "help", Theme.Color.white)
    if ui.clearHelp.SetWordWrap then ui.clearHelp:SetWordWrap(true) end
    if ui.clearHelp.SetWidth then ui.clearHelp:SetWidth(innerW - 32) end
    if ui.clearHelp.SetHeight then ui.clearHelp:SetHeight(32) end

    -- 0.1.0-alpha.34: built-in checks and this week's notes.
    ui.checkSharing = C.Button(p, L.SETTINGS_CHECK_SHARING or "Check sharing", 200, 26, function()
        openTool(GW.CheckPanel and GW.CheckPanel.Show, true, "sharing", true)
    end, "blue")
    ui.checkTools = C.Button(p, L.SETTINGS_CHECK_TOOLS or "Check guild tools", 200, 26, function()
        openTool(GW.CheckPanel and GW.CheckPanel.Show, true, "tools", true)
    end, "blue")
    ui.whatsNew = C.Button(p, L.SETTINGS_WHATS_NEW or "What's new", 160, 26, function()
        openTool(GW.CheckPanel and GW.CheckPanel.Show, true, "whatsnew")
    end)
    ui.checkHelp = C.Label(p, L.SETTINGS_CHECK_HELP or "", "help", Theme.Color.white)
    if ui.checkHelp.SetWordWrap then ui.checkHelp:SetWordWrap(true) end
    if ui.checkHelp.SetWidth then ui.checkHelp:SetWidth(innerW - 32) end
    if ui.checkHelp.SetHeight then ui.checkHelp:SetHeight(32) end
    if ui.checkHelp.SetMaxLines then pcall(ui.checkHelp.SetMaxLines, ui.checkHelp, 2) end

    ui.diag = C.Button(p, L.SETTINGS_DIAG, 220, 26, function()
        GW.Compat.Probe()
        GW.Diagnostics.PrintToChat()
    end)

    ui.leave = C.Button(p, L.LEAVE_GUILD, 220, 26, function()
        if not GW.Compat.IsInGuild() then
            GW.Print(L.STATUS_NO_GUILD)
            return
        end
        local name = GW.Compat.GetGuildName() or L.GUILD_NAME_UNKNOWN
        C.Confirm(
            L.LEAVE_CONFIRM_TITLE,
            string.format(L.LEAVE_CONFIRM, name),
            L.CONFIRM_YES, L.CONFIRM_NO,
            function()
                local ok = GW.Compat.LeaveGuild()
                if ok then
                    GW.Print(L.LEAVE_OK)
                    if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
                else
                    GW.Print(L.LEAVE_FAIL)
                end
            end
        )
    end, "crimson")
    C.SetTooltip(ui.leave, L.TIP_LEAVE)
    ui.leaveHelp = C.Label(p, L.LEAVE_HELP, "help", Theme.Color.white)
    if ui.leaveHelp.SetWordWrap then ui.leaveHelp:SetWordWrap(true) end
    if ui.leaveHelp.SetWidth then ui.leaveHelp:SetWidth(innerW - 32) end
    if ui.leaveHelp.SetHeight then ui.leaveHelp:SetHeight(32) end
    if ui.leaveHelp.SetMaxLines then pcall(ui.leaveHelp.SetMaxLines, ui.leaveHelp, 2) end

    ui.transfer = C.Button(p, (GW.L.UI_186DFDF66F72 or "Transfer preferences"), 220, 30, function() openTransfer(ui) end, "blue")
    C.SetTooltip(ui.transfer, (GW.L.UI_12BC46D937EA or "Copy or restore personal preferences. Guild records, templates, chat, attendance and notes are excluded."))

    if scroll.HookScript then
        scroll:HookScript("OnSizeChanged", function() layoutSettings(ui) end)
    end
    layoutSettings(ui)

    f.ui = ui
    return f
end

function Settings.Refresh(ui)
    if not ui then return end
    Theme.SetText(ui.version, string.format(L.SETTINGS_VERSION, GW.VERSION), "help")
    ui.scale:SetValue(tonumber(GW.Storage.Get("scale", 1)) or 1)
    ui.text:SetValue(tonumber(GW.Storage.Get("textScale", 1)) or 1)
    ui.sound:SetChecked(GW.Storage.Get("sound") ~= false)
    if ui.remindSoon then
        ui.remindSoon:SetChecked(GW.Storage.Get("remindSoon", true) ~= false)
        ui.remindStart:SetChecked(GW.Storage.Get("remindAtStart", true) ~= false)
        ui.remindAlert:SetChecked(GW.Storage.Get("remindAlert", true) ~= false)
        ui.remindSound:SetChecked(GW.Storage.Get("remindSound", true) ~= false)
        if ui.remindLead.SetLabel then
            ui.remindLead:SetLabel(string.format(L.SETTINGS_NUDGE_LEAD or "%d min", tonumber(GW.Storage.Get("remindLead", 15)) or 15))
        end
    end
    if ui.reminders then
        ui.reminders:SetChecked(GW.Storage.Get("reminders", true) ~= false)
    end
    if ui.story then
        ui.story:SetChecked(GW.Story and GW.Story.IsOn and GW.Story.IsOn())
    end
    if ui.greeter then
        ui.greeter:SetChecked(GW.Storage.Get("greeter", true) ~= false)
    end
    if ui.guildInvite then
        local canInv = GW.Compat.IsInGuild() and GW.Permissions and GW.Permissions.CanGuildInvite and GW.Permissions.CanGuildInvite()
        C.SetShown(ui.guildInvite, canInv and true or false)
    end
    if ui.leave then
        C.SetShown(ui.leave, GW.Compat.IsInGuild())
        C.SetShown(ui.leaveHelp, GW.Compat.IsInGuild())
    end
    if ui._syncScroll then ui._syncScroll() end
end

-- The game hosts a second view of the same personal settings. Build
-- its controls only when the player selects Guild Gate.
local nativePanel, registered
local function refreshNative(panel)
    if not panel.options then panel.options = Settings.Create(panel, true) end
    Settings.Refresh(panel.options.ui)
end

local function registerNativeSettings()
    if registered then return end
    local api = _G.Settings
    local modern = api and type(api.RegisterCanvasLayoutCategory) == "function"
        and type(api.RegisterAddOnCategory) == "function"
    local legacy = type(_G.InterfaceOptions_AddCategory) == "function"
    if not modern and not legacy then return end

    if not nativePanel then
        nativePanel = CreateFrame("Frame", "GuildWaystationNativeSettings")
        nativePanel.name = GW.NAME or "Guild Gate"
        nativePanel.OnRefresh = refreshNative
        nativePanel.OnDefault = function(panel)
            if not panel.options then refreshNative(panel) end
            resetPersonalSettings(panel.options.ui)
        end
        nativePanel.refresh = function() refreshNative(nativePanel) end
        nativePanel.default = function() nativePanel:OnDefault() end
        nativePanel:SetScript("OnShow", refreshNative)
        nativePanel:Hide()
    end

    if modern then
        local ok, category = pcall(api.RegisterCanvasLayoutCategory, nativePanel, nativePanel.name)
        if ok and category then
            registered = pcall(api.RegisterAddOnCategory, category)
        end
    end
    if not registered and legacy then
        registered = pcall(_G.InterfaceOptions_AddCategory, nativePanel)
    end
end

if GW.Events then
    GW.Events.On("ADDON_LOADED", function(_, name)
        if name == ADDON or name == "Blizzard_Settings" or name == "Blizzard_InterfaceOptions" then
            registerNativeSettings()
        end
    end, "settings")
    GW.Events.On("PLAYER_LOGIN", registerNativeSettings, "settings")
end
