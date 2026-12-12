-- Guild Gate — Officer tools. Access follows native guild
-- permissions. Rank changes stay on the Members panel. This page
-- gathers guild-info and MOTD editing, a guild invite, native bank
-- and calendar, and moderation of addon activities and requests.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Officer = {}
GW.Officer = Officer

local function place(widget, x, y, width, height)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", x, -y)
    if width then widget:SetWidth(width) end
    if height then widget:SetHeight(height) end
end

local function panel(body)
    local card = CreateFrame("Frame", nil, body)
    card:SetFrameLevel(body:GetFrameLevel())
    if GW.Lita and GW.Lita.HomePanel then
        GW.Lita.HomePanel(card, 16)
    else
        local tint = card:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-4))
        Theme.SetColorTexture(tint, { 0.09, 0.055, 0.15 }, 0.96)
        tint:SetAllPoints()
    end
    return card
end

local function layoutTools(ui)
    local scroll = ui.toolsViewport
    local width = scroll:GetWidth()
    if not width or width <= 150 then return end
    local body = ui.body
    local left = math.floor((width - 12) * 0.48)
    local right = width - left - 12
    local rightX = left + 12
    local columns = right >= 310 and 2 or 1
    local buttonW = math.floor((right - 32 - (columns - 1) * 8) / columns)
    local moderationY = 48 + 34 * math.ceil(4 / columns) + 12
    local moderationH = 76 + #ui.modRows * 27
    local contentHeight = math.max(356, moderationY + moderationH + 4)
    body:SetSize(width, contentHeight)
    if ui.toolsSlider then
        local range = math.max(0, contentHeight - (scroll:GetHeight() or 0))
        local offset = math.max(0, math.min(range, scroll:GetVerticalScroll() or 0))
        ui.toolsSlider:SetMinMaxValues(0, range)
        ui.toolsSlider:SetValue(offset)
        if scroll:GetVerticalScroll() ~= offset then scroll:SetVerticalScroll(offset) end
        C.SetShown(ui.toolsSlider, range > 0)
    end

    place(ui.messagePanel, 0, 0, left, 128)
    place(ui.infoPanel, 0, 140, left, 216)
    place(ui.shortcutsPanel, rightX, 0, right, moderationY - 12)
    place(ui.moderationPanel, rightX, moderationY, right, moderationH)

    place(ui.motdCap, 14, 14)
    place(ui.motdEdit, 14, 44, left - 28, 66)
    place(ui.motdSave, left - 104, 10)
    place(ui.infoCap, 14, 154)
    place(ui.infoName, 14, 183, left - 28, 20)
    place(ui.infoEdit, 14, 208, left - 28, 132)
    place(ui.infoSave, left - 104, 150)
    place(ui.shortcutsCap, rightX + 14, 14)
    for i, button in ipairs({ui.btnInvite, ui.btnBank, ui.btnCal, ui.btnWelcome}) do
        local col = (i - 1) % columns
        local row = math.floor((i - 1) / columns)
        place(button, rightX + 16 + col * (buttonW + 8), 44 + row * 34, buttonW)
    end

    place(ui.modCap, rightX + 14, moderationY + 12, right - 28)
    place(ui.modHelp, rightX + 14, moderationY + 36, right - 28, 38)
    place(ui.modEmpty, rightX + 14, moderationY + 78, right - 28)
    for i, row in ipairs(ui.modRows) do
        place(row, rightX + 14, moderationY + 74 + (i - 1) * 27, right - 28, 25)
        row.label:SetWidth(right - 126)
    end
end

