-- Guild Gate — Calendar board (0.1.0-alpha.35).
-- This week's (or month's) guild activities, each in the reader's own
-- local time, today lit with the native glow. Click an activity for
-- details and sign-up; officers (whoever may post) get New Activity.
-- Only activities with a real start time (startAt) are placed; the
-- footer counts the free-text ones. Built with the shell; refreshes
-- only while visible (Shell.RefreshCurrentPage).
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Cal = {}
GW.Calendar = Cal

Cal.WEEK_ENTRIES = 7
Cal.MONTH_ENTRIES = 2

local function T() return GW.Time end

local function str(key, fallback) return (L and L[key]) or fallback end

local function well(parent)
    if GW.Lita and GW.Lita.HomePanel then
        GW.Lita.HomePanel(parent, 16)
    elseif Theme.ApplyInset then
        Theme.ApplyInset(parent)
    end
end

local function calendarCell(parent)
    local field = parent:CreateTexture(nil, "BACKGROUND")
    field:SetAllPoints(parent)
    Theme.SetColorTexture(field, Theme.Color.plumPanel, 0.91)
    local side = parent:CreateTexture(nil, "BORDER")
    side:SetPoint("TOPRIGHT"); side:SetPoint("BOTTOMRIGHT"); side:SetWidth(1)
    Theme.SetColorTexture(side, Theme.Color.gold, 0.25)
    local base = parent:CreateTexture(nil, "BORDER")
    base:SetPoint("BOTTOMLEFT"); base:SetPoint("BOTTOMRIGHT"); base:SetHeight(1)
    Theme.SetColorTexture(base, Theme.Color.gold, 0.25)
    return field
end

local function hoverGlow(btn, alpha)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(btn)
    Theme.NativeHighlight(hl, alpha or 0.45)
    return hl
end