function Officer.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, deskView = "tools" }
    -- Week 16: keep the existing tools and add three officer-only views.
    ui.deskPills = {}
    local px = 234
    for _, v in ipairs({ {"tools", "Tools"}, {"desk", "Desk"}, {"todo", "Tasks"}, {"attendance", "Attendance"}, {"rules", "Guild rules"} }) do
        local id = v[1]
        local p = C.FilterPill(f, v[2], function()
            if GW.OfficerDesk then GW.OfficerDesk.SetView(ui, id) end
        end)
        p:SetPoint("TOPLEFT", px, -4); px = px + p:FittedWidth() + 8
        p._id = id; ui.deskPills[#ui.deskPills + 1] = p
    end

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(18, 18)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("nav_officer")) end
    ico:SetPoint("TOPLEFT", 14, -10)
    ui.title = C.Label(f, L.NAV_OFFICER or "Officer", "section", Theme.Color.gold)
    ui.title:SetPoint("LEFT", ico, "RIGHT", 6, 0)

    ui.denied = C.EmptyState(f, L.NAV_OFFICER or "Officer", L.OFFICER_NO_PERMS or "The game has not granted you officer permissions. Rank changes are on the Members panel.")
    ui.denied:SetPoint("TOPLEFT", 24, -80)
    ui.denied:SetPoint("BOTTOMRIGHT", -24, 24)

    local scroll = Theme.CreateTemplate("ScrollFrame", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -46)
    scroll:SetPoint("BOTTOMRIGHT", -32, 8)
    ui.toolsViewport = scroll
    ui.body = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(ui.body)
    if GW.Lita and GW.Lita.ScrollBar then
        local bar, isFallback = GW.Lita.ScrollBar(scroll, scroll)
        ui.toolsScrollBar = bar
        if isFallback then
            ui.toolsSlider = bar
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 5, -3)
            bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 5, 3)
        end
    end
    if scroll.EnableMouseWheel then scroll:EnableMouseWheel(true) end
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local offset = self:GetVerticalScroll() or 0
        local range = math.max(0, ui.body:GetHeight() - self:GetHeight())
        local nextOffset = math.max(0, math.min(range, offset - (delta * 36)))
        local bar = ui.toolsScrollBar or self.ScrollBar
        if bar and bar.SetValue then bar:SetValue(nextOffset)
        else self:SetVerticalScroll(nextOffset) end
    end)
    ui.messagePanel = panel(ui.body)
    ui.infoPanel = panel(ui.body)
    ui.shortcutsPanel = panel(ui.body)
    ui.moderationPanel = panel(ui.body)
    ui.shortcutsCap = C.Label(ui.body, L.OFFICER_GUILD_ACTIONS or "Guild actions", "section", Theme.Color.gold)

    -- Guild message of the day
    ui.motdCap = C.Label(ui.body, L.CARD_MOTD or "Guild Message", "section", Theme.Color.gold)
    ui.motdCap:SetPoint("TOPLEFT", 8, -8)
    ui.motdEdit = C.EditBox(ui.body, 520, 56, 255)
    ui.motdEdit:SetPoint("TOPLEFT", 8, -28)
    if ui.motdEdit.SetMultiLine then ui.motdEdit:SetMultiLine(true) end
    local motdEditBox = ui.motdEdit:GetEditBox()
    if motdEditBox.HookScript then motdEditBox:HookScript("OnTextChanged", function(_, userInput)
        if userInput then ui._motdDirty = true end
    end) end
    ui.motdSave = C.Button(ui.body, L.SAVE or "Save", 90, 24, function()
        local text = ui.motdEdit:GetText() or ""
        if GW.Data and GW.Data.Guild and GW.Data.Guild.SetMOTD then
            local ok = GW.Data.Guild.SetMOTD(text)
            if ok then ui._motdDirty = false; GW.Print(L.MOTD_SAVED or "Guild message saved.")
            else GW.Print(L.MOTD_FAILED or "The game did not accept that message.") end
        end
        Officer.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    ui.motdSave:SetPoint("LEFT", ui.motdEdit, "RIGHT", 12, 0)

    -- Guild information (the longer public text)
    ui.infoCap = C.Label(ui.body, L.OFFICER_INFO or "Guild information", "section", Theme.Color.gold)
    ui.infoCap:SetPoint("TOPLEFT", ui.motdEdit, "BOTTOMLEFT", 0, -16)
    ui.infoName = C.Label(ui.body, "", "label", Theme.Color.white)
    ui.infoName:SetWordWrap(false)
    ui.infoEdit = C.EditBox(ui.body, 520, 72, 500)
    ui.infoEdit:SetPoint("TOPLEFT", ui.infoCap, "BOTTOMLEFT", 0, -6)
    if ui.infoEdit.SetMultiLine then ui.infoEdit:SetMultiLine(true) end
    local infoEditBox = ui.infoEdit:GetEditBox()
    if infoEditBox.HookScript then infoEditBox:HookScript("OnTextChanged", function(_, userInput)
        if userInput then ui._infoDirty = true end
    end) end
    ui.infoSave = C.Button(ui.body, L.SAVE or "Save", 90, 24, function()
        local text = ui.infoEdit:GetText() or ""
        if GW.Compat and GW.Compat.SetGuildInfoText then
            local ok = GW.Compat.SetGuildInfoText(text)
            if ok then ui._infoDirty = false; GW.Print(L.INFO_SAVED or "Guild information saved.")
            else GW.Print(L.INFO_FAILED or "The game did not accept that text.") end
        end
        Officer.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    ui.infoSave:SetPoint("LEFT", ui.infoEdit, "RIGHT", 12, 0)

    -- Native shortcuts
    ui.btnInvite = C.Button(ui.body, L.OFFICER_INVITE or "Invite to Guild", 160, 26, function()
        if GW.Shell and GW.Shell.OpenInvite then GW.Shell.OpenInvite() end
    end)
    ui.btnInvite:SetPoint("TOPLEFT", ui.infoEdit, "BOTTOMLEFT", 0, -16)
    C.SetTooltip(ui.btnInvite, L.TIP_GUILD_INVITE or "Invite a player to the guild, if the game grants you that permission.")

    ui.btnBank = C.Button(ui.body, L.BTN_BANK or "Guild Bank", 140, 26, function()
        local ok, reason = GW.Compat.OpenGuildBank()
        if not ok then
            GW.Print(reason == "missing" and (L.BANK_UNAVAILABLE or "The guild bank isn't available in this realm.")
                or (L.BANK_VISIT or "Visit a guild vault to open the guild bank."))
        end
    end)
    ui.btnBank:SetPoint("LEFT", ui.btnInvite, "RIGHT", 10, 0)

    ui.btnCal = C.Button(ui.body, L.BTN_CALENDAR or "Calendar", 140, 26, function()
        local ok, reason = GW.Compat.OpenGuildCalendar()
        if not ok then
            GW.Print(L.CAL_UNAVAILABLE or "The guild calendar isn't available in this realm.")
        end
    end)
    ui.btnCal:SetPoint("LEFT", ui.btnBank, "RIGHT", 10, 0)

    -- 0.1.0-alpha.38: the welcome card new members see once.
    ui.btnWelcome = C.Button(ui.body, L.WEL_EDIT_BTN or "Welcome card", 150, 26, function()
        if GW.Welcome and GW.Welcome.OpenEditor then GW.Welcome.OpenEditor() end
    end)
    ui.btnWelcome:SetPoint("LEFT", ui.btnCal, "RIGHT", 10, 0)
    C.SetTooltip(ui.btnWelcome, L.WEL_EDIT_TIP or "Write the welcome note and tips new members see when they join.")

    ui.modCap = C.Label(ui.body, L.OFFICER_MOD or "Addon activities and requests", "section", Theme.Color.gold)
    ui.modCap:SetPoint("TOPLEFT", ui.btnInvite, "BOTTOMLEFT", 0, -18)
    ui.modHelp = C.Label(ui.body, L.OFFICER_MOD_HELP or "Cancel a stale activity or close a request. Rank promote, demote and remove stay on the Members panel.", "help", Theme.Color.gold)
    ui.modHelp:SetPoint("TOPLEFT", ui.modCap, "BOTTOMLEFT", 0, -4)
    if ui.modHelp.SetWidth then ui.modHelp:SetWidth(620) end
    if ui.modHelp.SetWordWrap then ui.modHelp:SetWordWrap(true) end
    if ui.modHelp.SetHeight then ui.modHelp:SetHeight(32) end

    ui.modEmpty = C.Label(ui.body, "", "body", Theme.Color.white)
    ui.modEmpty:SetPoint("TOPLEFT", ui.modHelp, "BOTTOMLEFT", 0, -8)
    if ui.modEmpty.SetWidth then ui.modEmpty:SetWidth(620) end

    ui.modRows = {}
    local i
    for i = 1, 6 do
        local row = CreateFrame("Frame", nil, ui.body)
        -- alpha.40: one anchor plus a fixed width. The old TOPRIGHT-to-body anchor pulled the
        -- first row up to the top of the page, over the Guild Message box.
        row:SetSize(620, 26)
        if i == 1 then
            row:SetPoint("TOPLEFT", ui.modHelp, "BOTTOMLEFT", 0, -8)
        else
            row:SetPoint("TOPLEFT", ui.modRows[i - 1], "BOTTOMLEFT", 0, -4)
        end
        row.label = C.Label(row, "", "body", Theme.Color.white)
        row.label:SetPoint("LEFT", 0, 0)
        if row.label.SetWidth then row.label:SetWidth(480) end
        if row.label.SetWordWrap then row.label:SetWordWrap(false) end
        row.btn = C.Button(row, L.CANCEL or "Cancel", 90, 22, function()
            if row._kind == "activity" and row._id then
                local ok, why = GW.Data.Activities.Cancel(row._id)
                if not ok then GW.Print(tostring(why)) end
            elseif row._kind == "request" and row._id then
                local ok, why = GW.Data.Requests.Close(row._id)
                if not ok then GW.Print(tostring(why)) end
            end
            Officer.Refresh(ui)
            if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
        end)
        row.btn:SetPoint("RIGHT", 0, 0)
        C.SetShown(row, false)
        ui.modRows[i] = row
    end

    local function fit()
        local width = f:GetWidth()
        if width and width > 0 then
            local used = 0
            for _, pill in ipairs(ui.deskPills) do used = used + pill:FittedWidth() + 8 end
            local stacked = width - 244 < used
            local x, y = stacked and 12 or 234, stacked and -34 or -4
            for _, pill in ipairs(ui.deskPills) do
                pill:ClearAllPoints()
                pill:SetPoint("TOPLEFT", x, y)
                x = x + pill:FittedWidth() + 8
            end
            scroll:SetPoint("TOPLEFT", 8, stacked and -68 or -46)
            ui.deskTop = stacked and 27 or 0
            if ui.fitDesk then ui.fitDesk() end
        end
        layoutTools(ui)
    end
    if f.HookScript then f:HookScript("OnSizeChanged", fit) end
    if scroll.HookScript then scroll:HookScript("OnSizeChanged", function() layoutTools(ui) end) end
    ui.fitTools = fit
    fit()

    -- Hidden aliases used by older hooks.
    ui.invite = ui.btnInvite
    f.ui = ui
    return f
end

function Officer.Refresh(ui)
    if not ui then return end
    local guild = GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey()
    if ui._draftGuild ~= guild then
        ui._draftGuild = guild; ui._motdDirty, ui._infoDirty = false, false
    end
    local can = GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()
    C.SetShown(ui.denied, not can)
    C.SetShown(ui.toolsViewport, can and (not ui.deskView or ui.deskView == "tools"))
    for _, p in ipairs(ui.deskPills or {}) do C.SetShown(p, can); p:SetSelected(p._id == ui.deskView) end
    Theme.SetText(ui.title, can and ui.deskView == "tools" and (GW.L.UI_EDA1C4BFD1DB or "Officer · Guild management") or L.NAV_OFFICER or "Officer", "section")
    if ui.fitTools then ui.fitTools() end
    if GW.OfficerDesk then GW.OfficerDesk.Refresh(ui) end
    if can and ui.deskView and ui.deskView ~= "tools" then return end
    if not can then
        if ui.denied.SetMessage then
            ui.denied:SetMessage(L.NAV_OFFICER or "Officer", L.OFFICER_NO_PERMS or "The game has not granted you officer permissions. Rank changes are on the Members panel.")
        else
            Theme.SetText(ui.denied, L.OFFICER_NO_PERMS or "The game has not granted you officer permissions. Rank changes are on the Members panel.", "body")
        end
        return
    end
    local snap = GW.Data and GW.Data.Guild and GW.Data.Guild.Snapshot and GW.Data.Guild.Snapshot()
    Theme.SetText(ui.infoName, snap and snap.guildName or "", "label")
    if ui.motdEdit and not ui._motdDirty then
        ui.motdEdit:SetText((snap and snap.motd) or "")
    end
    local canMOTD = GW.Permissions.CanEditMOTD()
    if ui.motdSave and ui.motdSave.SetEnabledLook then ui.motdSave:SetEnabledLook(canMOTD) end
    local info = ""
    if GW.Compat and GW.Compat.GetGuildInfoText then
        info = GW.Compat.GetGuildInfoText() or ""
    end
    if ui.infoEdit and not ui._infoDirty then ui.infoEdit:SetText(info) end
    local canInfo = GW.Permissions.CanEditGuildInfo()
    if ui.infoSave and ui.infoSave.SetEnabledLook then ui.infoSave:SetEnabledLook(canInfo) end

    if ui.btnInvite and ui.btnInvite.SetEnabledLook then
        ui.btnInvite:SetEnabledLook(GW.Permissions.CanGuildInvite())
    end

    -- Moderation list: open activities and requests.
    local items, i = {}, 1
    if GW.Data and GW.Data.Activities and GW.Data.Activities.Query then
        local acts = GW.Data.Activities.Query({}) or {}
        for i = 1, #acts do
            items[#items + 1] = {
                kind = "activity", id = acts[i].id,
                label = (L.TAB_ACTIVITIES or "Activity") .. ": " .. (acts[i].title or ""),
                action = L.CANCEL or "Cancel",
            }
        end
    end
    if GW.Data and GW.Data.Requests and GW.Data.Requests.Query then
        local reqs = GW.Data.Requests.Query({}) or {}
        for i = 1, #reqs do
            items[#items + 1] = {
                kind = "request", id = reqs[i].id,
                label = (L.NAV_REQUESTS or "Request") .. ": " .. (reqs[i].title or ""),
                action = L.REQ_CLOSE or "Close",
            }
        end
    end
    C.SetShown(ui.modEmpty, #items == 0)
    if #items == 0 then
        Theme.SetText(ui.modEmpty, L.OFFICER_MOD_EMPTY or "No open addon activities or requests to moderate.", "body")
    end
    for i = 1, #ui.modRows do
        local row, it = ui.modRows[i], items[i]
        if it then
            C.SetShown(row, true)
            row._kind, row._id = it.kind, it.id
            Theme.SetText(row.label, it.label, "body")
            if row.btn.SetLabel then row.btn:SetLabel(it.action) end
        else
            C.SetShown(row, false)
        end
    end
end