-- One clickable activity line (time over title). Frameless: the hover
-- is the game's quest-title glow; "signed up" is a soft gold dot.
local function makeEntry(parent, compact)
    local b = CreateFrame("Button", nil, parent)
    hoverGlow(b, compact and 0.35 or 0.45)
    b.time = Theme.CreateFontString(b, "OVERLAY", "help")
    Theme.SetTextColor(b.time, Theme.Color.gold)
    b.title = Theme.CreateFontString(b, "OVERLAY", "help")
    Theme.SetTextColor(b.title, Theme.Color.white)
    if compact then
        b.time:Hide()
        b.eventBand = b:CreateTexture(nil, "BACKGROUND")
        b.eventBand:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
        b.eventBand:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
        b.title:SetPoint("LEFT", b, "LEFT", 5, 0)
        b.title:SetPoint("RIGHT", b, "RIGHT", -14, 0)
        if b.title.SetMaxLines then pcall(b.title.SetMaxLines, b.title, 1) end
        if b.title.SetWordWrap then b.title:SetWordWrap(false) end
    else
        b.time:SetPoint("TOPLEFT", b, "TOPLEFT", 6, -4)
        b.time:SetPoint("RIGHT", b, "RIGHT", -14, 0)
        b.title:SetPoint("TOPLEFT", b.time, "BOTTOMLEFT", 0, -2)
        b.title:SetPoint("RIGHT", b, "RIGHT", -6, 0)
        if b.title.SetWordWrap then b.title:SetWordWrap(true) end
        if b.title.SetMaxLines then pcall(b.title.SetMaxLines, b.title, 2) end
    end
    if b.time.SetJustifyH then b.time:SetJustifyH("LEFT") end
    if b.title.SetJustifyH then b.title:SetJustifyH("LEFT") end
    b.dot = b:CreateTexture(nil, "OVERLAY")
    if b.dot.SetTexture then pcall(b.dot.SetTexture, b.dot, Theme.Media("glow_round")) end
    if b.dot.SetBlendMode then pcall(b.dot.SetBlendMode, b.dot, "ADD") end
    b.dot:SetSize(10, 10)
    b.dot:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, compact and -4 or -6)
    if b.dot.SetVertexColor then pcall(b.dot.SetVertexColor, b.dot, Theme.Unpack(Theme.Color.goldBright or Theme.Color.gold, 1)) end
    b.rule = Theme.GiltRule(b, 2, "ARTWORK", 1)
    if b.rule then
        b.rule:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, 0)
        b.rule:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 0)
        if b.rule.SetAlpha then b.rule:SetAlpha(0.45) end
        if compact then b.rule:Hide() end
    end
    b:SetScript("OnClick", function(self)
        if self._act and self._guildKey and self._guildKey == GW.Identity.GuildKey() then
            if self.SelectPreview then self.SelectPreview(self._act.id, self._guildKey) end
            Cal.ShowDetail(self._act)
        end
    end)
    b:SetScript("OnEnter", function(self)
        if self._act and self._guildKey and self._guildKey == GW.Identity.GuildKey()
            and GameTooltip and GameTooltip.SetOwner then
            pcall(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_RIGHT")
            local title = self._act.title or ""
            if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
            pcall(GameTooltip.SetText, GameTooltip, title, Theme.Unpack(Theme.Color.gold))
            pcall(GameTooltip.AddLine, GameTooltip, T().Format(self._act.startAt), 1, 1, 1)
            if self._act.where and self._act.where ~= "" then pcall(GameTooltip.AddLine, GameTooltip, self._act.where, 1, 1, 1) end
            pcall(GameTooltip.Show, GameTooltip)
        end
    end)
    b:SetScript("OnLeave", function() if GameTooltip and GameTooltip.Hide then pcall(GameTooltip.Hide, GameTooltip) end end)
    return b
end

local function fillEntry(b, act, nowE, guildKey)
    b._act, b._guildKey = act, guildKey
    if b.eventBand then
        local color = act.kind == "runs" and Theme.Color.amethyst
            or (act.kind == "social" and Theme.Color.online) or Theme.Color.plumHeader
        Theme.SetColorTexture(b.eventBand, color or Theme.Color.gold, 0.44)
    end
    local title = act.title or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    Theme.SetText(b.time, T().Format(act.startAt, "clock"), "help")
    Theme.SetText(b.title, title, "help")
    local past = act.startAt < nowE - 3600
    Theme.SetTextColor(b.time, past and Theme.Color.dimSilver or Theme.Color.gold)
    Theme.SetTextColor(b.title, past and Theme.Color.dimSilver or Theme.Color.white)
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    C.SetShown(b.dot, GW.Data.Activities.IsSigned(act, me))
    b:Show()
end

-- Reuse the day's visible rows when a member pages through a busy column.
local function paintWeekEntries(col, list, cap, nowE, guildKey)
    local pages = math.max(1, math.ceil(#list / cap))
    col.page = math.min(col.page or 1, pages)
    local offset = (col.page - 1) * cap
    for i, entry in ipairs(col.entries) do
        local act = i <= cap and list[offset + i]
        if act then
            fillEntry(entry, act, nowE, guildKey)
        else
            entry._act, entry._guildKey = nil, nil
            entry:Hide()
        end
    end
    C.SetShown(col.more, pages > 1)
    if pages > 1 then
        col.more:SetText(string.format("%d / %d  >", col.page, pages))
    end
end

local function createMonthPreview(parent, height)
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(248, height)
    well(p)
    p.emptyIco = p:CreateTexture(nil, "ARTWORK")
    p.emptyIco:SetTexture(Theme.Icon("act_calendar"))
    p.emptyIco:SetSize(40, 40)
    p.emptyIco:SetPoint("TOP", p, "TOP", 0, -54)
    local art = p:CreateTexture(nil, "ARTWORK")
    art:SetPoint("TOPLEFT", 8, -8)
    art:SetPoint("TOPRIGHT", -8, -8)
    art:SetHeight(94)
    p.art = art

    p.title = C.Label(p, "", "section", Theme.Color.gold)
    p.title:SetPoint("TOPLEFT", 14, -114)
    p.title:SetPoint("RIGHT", -14, 0)
    p.title:SetHeight(40)
    p.title:SetJustifyV("MIDDLE")
    if p.title.SetWordWrap then p.title:SetWordWrap(true) end
    if p.title.SetMaxLines then p.title:SetMaxLines(2) end
    local rule = Theme.GiltRule(p, 4, "ARTWORK", 1)
    rule:SetPoint("TOPLEFT", 14, -154)
    rule:SetPoint("TOPRIGHT", -14, -154)

    p.summary = C.Label(p, "", "body", Theme.Color.white)
    p.summary:SetPoint("TOPLEFT", 14, -168)
    p.summary:SetPoint("RIGHT", -14, 0)
    if p.summary.SetWordWrap then p.summary:SetWordWrap(true) end
    local function openCurrent(handler)
        if not p.activity or not p.guildKey or p.guildKey ~= GW.Identity.GuildKey() then return end
        if Cal.ShowDetail(p.activity) and handler then handler() end
    end
    p.details = C.Button(p, str("ACT_DETAILS", "Details"), 216, 25, function() openCurrent() end)
    p.details:SetPoint("BOTTOM", 0, 76)
    p.sign = C.Button(p, str("SIGN_UP", "Sign Up"), 216, 25,
        function() openCurrent(Cal.OpenSignup) end, "purple")
    p.sign:SetPoint("BOTTOM", 0, 46)
    p.game = C.Button(p, str("CAL_ADD_GAME", "Add to game calendar"), 216, 25,
        function() openCurrent(Cal.AddToGame) end, "purple")
    p.game:SetPoint("BOTTOM", 0, 16)
    return p
end

local function refreshMonthPreview(ui, days, byKey, guildKey, now)
    local p = ui.preview
    if not p then return end
    C.SetShown(p, ui.mode == "month")
    if ui.mode ~= "month" then
        p.activity, p.guildKey = nil, nil
        return
    end
    local selected, upcoming, first
    for _, day in ipairs(days) do
        for _, activity in ipairs(byKey[day.key] or {}) do
            first = first or activity
            if activity.startAt >= now then upcoming = upcoming or activity end
            if ui.previewGuild == guildKey and activity.id == ui.previewActivity then selected = activity end
        end
    end
    local act = guildKey and (selected or upcoming or first)
    p.activity, p.guildKey = act, guildKey
    C.SetShown(p.art, act and true or false)
    C.SetShown(p.emptyIco, not act)
    if p.title.SetJustifyH then p.title:SetJustifyH(act and "LEFT" or "CENTER") end
    C.SetShown(p.details, act and true or false)
    local A = GW.Data.Activities
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    local signed = act and A.IsSigned(act, me)
    C.SetShown(p.sign, act and not act.approvalRequired and not act.completedAt and act.state ~= "cancelled" and true or false)
    if p.sign.SetLabel then
        p.sign:SetLabel(signed and str("SIGNUP_CHANGE", "Change sign-up") or str("SIGN_UP", "Sign Up"))
    end
    local game = GW.GameCalendar
    local canAdd = act and game and game.Offer and game.Offer(act)
    C.SetShown(p.game, canAdd and true or false)
    if not act then
        Theme.SetText(p.title, str("CAL_EMPTY_MONTH", "No scheduled activities"), "section")
        Theme.SetText(p.summary, str("CAL_EMPTY", "Nothing on the calendar here yet."), "body")
        if p.summary.SetJustifyH then p.summary:SetJustifyH("CENTER") end
        return
    end
    if Theme.ActivityThumb then p.art:SetTexture(Theme.ActivityThumb(act.kind)) end
    local title = act.title or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    Theme.SetText(p.title, title, "section")
    local _, going = A.FormatSeatList(act, "going", 0)
    local _, waiting = A.FormatSeatList(act, "waitlist", 0)
    local lines = {T().Format(act.startAt)}
    if act.where and act.where ~= "" then lines[#lines + 1] = act.where end
    lines[#lines + 1] = string.format("%s: %d", str("CAL_D_WHO", "Going"), going)
    if act.completedAt then
        lines[#lines + 1] = str("ACT_COMPLETED_EVIDENCE", "Completed · confirmed by the organizer.")
    end
    lines[#lines + 1] = string.format("%s: %d", str("CAL_D_WAITING", "Waiting"), waiting)
    Theme.SetText(p.summary, table.concat(lines, "\n"), "body")
    if p.summary.SetJustifyH then p.summary:SetJustifyH("LEFT") end
end

function Cal.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, mode = "week", weekCols = {}, monthCells = {} }
    f.ui = ui
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local W = (R and R.host and R.host.w) or 876
    local H = (R and R.host and R.host.h) or 508
    ui.W, ui.H = W, H

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(26, 26)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("act_calendar")) end
    ico:SetPoint("TOPLEFT", 4, -4)
    ui.title = C.Label(f, str("TAB_CALENDAR", "Calendar"), "title", Theme.Color.goldBright)
    ui.title:SetPoint("TOPLEFT", ico, "TOPRIGHT", 8, 2)
    ui.subtitle = C.Label(f, str("CAL_SUBTITLE", "Guild activities and events."), "help", Theme.Color.white)
    ui.subtitle:SetPoint("TOPLEFT", ui.title, "BOTTOMLEFT", 0, -1)

    ui.prev = C.IconButton(f, "pager_prev", str("CAL_PREV", "Earlier"), function() Cal.Step(ui, -1) end, 24)
    ui.prev:SetPoint("TOPLEFT", 110, -38)
    ui.range = C.Label(f, "", "label", Theme.Color.white)
    ui.range:SetPoint("LEFT", ui.prev, "RIGHT", 4, 0)
    if ui.range.SetWidth then ui.range:SetWidth(180) end
    if ui.range.SetJustifyH then ui.range:SetJustifyH("CENTER") end
    ui.next = C.IconButton(f, "pager_next", str("CAL_NEXT", "Later"), function() Cal.Step(ui, 1) end, 24)
    ui.next:SetPoint("LEFT", ui.range, "RIGHT", 4, 0)
    ui.today = C.Button(f, str("CAL_TODAY", "Today"), 86, 24, function()
        ui.anchor, ui.selDay = nil, nil
        Cal.Refresh(ui)
    end)
    ui.today:SetPoint("TOPLEFT", 4, -38)

    ui.newBtn = C.Button(f, str("BTN_NEW_ACTIVITY", "New Activity"), 130, 24, function()
        local day = ui.selDay or ui.focusDay
        local prefill
        if day and T() then
            prefill = { date = T().DayKey(day) }
        end
        if GW.Activities and GW.Activities.OpenNew then GW.Activities.OpenNew(prefill) end
    end, "purple")
    ui.newBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -37)
    C.SetTooltip(ui.newBtn, str("TIP_CAL_NEW", "Post an activity on the day you picked. Guild Gate shares it with the guild."))
    ui.monthPill = C.FilterPill(f, str("CAL_MONTH", "Month"), function() ui.mode = "month"; Cal.Refresh(ui) end)
    ui.monthPill:SetPoint("RIGHT", ui.newBtn, "LEFT", -14, 0)
    ui.weekPill = C.FilterPill(f, str("CAL_WEEK", "Week"), function() ui.mode = "week"; Cal.Refresh(ui) end)
    ui.weekPill:SetPoint("RIGHT", ui.monthPill, "LEFT", -6, 0)

    local gridTop, footH = 70, 24
    local gap, boardPad = 1, 6
    local colW = math.floor((W - boardPad * 2 - gap * 6) / 7)
    local gridH = H - gridTop - footH - 4
    ui.colW, ui.gridTop, ui.gridH, ui.gap = colW, gridTop, gridH, gap

    local weekRowH = 46
    ui.weekEntryLimit = math.max(1, math.min(Cal.WEEK_ENTRIES, math.floor((gridH - 64) / weekRowH)))
    -- Keep the two time views in the same violet, gilt-edged board.
    ui.week = CreateFrame("Frame", nil, f)
    ui.week:SetPoint("TOPLEFT", 0, -gridTop)
    ui.week:SetSize(W, gridH)
    well(ui.week)
    local i
    for i = 1, 7 do
        local col = CreateFrame("Button", nil, ui.week)
        col:SetSize(colW, gridH - boardPad * 2)
        col:SetPoint("TOPLEFT", boardPad + (i - 1) * (colW + gap), -boardPad)
        calendarCell(col)
        col.content = CreateFrame("Frame", nil, col)
        col.content:SetAllPoints(col)
        if col.content.SetFrameLevel and col.GetFrameLevel then col.content:SetFrameLevel((col:GetFrameLevel() or 0) + 3) end
        -- On the content layer, above the recessed well art.
        col.todayGlow = col.content:CreateTexture(nil, "ARTWORK")
        col.todayGlow:SetPoint("TOPLEFT", col, "TOPLEFT", 2, -2)
        col.todayGlow:SetPoint("TOPRIGHT", col, "TOPRIGHT", -2, -2)
        col.todayGlow:SetHeight(40)
        Theme.NativeHighlight(col.todayGlow, 0.85)
        col.day = Theme.CreateFontString(col.content, "OVERLAY", "label")
        col.day:SetPoint("TOP", col, "TOP", 0, -6)
        col.date = Theme.CreateFontString(col.content, "OVERLAY", "help")
        col.date:SetPoint("TOP", col.day, "BOTTOM", 0, -2)
        col.rule = Theme.GiltRule(col.content, 4, "ARTWORK", 2)
        col.rule:SetPoint("TOPLEFT", col, "TOPLEFT", 6, -42)
        col.rule:SetPoint("TOPRIGHT", col, "TOPRIGHT", -6, -42)
        col.entries = {}
        local j
        for j = 1, Cal.WEEK_ENTRIES do
            local e = makeEntry(col.content, false)
            e:SetSize(colW - 8, weekRowH - 2)
            e:SetPoint("TOPLEFT", col, "TOPLEFT", 4, -43 - (j - 1) * weekRowH)
            e:Hide()
            col.entries[j] = e
        end
        col.more = C.Button(col.content, "", colW - 10, 20, function()
            local key = GW.Identity.GuildKey()
            if ui.mode ~= "week" or not key or key ~= col.guildKey then return end
            local list = ui._byKey and ui._byKey[col.dayKey] or {}
            local cap = ui.weekEntryLimit or Cal.WEEK_ENTRIES
            local pages = math.ceil(#list / cap)
            if pages < 2 then return end
            col.page = col.page % pages + 1
            paintWeekEntries(col, list, cap, T().Now(), key)
        end)
        col.more:SetPoint("BOTTOM", col, "BOTTOM", 0, 1)
        C.SetTooltip(col.more, str("CAL_DAY_NEXT", "Show the next page of activities for this day."))
        col:SetScript("OnClick", function(self) ui.selDay = self._day; Cal.Refresh(ui) end)
        ui.weekCols[i] = col
    end

    -- Month view: weekday names, then six rows of day cells.
    ui.month = CreateFrame("Frame", nil, f)
    ui.month:SetPoint("TOPLEFT", 0, -gridTop)
    local showPreview = W >= 790 and gridH >= 345
    local monthW = showPreview and W - 258 or W
    local monthColW = math.floor((monthW - boardPad * 2 - gap * 6) / 7)
    ui.month:SetSize(monthW, gridH)
    well(ui.month)
    if showPreview then
        ui.preview = createMonthPreview(f, gridH)
        ui.preview:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -gridTop)
        ui.preview:Hide()
    end
    local headH = 25
    local cellH = math.floor((gridH - headH - gap * 5 - boardPad) / 6)
    ui.cellH = cellH
    ui.monthEntryLimit = math.max(0, math.min(Cal.MONTH_ENTRIES, math.floor((cellH - 22) / 18)))
    ui.monthHead = {}
    for i = 1, 7 do
        local h = Theme.CreateFontString(ui.month, "OVERLAY", "label")
        h:SetPoint("TOPLEFT", boardPad + (i - 1) * (monthColW + gap), -5)
        h:SetWidth(monthColW)
        if h.SetJustifyH then h:SetJustifyH("CENTER") end
        ui.monthHead[i] = h
    end
    local r, c
    for r = 1, 6 do
        for c = 1, 7 do
            local cell = CreateFrame("Button", nil, ui.month)
            cell:SetSize(monthColW, cellH)
            cell:SetPoint("TOPLEFT", boardPad + (c - 1) * (monthColW + gap), -(headH + (r - 1) * (cellH + gap)))
            cell.field = calendarCell(cell)
            cell.content = CreateFrame("Frame", nil, cell)
            cell.content:SetAllPoints(cell)
            if cell.content.SetFrameLevel and cell.GetFrameLevel then cell.content:SetFrameLevel((cell:GetFrameLevel() or 0) + 3) end
            -- On the content layer, above the recessed well art.
            cell.todayGlow = cell.content:CreateTexture(nil, "ARTWORK")
            cell.todayGlow:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, -2)
            cell.todayGlow:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -2, -2)
            cell.todayGlow:SetHeight(20)
            Theme.NativeHighlight(cell.todayGlow, 0.85)
            cell.num = Theme.CreateFontString(cell.content, "OVERLAY", "label")
            cell.num:SetPoint("TOPLEFT", cell, "TOPLEFT", 6, -4)
            cell.entries = {}
            local j
            for j = 1, Cal.MONTH_ENTRIES do
                local e = makeEntry(cell.content, true)
                e:SetSize(monthColW - 6, 17)
                e.SelectPreview = function(id, key)
                    ui.previewActivity, ui.previewGuild = id, key
                    if ui._days then refreshMonthPreview(ui, ui._days, ui._byKey, key, T().Now()) end
                end
                e:SetPoint("TOPLEFT", cell, "TOPLEFT", 3, -22 - (j - 1) * 18)
                e:Hide()
                cell.entries[j] = e
            end
            cell.more = Theme.CreateFontString(cell.content, "OVERLAY", "help")
            Theme.SetTextColor(cell.more, Theme.Color.gold)
            cell.more:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -6, -5)
            cell:SetScript("OnClick", function(self)
                ui.selDay = self._day
                ui.anchor = self._day
                ui.mode = "week"
                Cal.Refresh(ui)
            end)
            ui.monthCells[#ui.monthCells + 1] = cell
        end
    end

    -- Paint the empty message above the dated cells, within the board.
    ui.emptyPanel = CreateFrame("Frame", nil, f)
    ui.emptyPanel:SetSize(math.min(380, W - 32), 88)
    ui.emptyPanel:SetPoint("CENTER", f, "TOP", 0, -(gridTop + gridH * 0.54))
    if ui.emptyPanel.SetFrameLevel and f.GetFrameLevel then ui.emptyPanel:SetFrameLevel(f:GetFrameLevel() + 12) end
    well(ui.emptyPanel)
    local emptyTitle = C.Label(ui.emptyPanel, str("CAL_EMPTY_MONTH", "No scheduled activities"), "title", Theme.Color.goldBright)
    emptyTitle:SetPoint("TOP", 0, -12)
    emptyTitle:SetJustifyH("CENTER")
    ui.empty = C.Label(ui.emptyPanel, str("CAL_EMPTY", "Nothing on the calendar here yet."), "body", Theme.Color.white)
    ui.empty:SetPoint("TOP", emptyTitle, "BOTTOM", 0, -6)
    ui.empty:SetPoint("LEFT", 18, 0)
    ui.empty:SetPoint("RIGHT", -18, 0)
    ui.empty:SetJustifyH("CENTER")
    ui.empty:SetWordWrap(true)
    ui.emptyPanel:Hide()

    ui.zone = C.Label(f, "", "help", Theme.Color.gold)
    ui.zone:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 4)
    if ui.zone.SetWidth then ui.zone:SetWidth(math.floor(W / 2) - 8) end
    if ui.zone.SetMaxLines then pcall(ui.zone.SetMaxLines, ui.zone, 1) end
    ui.free = C.Button(f, "", math.min(240, math.floor(W / 2) - 8), 22, function()
        GW.Activities.OpenUnscheduled()
    end)
    ui.free:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 0)
    ui.free:Hide()

    C.SetShown(ui.month, false)
    return f
end

function Cal.Step(ui, n)
    local base = ui.anchor or T().Now()
    if ui.mode == "month" then
        ui.anchor = T().AddMonths(T().MonthStart(base), n)
    else
        ui.anchor = T().AddDays(T().WeekStart(base), 7 * n)
    end
    ui.selDay = nil
    Cal.Refresh(ui)
end

-- Days shown: { start = local midnight, key = "YYYY-MM-DD", parts }.
function Cal.Days(mode, anchor)
    local Tm = T()
    local first, n
    if mode == "month" then
        first = Tm.WeekStart(Tm.MonthStart(anchor))
        n = 42
    else
        first = Tm.WeekStart(anchor)
        n = 7
    end
    local out, i = {}, nil
    for i = 0, n - 1 do
        local d = Tm.AddDays(first, i)
        out[#out + 1] = { start = d, key = Tm.DayKey(d), parts = Tm.LocalParts(d) }
    end
    return out
end

function Cal.Bucket(days)
    local fromE = days[1].start
    local toE = T().AddDays(days[#days].start, 1)
    local list = GW.Data.Activities.InRange(fromE, toE) or {}
    local byKey, i = {}, nil
    for i = 1, #list do
        local k = T().DayKey(list[i].startAt)
        byKey[k] = byKey[k] or {}
        table.insert(byKey[k], list[i])
    end
    return byKey, #list
end

function Cal.Refresh(ui)
    if not (ui and T()) then return end
    local Tm = T()
    local nowE = Tm.Now()
    local anchor = ui.anchor or nowE
    local mode = ui.mode or "week"
    local days = Cal.Days(mode, anchor)
    local guildKey = GW.Identity.GuildKey()
    local byKey, total = Cal.Bucket(days)
    local todayKey = Tm.DayKey(nowE)
    local monthStart = mode == "month" and Tm.MonthStart(anchor)
    ui.focusDay = monthStart or days[1].start
    if not monthStart or monthStart == Tm.MonthStart(nowE) then
        for _, day in ipairs(days) do
            if day.key == todayKey then
                ui.focusDay = day.start
                break
            end
        end
    end
    local i
    ui._days, ui._byKey, ui._total = days, byKey, total

    ui.weekPill:SetSelected(mode == "week")
    ui.monthPill:SetSelected(mode == "month")
    C.SetShown(ui.week, mode == "week")
    C.SetShown(ui.month, mode == "month")
    local canPost = GW.Data.Activities.CanCreate and GW.Data.Activities.CanCreate()
    if ui.newBtn.SetEnabledLook then ui.newBtn:SetEnabledLook(canPost and true or false) end

    if mode == "week" then
        local a, b = days[1].parts, days[7].parts
        local rangeTxt
        if a.month == b.month then
            rangeTxt = string.format("%s %d – %d, %d", Tm.MonthShort(a.month), a.day, b.day, b.year)
        else
            rangeTxt = string.format("%s %d – %s %d, %d", Tm.MonthShort(a.month), a.day, Tm.MonthShort(b.month), b.day, b.year)
        end
        Theme.SetText(ui.range, rangeTxt, "label")
        for i = 1, 7 do
            local col, d = ui.weekCols[i], days[i]
            col._day = d.start
            local isToday = d.key == todayKey
            local isSel = ui.selDay and Tm.DayKey(ui.selDay) == d.key
            C.SetShown(col.todayGlow, isToday or isSel)
            if col.todayGlow.SetAlpha then col.todayGlow:SetAlpha(isToday and 1 or 0.5) end
            Theme.SetText(col.day, (isToday and str("CAL_TODAY", "Today")) or Tm.DayShort(d.parts.wday), "label")
            Theme.SetTextColor(col.day, isToday and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.gold)
            Theme.SetText(col.date, string.format("%s %d", Tm.MonthShort(d.parts.month), d.parts.day), "help")
            Theme.SetTextColor(col.date, Theme.Color.white)
            if col.dayKey ~= d.key or col.guildKey ~= guildKey then col.page = 1 end
            col.dayKey, col.guildKey = d.key, guildKey
            paintWeekEntries(col, byKey[d.key] or {}, ui.weekEntryLimit or Cal.WEEK_ENTRIES, nowE, guildKey)
        end
    else
        local mp = Tm.LocalParts(Tm.MonthStart(anchor))
        Theme.SetText(ui.range, string.format("%s %d", Tm.MonthName(mp.month), mp.year), "label")
        for i = 1, 7 do
            Theme.SetText(ui.monthHead[i], Tm.DayShort(i), "label")
            Theme.SetTextColor(ui.monthHead[i], Theme.Color.gold)
        end
        for i = 1, 42 do
            local cell, d = ui.monthCells[i], days[i]
            cell._day = d.start
            local isToday = d.key == todayKey
            local inMonth = d.parts.month == mp.month
            C.SetShown(cell.todayGlow, isToday)
            Theme.SetText(cell.num, tostring(d.parts.day), "label")
            Theme.SetTextColor(cell.num, isToday and (Theme.Color.goldBright or Theme.Color.gold)
                or (inMonth and Theme.Color.white or Theme.Color.dimSilver))
            if cell.field then cell.field:SetAlpha(inMonth and 1 or 0.45) end
            local list = byKey[d.key] or {}
            local j
            for j = 1, Cal.MONTH_ENTRIES do
                local e = cell.entries[j]
                if list[j] and j <= (ui.monthEntryLimit or Cal.MONTH_ENTRIES) then
                    fillEntry(e, list[j], nowE, guildKey)
                else e._act, e._guildKey = nil, nil; e:Hide() end
            end
            local limit = ui.monthEntryLimit or Cal.MONTH_ENTRIES
            if #list > limit then
                Theme.SetText(cell.more, string.format(str("CAL_MORE", "+%d more"), #list - limit), "help")
                C.SetShown(cell.more, true)
            else
                C.SetShown(cell.more, false)
            end
        end
    end
    refreshMonthPreview(ui, days, byKey, guildKey, nowE)
    C.SetShown(ui.emptyPanel or ui.empty, total == 0 and not (ui.preview and mode == "month"))
    if total == 0 then
        Theme.SetText(ui.empty, canPost and str("CAL_EMPTY_POST", "Nothing here yet. Use New Activity, or give an activity a day and a time.")
            or str("CAL_EMPTY", "Nothing on the calendar here yet."), "body")
    end
    Theme.SetText(ui.zone, string.format(str("CAL_ZONE", "Times are your local time (%s)."), Tm.ZoneLabel(nowE)), "help")
    local free = GW.Data.Activities.Unscheduled and GW.Data.Activities.Unscheduled() or 0
    C.SetShown(ui.free, free > 0)
    if free > 0 then ui.free:SetText(string.format(L.CAL_BROWSE_UNTIMED, free)) end
end

------------------------------------------------------------------------
-- Detail overlay: one activity, sign up / withdraw, game calendar.
------------------------------------------------------------------------
local detail
local DW, DH = 800, 518

local function currentDetail()
    local p = detail
    if not (p and p._act) then return end
    if not p._guildKey or p._guildKey ~= GW.Identity.GuildKey() then
        Cal.HideDetail()
        return
    end
    return p
end

local function buildDetail()
    if detail then return detail end
    local host = GW.Shell and GW.Shell.GetFrame and GW.Shell.GetFrame()
    if not host then return nil end
    local cover = CreateFrame("Frame", nil, host)
    cover:SetAllPoints(host)
    if cover.SetFrameStrata then cover:SetFrameStrata("DIALOG") end
    if cover.EnableMouse then cover:EnableMouse(true) end
    local dim = cover:CreateTexture(nil, "BACKGROUND")
    dim:SetPoint("TOPLEFT", 14, -14)
    dim:SetPoint("BOTTOMRIGHT", -14, 14)
    Theme.SetColorTexture(dim, Theme.Color.black, 0.72)
    local base = CreateFrame("Frame", nil, cover)
    base:SetSize(DW, DH)
    base:SetPoint("CENTER", cover, "CENTER", 60, -6)
    if GW.Lita and GW.Lita.Inset then
        local inset = GW.Lita.Inset(base)
        inset:SetAllPoints(base)
        if GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(inset) end
    end
    local p = CreateFrame("Frame", nil, base)
    p:SetAllPoints(base)
    if p.SetFrameLevel and base.GetFrameLevel then p:SetFrameLevel((base:GetFrameLevel() or 0) + 4) end
    p.cover = cover

    p.title = Theme.CreateFontString(p, "OVERLAY", "title")
    Theme.SetTextColor(p.title, Theme.Color.gold)
    p.title:SetPoint("TOP", p, "TOP", 0, -22)
    p.title:SetWidth(DW - 60)
    if p.title.SetJustifyH then p.title:SetJustifyH("CENTER") end
    if p.title.SetMaxLines then pcall(p.title.SetMaxLines, p.title, 1) end
    p.meta = Theme.CreateFontString(p, "OVERLAY", "help")
    Theme.SetTextColor(p.meta, Theme.Color.gold)
    p.meta:SetPoint("TOP", p.title, "BOTTOM", 0, -6)
    p.rule = Theme.GiltRule(p, 6, "ARTWORK", 1)
    p.rule:SetPoint("TOPLEFT", 36, -74)
    p.rule:SetPoint("TOPRIGHT", -36, -74)

    local function row(y, label)
        local lab = Theme.CreateFontString(p, "OVERLAY", "label")
        Theme.SetTextColor(lab, Theme.Color.gold)
        Theme.SetText(lab, label, "label")
        lab:SetPoint("TOPLEFT", 40, y)
        lab:SetWidth(110)
        if lab.SetJustifyH then lab:SetJustifyH("LEFT") end
        local val = Theme.CreateFontString(p, "OVERLAY", "body")
        Theme.SetTextColor(val, Theme.Color.white)
        val:SetPoint("TOPLEFT", 156, y)
        val:SetWidth(DW - 196)
        if val.SetJustifyH then val:SetJustifyH("LEFT") end
        if val.SetWordWrap then val:SetWordWrap(true) end
        if val.SetMaxLines then pcall(val.SetMaxLines, val, 2) end
        return val, lab
    end
    p.when = row(-90, str("CAL_D_WHEN", "When"))
    if p.when.SetMaxLines then pcall(p.when.SetMaxLines, p.when, 1) end
    p.where = row(-116, str("CAL_D_WHERE", "Where"))
    if p.where.SetMaxLines then pcall(p.where.SetMaxLines, p.where, 1) end
    p.group = row(-142, str("CAL_D_GROUP", "Group"))
    if p.group.SetMaxLines then pcall(p.group.SetMaxLines, p.group, 1) end
    p.note = row(-168, str("CAL_D_NOTE", "Note"))
    if p.note.SetMaxLines then pcall(p.note.SetMaxLines, p.note, 2) end
    p.who = row(-210, str("CAL_D_WHO", "Going"))
    if p.who.SetMaxLines then pcall(p.who.SetMaxLines, p.who, 3) end
    p.wait = row(-272, str("CAL_D_WAITING", "Waiting"))
    if p.wait.SetMaxLines then pcall(p.wait.SetMaxLines, p.wait, 2) end
    p.status = Theme.CreateFontString(p, "OVERLAY", "help")
    p.status:SetPoint("BOTTOMLEFT", 32, 96)
    p.status:SetWidth(DW - 64)
    if p.status.SetJustifyH then p.status:SetJustifyH("LEFT") end
    if p.status.SetWordWrap then p.status:SetWordWrap(true) end
    if p.status.SetMaxLines then pcall(p.status.SetMaxLines, p.status, 2) end

    p.close = C.Button(p, str("CHECK_CLOSE", "Close"), 100, 26, function() Cal.HideDetail() end)
    p.close:SetPoint("BOTTOMRIGHT", -28, 22)
    p.sign = C.Button(p, str("SIGN_UP", "Sign Up"), 132, 26, function() Cal.OpenSignup() end, "purple")
    p.sign:SetPoint("RIGHT", p.close, "LEFT", -10, 0)
    p.withdraw = C.Button(p, str("WITHDRAW", "Withdraw"), 110, 26, function() Cal.Withdraw() end)
    p.withdraw:SetPoint("RIGHT", p.sign, "LEFT", -10, 0)
    p.game = C.Button(p, str("CAL_ADD_GAME", "Add to game calendar"), 210, 26, function() Cal.AddToGame() end, "blue")
    p.game:SetPoint("BOTTOMLEFT", 28, 22)
    C.SetTooltip(p.game, str("TIP_CAL_GAME", "Adds a guild event to the game's calendar, at this time. Only on this press; you can edit or remove it in the game calendar."))
    p.complete = C.Button(p, str("ACT_MARK_COMPLETE", "Mark complete"), 156, 26, function() Cal.CompleteActivity() end, "purple")
    p.complete:SetPoint("BOTTOMLEFT", 28, 22)
    C.SetTooltip(p.complete, str("TIP_ACT_COMPLETE", "Record that this activity took place. This does not confirm who attended."))
    p.attendance = C.Button(p, str("ACT_I_ATTENDED", "I attended"), 184, 26, function()
        local current = currentDetail()
        if not current then return end
        local A = GW.Data.Activities
        local status = A.MyAttendance(current._act.id)
        if status == nil then return end
        if A.SetMyAttendance(current._act.id, current._guildKey, not status) then
            current._msg, current._msgBad = nil, nil
        end
        Cal.Repaint()
    end, "purple")
    p.attendance:SetPoint("BOTTOMLEFT", 28, 22)
    C.SetTooltip(p.attendance, str("TIP_ACT_I_ATTENDED", "Save or remove your own attendance confirmation on this character. This does not share it with your guild."))
    p.review = C.Button(p, (GW.L.UI_1E4DDE50DD04 or "Review requests"), 130, 26, function() Cal.ReviewApprovals() end, "purple")
    p.review:SetPoint("BOTTOMLEFT", 248, 22)
    -- Organizer and officer tools.
    p.roster = C.Button(p, str("ROSTER_OPEN", "Roster"), 110, 26, function()
        local current = currentDetail()
        if current and GW.RosterPanel then GW.RosterPanel.Open(current._act) end
    end, "blue")
    p.roster:SetPoint("BOTTOMLEFT", 28, 58)
    C.SetTooltip(p.roster, str("TIP_ROSTER", "Build the groups from the sign-ups and invite everyone."))
    p.edit = C.Button(p, str("ACT_EDIT_SHORT", "Edit"), 90, 26, function() Cal.EditActivity() end)
    p.edit:SetPoint("LEFT", p.roster, "RIGHT", 10, 0)
    p.dup = C.Button(p, str("ACT_DUPLICATE_SHORT", "Duplicate"), 110, 26, function() Cal.DuplicateActivity() end)
    p.dup:SetPoint("LEFT", p.edit, "RIGHT", 10, 0)
    p.cohost = C.Button(p, (GW.L.UI_43B32533FF47 or "Co-host"), 102, 26, function() Cal.OpenCohost() end, "purple")
    C.SetTooltip(p.cohost, (GW.L.UI_D50017D558B7 or "Invite a co-host or reply to an invitation. Co-hosts can manage the roster and invite attendees."))
    p.handoff = C.Button(p, str("HANDOFF_OPEN", "Organizer"), 110, 26, function() Cal.OpenHandoff() end, "purple")
    C.SetTooltip(p.handoff, str("HANDOFF_TIP", "Offer this activity to another organizer, or answer an offer."))
    p.cancelAct = C.Button(p, str("ACT_CANCEL_ACTIVITY", "Cancel activity"), 150, 26, function() Cal.CancelActivity() end, "crimson")
    p.cancelAct:SetPoint("BOTTOMRIGHT", -28, 58)
    cover:Hide()
    detail = p
    return p
end

local function paintDetail()
    local p = currentDetail()
    if not p then return false end
    local act = GW.Data.Activities.Get(p._act.id)
    if not act then
        Cal.HideDetail()
        return false
    end
    if act.state == "cancelled" and p._act.state ~= "cancelled" and p._msgBad then
        p._msg, p._msgBad = nil, nil
    end
    p._act = act
    local Tm = T()
    local title = act.title or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    Theme.SetText(p.title, title, "title")
    local kinds = { events = str("KIND_EVENTS", "Event"), runs = str("KIND_RUNS", "Run"), social = str("KIND_SOCIAL", "Social") }
    local meta = kinds[act.kind] or ""
    if act.author and act.author ~= "" then meta = meta .. "  ·  " .. str("ACT_BY", "by") .. " " .. act.author end
    Theme.SetText(p.meta, meta, "help")
    if act.startAt then
        Theme.SetText(p.when, string.format(str("CAL_D_WHEN_FMT", "%s, %s (your time, %s)"),
            Tm.Format(act.startAt), Tm.Relative(act.startAt), Tm.ZoneLabel(act.startAt)), "body")
    else
        Theme.SetText(p.when, act.when or "", "body")
    end
    Theme.SetText(p.where, (act.where ~= "" and act.where) or "—", "body")
    local shape = GW.Data.Templates and GW.Data.Templates.Summary(act) or ""
    Theme.SetText(p.group, shape ~= "" and shape or "—", "body")
    local desc = act.description or ""
    if GW.Story and GW.Story.Show then desc = GW.Story.Show(desc) end
    Theme.SetText(p.note, desc ~= "" and desc or "—", "body")
    local A = GW.Data.Activities
    local cap = tonumber(act.capacity) or 0
    local who, going = A.FormatSeatList(act, "going", 10)
    local head = cap > 0 and string.format("%d / %d", going, cap) or tostring(going)
    Theme.SetText(p.who, head .. ((who ~= "") and (": " .. who) or ""), "body")
    local wl, nw = A.FormatSeatList(act, "waitlist", 6)
    local tl, nt = A.FormatSeatList(act, "tentative", 6)
    local waits = {}
    if nw > 0 then waits[#waits + 1] = string.format(str("CAL_D_WAITLIST", "Waitlist %d: %s"), nw, wl) end
    if nt > 0 then waits[#waits + 1] = string.format(str("CAL_D_TENTATIVE", "Tentative %d: %s"), nt, tl) end
    Theme.SetText(p.wait, #waits > 0 and table.concat(waits, "   ") or "—", "body")

    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    local signed = A.IsSigned(act, me)
    local organizer = A.SamePlayer(act.author, me)
    local cancelled = act.state == "cancelled"
    local closed = cancelled or act.completedAt
    local seat = signed and A.SeatOf(act, me)
    local full = cap > 0 and going >= cap
    local pending = act.myApproval == "pending"
    local withdrawing = act.myApproval == "withdrawing"
    if p.sign.SetLabel then
        p.sign:SetLabel(act.approvalRequired and not organizer and (GW.L.UI_D65EF673DB63 or "Request to join")
            or signed and str("SIGNUP_CHANGE_SHORT", "Change") or (full and str("SIGNUP_WAIT_BTN", "Join waitlist") or str("SIGN_UP", "Sign Up")))
    end
    C.SetShown(p.sign, not closed and (not act.approvalRequired or organizer or (not signed and not withdrawing)))
    C.SetShown(p.withdraw, (signed or pending or withdrawing) and not organizer and not closed)
    if p.withdraw.SetLabel then
        p.withdraw:SetLabel(withdrawing and (GW.L.UI_7B3794CAF165 or "Retry withdrawal") or pending and (GW.L.UI_84837A216817 or "Cancel request") or str("WITHDRAW", "Withdraw"))
    end
    local queue = organizer and act.approvalRequired and not closed and A.ApprovalQueue(act.id)
    C.SetShown(p.review, queue and #queue > 0 and true or false)
    if queue and #queue > 0 and p.review.SetLabel then p.review:SetLabel((GW.L.UI_D3D6BE5C79C4 or "Review (") .. #queue .. ")") end
    C.SetShown(p.roster, not closed)
    C.SetShown(p.edit, A.CanEdit(act))
    C.SetShown(p.dup, A.CanCreate() and true or false)
    local hosts = GW.Data.Cohosts
    local cohost = hosts and hosts.Get(act.id)
    local invited = cohost and cohost.state == "offered" and A.SamePlayer(cohost.name, me)
    C.SetShown(p.cohost, not closed and hosts and (hosts.CanManage(act.id) or (invited and not cohost.stale and not cohost.responding)) and true or false)
    if p.cohost.SetLabel then p.cohost:SetLabel(invited and (GW.L.UI_2EFD646B9C2F or "Co-host invite") or (GW.L.UI_43B32533FF47 or "Co-host")) end
    local transfer = GW.Data.Handoffs
    local handoff = transfer and transfer.Get(act.id)
    local transferInvite = handoff and handoff.state == "offered" and A.SamePlayer(handoff.target, me)
    C.SetShown(p.handoff, transfer and ((not closed and (transfer.CanManage(act.id) or transferInvite))
        or (handoff and handoff.state == "complete")) and true or false)
    if p.handoff.SetLabel then p.handoff:SetLabel(handoff and handoff.state == "complete"
        and str("HANDOFF_VIEW", "New post") or str("HANDOFF_OPEN", "Organizer")) end
    C.SetShown(p.cancelAct, not closed and A.CanCancel(act) and true or false)
    -- Shown tools sit side by side, no gaps.
    local rows=C.ButtonRows({p.roster,p.edit,p.dup,p.cohost,p.handoff,p.cancelAct},DW-56,10)
    for rowIndex,rowButtons in ipairs(rows) do
        local prev
        for _,btn in ipairs(rowButtons) do
            btn:ClearAllPoints()
            if prev then btn:SetPoint("LEFT", prev, "RIGHT", 10, 0)
            else btn:SetPoint("BOTTOMLEFT", 28, 58+(#rows-rowIndex)*36) end
            prev = btn
        end
    end
    p.status:ClearAllPoints()
    p.status:SetPoint("BOTTOMLEFT",32,math.max(104,68+#rows*36))
    local canComplete = A.CanComplete(act)
    C.SetShown(p.complete, canComplete)
    local offer = not canComplete and GW.GameCalendar and GW.GameCalendar.Offer and GW.GameCalendar.Offer(act)
    C.SetShown(p.game, offer and true or false)
    local myAttendance = not canComplete and not offer and A.MyAttendance(act.id)
    C.SetShown(p.attendance, not canComplete and not offer and myAttendance ~= nil)
    if p.attendance.SetLabel then
        p.attendance:SetLabel(myAttendance and str("ACT_CLEAR_ATTENDANCE", "Undo my check-in")
            or str("ACT_I_ATTENDED", "I attended"))
    end
    if offer and p.game.SetEnabledLook then
        p.game:SetEnabledLook(not GW.GameCalendar.WasAdded(act) and act.startAt > Tm.Now())
    end
    local suggestions = GW.Data.CompletionSuggestions
    local boss = canComplete and suggestions and suggestions.ForActivity(act)
    local st
    if p._msg then st = p._msg
    elseif boss then
        st = string.format(str("ACT_COMPLETE_SUGGESTION", "Game reports %s defeated. If this was your guild run, choose Mark complete."), boss)
    elseif handoff and handoff.state == "committed" then
        st = str("HANDOFF_WAIT", "Handoff queued. Waiting for the new organizer to receive it. Keep Guild Gate open to share.")
    elseif handoff and handoff.state == "complete" then
        st = string.format(str("HANDOFF_DONE", "%s is the new organizer. Open New post for the activity."), handoff.target)
    elseif cancelled and transferInvite then
        st = str("HANDOFF_CLOSED_WAIT", "The original post is closed. Reopen Guild Gate to check for the new organizer's post.")
    elseif transferInvite and handoff.reply then
        st = handoff.error=="permission" and str("HANDOFF_PERMISSION", "You need permission to post guild activities before accepting.")
            or handoff.error=="sharing" and str("HANDOFF_RETRY_HELP", "The new post could not be shared. Keep Guild Gate open and ask the original organizer to reopen theirs.")
            or str("HANDOFF_REPLY_WAIT", "Your answer is queued. The current organizer must receive it.")
    elseif transferInvite then
        st = handoff.stale and str("HANDOFF_CHANGED", "The activity changed. Ask the organizer to send a fresh offer.")
            or str("HANDOFF_INVITED", "You were invited to organize this activity. Open Organizer to answer.")
    elseif cancelled then st = str("CAL_D_CANCELLED", "This activity was cancelled.")
    elseif act.completedAt then
        st = str("ACT_COMPLETED_EVIDENCE", "Completed · confirmed by the organizer.")
        if myAttendance then st = st .. " " .. str("ACT_MY_ATTENDANCE", "You confirmed your attendance privately.") end
    elseif invited then
        st = cohost.stale and "This co-host invitation is out of date. Ask the organizer to offer again."
            or cohost.responding and "Co-host response queued. The organizer must receive it."
            or "The organizer invited you to co-host. Open Co-host invite to respond."
    elseif withdrawing then st = "Withdrawal queued. The organizer must receive it."
    elseif pending then st = "Request queued. You do not have a seat until approved."
    elseif act.myApproval == "declined" then st = "The organizer declined your request."
    elseif act.myApproval == "full" then st = "The organizer's request queue is full."
    elseif organizer and cohost and cohost.state == "offered" then
        st = cohost.stale and ("Co-host offer to " .. cohost.name .. " is out of date.")
            or ("Co-host offer pending: " .. cohost.name .. ".")
    elseif organizer and cohost and cohost.state == "active" then st = "Co-host: " .. cohost.name .. "."
    elseif hosts and hosts.CanAssist(act.id) then st = "You are the co-host. The organizer must receive shared roster edits."
    elseif organizer and act.approvalRequired then st = "Approval required. Only updated Guild Gate clients see this activity."
    elseif organizer then st = str("CAL_D_ORGANIZER", "You're organizing this.")
    elseif seat == "waitlist" then st = string.format(str("CAL_D_WAITLISTED", "You're number %d on the waitlist; you move up when a seat opens."), select(2, A.SeatOf(act, me)) or 1)
    elseif seat == "tentative" then st = str("CAL_D_TENTATIVE_ME", "You're down as tentative. Change to Going when you're sure.")
    elseif signed then st = str("CAL_D_SIGNED", "You're signed up. Reminders follow your Settings.")
    elseif act.approvalRequired then st = "The organizer must approve your request. An approval can put you on the waitlist."
    elseif full then st = str("CAL_D_FULL_WAIT", "This activity is full. You can join the waitlist.")
    else st = "" end
    Theme.SetText(p.status, st, "help")
    Theme.SetTextColor(p.status, p._msgBad and (Theme.Color.crimsonBright or Theme.Color.gold) or Theme.Color.gold)
    return true
end

function Cal.ShowDetail(act)
    local guildKey = GW.Identity.GuildKey()
    if not guildKey or type(act) ~= "table" then return false end
    local p = buildDetail()
    if not p then return false end
    p._act, p._guildKey, p._msg, p._msgBad = act, guildKey, nil, nil
    if not paintDetail() then return false end
    p.cover:Show()
    if p.cover.Raise then pcall(p.cover.Raise, p.cover) end
    return true
end

function Cal.HideDetail()
    if not detail then return end
    detail._act, detail._guildKey = nil, nil
    detail.cover:Hide()
end
function Cal.DetailShown() return detail ~= nil and detail.cover:IsShown() and true or false end
function Cal._Detail() return detail end

local function refreshBoard()
    local page = GW.Shell and GW.Shell.GetPage and GW.Shell.GetPage("calendar")
    if page and page.ui and page.IsShown and page:IsShown() then Cal.Refresh(page.ui) end
end

function Cal.ToggleSignup()
    local p = currentDetail()
    if not p then return end
    local act = p._act
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    local ok, why
    if GW.Data.Activities.IsSigned(act, me) then
        ok, why = GW.Data.Activities.Withdraw(act.id)
    else
        ok, why = GW.Data.Activities.SignUp(act.id)
    end
    if ok then
        p._msg, p._msgBad = nil, nil
        if GW.Compat and GW.Compat.PlayUISound then GW.Compat.PlayUISound() end
    else
        p._msg, p._msgBad = str("CAL_D_FAIL", "That didn't go through") .. " (" .. tostring(why) .. ").", true
    end
    paintDetail()
    refreshBoard()
end

function Cal.OpenSignup()
    local p = currentDetail()
    if not (p and GW.SignupDialog) then return end
    local act, guildKey = p._act, p._guildKey
    GW.SignupDialog.Open(act, function(ok, why)
        if not currentDetail() or p._guildKey ~= guildKey or p._act.id ~= act.id then return end
        if ok or why == "cancelled" then p._msg, p._msgBad = nil, nil
        elseif why == "changed" then
            p._msg, p._msgBad = str("ACT_SIGNUP_CHANGED", "This activity changed. Check its details and sign up again."), true
        else p._msg, p._msgBad = str("CAL_D_FAIL", "That didn't go through") .. " (" .. tostring(why) .. ").", true end
        paintDetail()
        refreshBoard()
    end)
end

function Cal.Withdraw()
    local p = currentDetail()
    if not p then return end
    local ok, why = GW.Data.Activities.Withdraw(p._act.id)
    if not ok then p._msg, p._msgBad = str("CAL_D_FAIL", "That didn't go through") .. " (" .. tostring(why) .. ").", true
    else p._msg, p._msgBad = nil, nil end
    paintDetail()
    refreshBoard()
end

function Cal.EditActivity()
    local p = currentDetail()
    if not (p and GW.Activities and GW.Activities.OpenEdit) then return end
    if GW.Activities.OpenEdit(p._act) then Cal.HideDetail() end
end

function Cal.DuplicateActivity()
    local p = currentDetail()
    if not (p and GW.Activities and GW.Activities.OpenDuplicate) then return end
    if GW.Activities.OpenDuplicate(p._act) then Cal.HideDetail() end
end

local function confirmationContext(p, act, guildKey)
    if not p._act or p._act.id ~= act.id then return false end
    if not guildKey or guildKey ~= GW.Identity.GuildKey() then
        Cal.HideDetail()
        return false
    end
    return true
end

local handoffIndex = 1
function Cal.OpenHandoff()
    local p = currentDetail()
    if not p then return end
    local A, H = GW.Data.Activities, GW.Data.Handoffs
    local act, key = p._act, p._guildKey
    local h = H.Get(act.id)
    if h and h.state == "complete" then
        local successor = A.Get(h.newId)
        if successor then Cal.ShowDetail(successor)
        else
            p._msg = str("HANDOFF_FIND", "The new post has not arrived here yet. Keep Guild Gate open to catch up.")
            paintDetail()
        end
        return
    end
    if h and h.state == "committed" then
        C.Confirm(str("HANDOFF_TITLE", "Hand over this activity?"),
            str("HANDOFF_WAIT", "Handoff queued. Waiting for the new organizer to receive it. Keep Guild Gate open to share."),
            str("HANDOFF_CLOSE", "Close"), str("HANDOFF_CLOSE", "Close"), function() end)
        return
    end
    local function done(ok,why)
        if ok then p._msg,p._msgBad=nil,nil
        else
            local errors = {
                requests = str("HANDOFF_REQUESTS", "Review the unanswered sign-up requests before handing over this activity."),
                permission = str("HANDOFF_PERMISSION", "You need permission to post guild activities before accepting."),
                sharing = str("HANDOFF_SHARING", "Guild sharing is unavailable. Nothing was handed over. Try again."),
            }
            p._msg,p._msgBad=errors[why] or str("HANDOFF_CHANGED", "The activity changed. Ask the organizer to send a fresh offer."),true
        end
        paintDetail()
    end
    local help = str("HANDOFF_HELP", "They must accept. A new post keeps the time, details, attendees and roster; this post closes. Co-host access ends. Unanswered requests must be sent again. Both organizers need an updated Guild Gate and must come online to finish.")
    if H.CanManage(act.id) then
        if h and h.state == "offered" then
            C.Confirm(str("HANDOFF_TITLE", "Hand over this activity?"),
                string.format(str("HANDOFF_PENDING", "Offer sent to %s. You remain the organizer until they accept."), h.target),
                str("HANDOFF_CANCEL", "Cancel offer"), str("HANDOFF_CLOSE", "Close"),
                function() done(H.Revoke(act.id,key,h.rev)) end)
            return
        end
        local candidates = H.Candidates(act.id)
        if #candidates == 0 then
            p._msg,p._msgBad=str("HANDOFF_NO_TARGET", "A guildmate must be Going before you can offer them this activity."),true
            paintDetail();return
        end
        handoffIndex = ((handoffIndex-1)%#candidates)+1
        local target = candidates[handoffIndex]
        local nextChoice = #candidates>1 and {label=str("HANDOFF_NEXT", "Next guildmate"),action=function()
            handoffIndex=handoffIndex+1;Cal.OpenHandoff()
        end} or nil
        C.Confirm(string.format(str("HANDOFF_OFFER_TO", "Offer to %s?"), target.label), help,
            str("HANDOFF_SEND", "Send offer"), str("HANDOFF_NOT_NOW", "Not now"), function()
                if not confirmationContext(p,act,key) then return end
                done(H.Offer(act.id,key,h and h.rev or 0,target.id))
            end,nil,nextChoice)
        return
    end
    if not h or h.state~="offered" or h.reply or h.stale or not A.SamePlayer(h.target,GW.Compat.GetPlayerName()) then return end
    C.Confirm(str("HANDOFF_ACCEPT_TITLE", "Become the organizer?"), help,
        str("HANDOFF_ACCEPT", "Accept"), str("HANDOFF_NOT_NOW", "Not now"), function()
            done(H.Respond(act.id,key,h.rev,true))
        end,nil,{label=str("HANDOFF_DECLINE", "Decline"),action=function()
            done(H.Respond(act.id,key,h.rev,false))
        end})
end

local cohostDialog
local function manageCohost(p)
    local H = GW.Data.Cohosts
    local act, guild = p._act, p._guildKey
    if not cohostDialog then
        local f = CreateFrame("Frame", "GuildWaystationCohostDialog", UIParent)
        f:SetSize(530, 255)
        f:SetPoint("CENTER")
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(145)
        f:SetToplevel(true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        GW.Lita.SanctumDialog(f, 18, 75)
        local function label(text,y,h,style)
            local fs = C.Label(f,text,style or "help",Theme.Color.white)
            fs:SetPoint("TOPLEFT",22,-y)
            fs:SetWidth(486)
            fs:SetHeight(h)
            fs:SetWordWrap(true)
            return fs
        end
        label("Manage co-host",15,26,"title")
        label("Choose a Going guildmate. A new offer replaces the current co-host. They must accept in an updated Guild Gate.",50,42)
        f.current = label("",95,24)
        f.candidate = label("",126,24,"label")
        f.notice = label("",159,38)
        local function cycle(step)
            local n = #f.candidates
            if n == 0 then return end
            f.index = ((f.index - 1 + step) % n) + 1
            f.paint()
        end
        f.prev = C.Button(f,(GW.L.UI_B52B36B7269F or "Back"),70,23,function() cycle(-1) end)
        f.prev:SetPoint("TOPRIGHT",-101,-121)
        f.next = C.Button(f,(GW.L.UI_BC981983E7F5 or "Next"),70,23,function() cycle(1) end)
        f.next:SetPoint("TOPRIGHT",-22,-121)
        f.candidate:SetWidth(316)
        local close = C.Button(f,(GW.L.UI_BBFA773E5A63 or "Close"),92,26,function() f:Hide() end)
        close:SetPoint("BOTTOMRIGHT",-22,18)
        f.offer = C.Button(f,(GW.L.UI_AF851D7FDDC7 or "Send offer"),128,26,function() f.apply(false) end,"purple")
        f.offer:SetPoint("BOTTOMLEFT",22,18)
        f.revoke = C.Button(f,(GW.L.UI_371E1639EBCE or "Remove co-host"),148,26,function() f.apply(true) end,"crimson")
        f.revoke:SetPoint("LEFT",f.offer,"RIGHT",8,0)
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1] = "GuildWaystationCohostDialog" end
        cohostDialog = f
    end
    local f = cohostDialog
    f.candidates, f.index = H.Candidates(act.id), 1
    local state = H.Get(act.id)
    if not state then return end
    f.paint = function()
        local target = f.candidates[f.index]
        Theme.SetText(f.current, state.state == "none" and (GW.L.UI_FA68888D213B or "No co-host assigned.")
            or ((state.state == "active" and "Co-host: " or "Offer sent to: ") .. state.name), "help")
        Theme.SetText(f.candidate, target and (target.label .. "  ·  " .. f.index .. "/" .. #f.candidates)
            or (GW.L.UI_816B8B59068E or "No eligible guildmates are going."), "label")
        C.SetShown(f.prev,#f.candidates>1)
        C.SetShown(f.next,#f.candidates>1)
        C.SetShown(f.offer,target~=nil)
        C.SetShown(f.revoke,state.state~="none")
        if f.revoke.SetLabel then
            f.revoke:SetLabel(state.state=="offered" and (GW.L.UI_6B5ADDDB6B1A or "Cancel offer") or (GW.L.UI_371E1639EBCE or "Remove co-host"))
        end
    end
    f.apply = function(revoke)
        if not confirmationContext(p,act,guild) then f:Hide();return end
        local target = f.candidates[f.index]
        local ok, reason
        if revoke then ok, reason = H.Revoke(act.id,guild,state.rev)
        elseif target then
            local current = GW.Data.Activities.Get(act.id)
            if current and current.rev == act.rev then ok, reason = H.Offer(act.id,guild,state.rev,target.id)
            else reason = "changed" end
        end
        if ok then
            f:Hide()
            p._msg,p._msgBad=nil,nil
            paintDetail()
            return
        end
        Theme.SetText(f.notice,reason=="sharing" and (GW.L.UI_A20DEEEA615A or "Guild sharing is unavailable. Try again.")
            or (GW.L.UI_251F14AD2514 or "The activity changed. Close and reopen Co-host."), "help")
    end
    Theme.SetText(f.notice,"","help")
    f.paint()
    f:SetScale(math.max(0.1,math.min(1,(UIParent:GetWidth()-16)/530,(UIParent:GetHeight()-16)/255)))
    f:Show()
    f:Raise()
end

function Cal.OpenCohost()
    local p = currentDetail()
    if not p then return end
    local H,act,guild = GW.Data.Cohosts,p._act,p._guildKey
    if H.CanManage(act.id) then return manageCohost(p) end
    local state = H.Get(act.id)
    if not state or state.state ~= "offered" or state.stale or state.responding
        or not GW.Permissions.SameIdentity(state.name,GW.Compat.GetPlayerName()) then return end
    local function respond(accept)
        if not confirmationContext(p,act,guild) then return end
        local ok,why = H.Respond(act.id,guild,state.rev,accept)
        if ok then p._msg,p._msgBad=nil,nil
        else
            p._msg = why == "sharing" and "Guild sharing is unavailable. Try again." or "The co-host offer changed."
            p._msgBad = true
        end
        paintDetail()
    end
    C.Confirm((GW.L.UI_F7DC1F939FC8 or "Co-host this activity?"),
        (GW.L.UI_2ADCD1AB75EE or "You can help manage the group roster and invite attendees. The organizer keeps control of the activity."),
        (GW.L.UI_BB54DB510A92 or "Accept"), (GW.L.UI_E45714907316 or "Not now"), function() respond(true) end, nil,
        {label=(GW.L.UI_B59CF9ED55BB or "Decline"),action=function() respond(false) end})
end

function Cal.ReviewApprovals()
    local p = currentDetail()
    if not p then return end
    local A = GW.Data.Activities
    local act, guildKey = p._act, p._guildKey
    local queue = A.ApprovalQueue(act.id)
    local request = queue[1]
    if not request then paintDetail(); return end
    local function resolve(approve)
        if not confirmationContext(p, act, guildKey) then return end
        local ok, why = A.DecideApproval(act.id, request.name, request.seq, approve)
        if ok then p._msg, p._msgBad = nil, nil
        else
            p._msg = why == "approval-full" and "The approved list is full." or "That request changed. Review it again."
            p._msgBad = true
        end
        paintDetail()
        refreshBoard()
    end
    local role = request.role ~= "" and (" · " .. A.RoleLabel(request.role)) or ""
    local note = request.note and ("\n" .. ((GW.Story and GW.Story.Show and GW.Story.Show(request.note)) or request.note)) or ""
    C.Confirm((GW.L.UI_B9E90B9A8A04 or "Review sign-up request"), request.name .. role .. (request.status and " · Tentative" or "")
        .. note .. "\n" .. #queue .. (GW.L.UI_12AEF7BD603A or " pending. Approving places this member on the sign-up list."),
        (GW.L.UI_7B2C7F146ABA or "Approve"), (GW.L.UI_E45714907316 or "Not now"), function() resolve(true) end, nil,
        { label = (GW.L.UI_B59CF9ED55BB or "Decline"), action = function() resolve(false) end })
end

function Cal.CompleteActivity()
    local p = currentDetail()
    if not p then return end
    local A = GW.Data.Activities
    local act, guildKey = p._act, p._guildKey
    if not A.CanComplete(act) then return end

    local function go()
        if not confirmationContext(p, act, guildKey) then return end
        local ok = A.Complete(act.id, act.rev)
        if ok then
            p._msg, p._msgBad = nil, nil
        else
            p._msg, p._msgBad = str("ACT_COMPLETE_CHANGED", "This activity changed. Check its details and try again."), true
        end
        paintDetail()
        refreshBoard()
    end
    if not C.Confirm or not C.Confirm(str("ACT_COMPLETE_CONFIRM_T", "Mark this activity complete?"),
        str("ACT_COMPLETE_CONFIRM", "Confirm that this activity took place. Sign-ups will close and Guild Gate will share your confirmation with the guild."),
        L.CONFIRM_YES, L.CONFIRM_NO, go) then
        p._msg, p._msgBad = str("ACT_COMPLETE_SHOW_FAILED", "Couldn't open the confirmation. Try again."), true
        paintDetail()
    end
end

function Cal.CancelActivity()
    local p = currentDetail()
    if not p then return end
    local act = p._act
    local guildKey = GW.Identity.GuildKey()
    local function go()
        if not confirmationContext(p, act, guildKey) then return end
        local A = GW.Data.Activities
        local current = A.Get(act.id)
        if not current or current.title ~= act.title or current.startAt ~= act.startAt then
            p._msg, p._msgBad = str("ACT_CANCEL_CHANGED", "This activity changed. Check its details and try again."), true
            paintDetail()
            return
        end
        if current.state == "cancelled" then
            p._msg, p._msgBad = nil, nil
            paintDetail()
            refreshBoard()
            return
        end
        local ok, why = A.Cancel(act.id)
        if ok then
            local n = math.max(0, A.SignedCount(current) - 1)
            p._msg, p._msgBad = GW.Plural(n, "ACT_CANCEL_DONE1", "ACT_CANCEL_DONE", "Cancelled. The %d person signed up is told when Guild Gate next shares.", "Cancelled. The %d people signed up are told when Guild Gate next shares."), nil
        else
            p._msg, p._msgBad = str("CAL_D_FAIL", "That didn't go through") .. " (" .. tostring(why) .. ").", true
        end
        paintDetail()
        refreshBoard()
    end
    if C.Confirm then
        if not C.Confirm(str("ACT_CANCEL_CONFIRM_T", "Cancel this activity?"),
            string.format(str("ACT_CANCEL_CONFIRM", "Cancel \"%s\"? Everyone signed up sees a notice."), act.title or ""),
            L.CONFIRM_YES, L.CONFIRM_NO, go) then
            p._msg, p._msgBad = str("CAL_D_FAIL", "That didn't go through") .. " (dialog).", true
            paintDetail()
        end
    else
        go()
    end
end

function Cal.Repaint() if detail and detail.cover:IsShown() then paintDetail() end end

if GW.Events then
    GW.Events.On("GW_COMPLETION_SUGGESTED", function()
        if GW.Compat and not GW.Compat.InCombat() then Cal.Repaint() end
    end, Cal)
end

local GAME_WHY = {
    denied = "CAL_GAME_DENIED", unavailable = "CAL_GAME_UNAVAILABLE", past = "CAL_GAME_PAST",
    already = "CAL_GAME_ALREADY", combat = "CAL_GAME_COMBAT", failed = "CAL_GAME_FAILED",
    ["no-guild"] = "STATUS_NO_GUILD", cancelled = "CAL_D_CANCELLED", ["no-time"] = "CAL_GAME_UNAVAILABLE",
}

function Cal.AddToGame()
    local p = currentDetail()
    if not (p and GW.GameCalendar) then return end
    local act = p._act
    local guildKey = GW.Identity.GuildKey()
    local rp = GW.GameCalendar.RealmWhen(act)
    local function go()
        if not confirmationContext(p, act, guildKey) then return end
        local current = GW.Data.Activities.Get(act.id)
        if not current or current.startAt ~= act.startAt or current.title ~= act.title
            or current.where ~= act.where or current.description ~= act.description then
            p._msg, p._msgBad = str("CAL_GAME_CHANGED", "This activity changed. Check its details and try again."), true
            paintDetail()
            return
        end
        local ok, why = GW.GameCalendar.Add(current)
        if ok then
            p._msg, p._msgBad = str("CAL_GAME_OK", "Added to the game's guild calendar."), nil
        else
            p._msg, p._msgBad = str(GAME_WHY[why] or "CAL_GAME_FAILED", (GW.L.UI_97BFC723DBE2 or "The game calendar did not accept it.")), true
        end
        paintDetail()
    end
    if C.Confirm and rp then
        local when = string.format("%s %d, %s", T().MonthShort(rp.month), rp.day, T().Clock(rp.hour, rp.min))
        if not C.Confirm(str("CAL_GAME_CONFIRM_T", "Add to game calendar?"),
            string.format(str("CAL_GAME_CONFIRM", "Add \"%s\" to the guild calendar on %s realm time (%s your time)?"),
                act.title or "", when, T().Format(act.startAt)),
            L.CONFIRM_YES, L.CONFIRM_NO, go) then
            -- No dialog, no action.
            p._msg, p._msgBad = str("CAL_GAME_FAILED", "The game calendar did not accept it."), true
            paintDetail()
        end
    else
        go()
    end
end
