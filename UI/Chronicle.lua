-- Guild Gate — Chronicle: what this client has seen (created here or
-- received over sync), guild news from the game when the client gives
-- it, and (0.1.0-alpha.42) organizer recaps and optional thanks.
-- Grouped by day, each line says where it came from. It is not a
-- complete guild history and never guesses at what it did not see.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Chronicle = {}
local LINE = { 0.63, 0.43, 0.21 }
local EVENT_ICONS = {
    recap = "nav_activities", thanks = "trophy_heart", trophy = "trophy_cup",
    ["guild-event"] = "nav_hall",
}

local function entryIcon(kind)
    local prefix = (kind or ""):match("^([^-]+)")
    return EVENT_ICONS[kind] or (prefix == "request" and "nav_requests") or "nav_activities"
end
GW.Chronicle = Chronicle

local KIND_LABEL = {
    ["activity-created"]   = L.CHR_ACT_CREATED   or "Activity posted",
    ["activity-completed"] = L.CHR_ACT_COMPLETED or "Completion confirmed by organizer",
    ["activity-cancelled"] = L.CHR_ACT_CANCELLED or "Activity cancelled",
    ["activity-updated"]   = L.CHR_ACT_UPDATED   or "Activity changed",
    ["activity-signup"]    = L.CHR_ACT_SIGNUP    or "Signed up",
    ["activity-withdraw"]  = L.CHR_ACT_WITHDRAW  or "Withdrew",
    ["request-created"]    = L.CHR_REQ_CREATED   or "Request posted",
    ["request-offer"]      = L.CHR_REQ_OFFER     or "Help offered",
    ["request-accepted"]   = L.CHR_REQ_ACCEPTED  or "Offer approved",
    ["request-denied"]     = L.CHR_REQ_DENIED    or "Offer declined",
    ["request-closed"]     = L.CHR_REQ_CLOSED    or "Request closed",
    ["request-withdraw"]   = L.CHR_REQ_WITHDRAW  or "Offer withdrawn",
    ["guild-event"]        = L.CHR_GUILD_EVENT   or "Guild news",
    ["trophy"]             = L.CHR_TROPHY        or "Trophy earned",
    ["recap"]              = L.CHR_RECAP         or "Organizer recap",
    ["thanks"]             = L.CHR_THANKS        or "Thanks",
}
Chronicle.KIND_LABEL = KIND_LABEL

local FILTERS = {
    { id = "all",   label = L.CHR_FILTER_ALL   or "All" },
    { id = "notes", label = L.CHR_FILTER_NOTES or "Recaps & thanks" },
    { id = "addon", label = L.CHR_FILTER_ADDON or "Guild Gate" },
    { id = "game",  label = L.CHR_FILTER_GAME  or "The game" },
}
Chronicle.FILTERS = FILTERS

local function D() return GW.Data end
local function now() return (GW.Time and GW.Time.Now and GW.Time.Now()) or (time and time()) or 0 end

local function clock(t)
    t = tonumber(t) or 0
    if t <= 0 then return "" end
    if GW.Time and GW.Time.LocalParts then
        local p = GW.Time.LocalParts(t)
        return string.format("%02d:%02d", p.hour or 0, p.min or 0)
    end
    if date then
        local ok, s = pcall(date, "%H:%M", t)
        if ok and type(s) == "string" then return s end
    end
    return ""
end
local function dayKey(t)
    if GW.Time and GW.Time.DayKey then return GW.Time.DayKey(t) end
    if date then local ok, s = pcall(date, "%Y-%m-%d", t); if ok then return s end end
    return tostring(math.floor((tonumber(t) or 0) / 86400))
end
local function dayLabel(t)
    t = tonumber(t) or 0
    if t <= 0 then return L.CHR_UNDATED or "Undated" end
    local k = dayKey(t)
    if k == dayKey(now()) then return L.CHR_TODAY or "Today" end
    if k == dayKey(now() - 86400) then return L.CHR_YESTERDAY or "Yesterday" end
    if GW.Time and GW.Time.LocalParts then
        local p = GW.Time.LocalParts(t)
        return string.format("%s %d, %d", GW.Time.MonthShort(p.month), p.day, p.year)
    end
    return k
end
Chronicle._DayLabel = dayLabel
local function shortDay(t)
    if not (t and GW.Time and GW.Time.LocalParts) then return "" end
    local p = GW.Time.LocalParts(t)
    return string.format("%s %d, %d", GW.Time.MonthShort(p.month), p.day, p.year)
end

-- Insert a day header before each new day (list is newest first).
function Chronicle.WithDays(entries)
    local out, last, _, e = {}, nil, nil, nil
    for _, e in ipairs(entries or {}) do
        local k = (tonumber(e.t) or 0) > 0 and dayKey(e.t) or "undated"
        if k ~= last then
            out[#out + 1] = { day = true, text = dayLabel(e.t) }
            last = k
        end
        out[#out + 1] = e
    end
    return out
end

local function sourceText(e)
    if e.source == "game" then return L.CHR_FROM_GAME or "from the game" end
    if e.kind == "recap" or e.kind == "thanks" then
        return (e.source == "local") and (L.CHR_FROM_YOU or "you wrote this") or (L.CHR_FROM_SYNC or "from a guild member")
    end
    if e.source == "sync" then return L.CHR_FROM_SYNC or "from a guild member" end
    return L.CHR_FROM_HERE or "seen here"
end

local function label(f, text, x, y, w, h, style, color)
    local l = C.Label(f, text, style or "body", color or Theme.Color.gold)
    l:SetPoint("TOPLEFT", x, -y); l:SetSize(w, h)
    if l.SetWordWrap then l:SetWordWrap(true) end
    if l.SetJustifyV then l:SetJustifyV("TOP") end
    if l.SetJustifyH then l:SetJustifyH("LEFT") end
    return l
end
local function button(f, text, x, y, w, fn)
    local b = C.Button(f, text, w, 26, fn); b:SetPoint("TOPLEFT", x, -y); return b
end

local function cut(s, n)
    s = tostring(s or "")
    if #s <= n then return s end
    local c = n
    while c > 0 do
        local b = s:byte(c + 1)
        if not b or b < 128 or b >= 192 then break end
        c = c - 1
    end
    return s:sub(1, c) .. "…"
end

-- ------------------------------------------------------------ composer

local function setMsg(ui, text)
    ui.msg = text
    if ui.composeMsg then Theme.SetText(ui.composeMsg, text or "", "help") end
end

local REASONS = {
    ["no-guild"] = "You are not in a guild right now.",
    missing = "That activity is no longer here.",
    organizer = "Only the organizer writes the recap.",
    early = "Recaps open once the activity has started.",
    text = "Write a line or two first.",
    name = "Enter the name of a guildmate.",
    self = "You can't thank yourself.",
    ["not-member"] = "That name isn't in the guild roster.",
    note = "Add a short thank-you note.",
    cap = "That's three thanks today. You can send more tomorrow.",
}

local function composerInCurrentGuild(ui)
    return ui.composeGuild and ui.composeGuild == GW.Identity.GuildKey()
end

local function canSubmitComposer(ui)
    if not ui.compose then return false end
    if composerInCurrentGuild(ui) then return true end
    Chronicle.Refresh(ui)
    return false
end

local function buildComposer(ui, f)
    local ed = CreateFrame("Frame", nil, f)
    ed:SetPoint("TOPLEFT", 0, -98)
    ed:SetSize(860, 300)
    local function fit()
        local width = f:GetWidth()
        local height = f:GetHeight()
        if width and height and width > 0 and height > 98 then
            ed:SetScale(math.min(1, width / 860, (height - 98) / 300))
        end
    end
    if f.HookScript then f:HookScript("OnSizeChanged", fit) end
    fit()
    if GW.Lita and GW.Lita.PaintInset then
        GW.Lita.PaintInset(ed)
        if GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(ed) end
    end
    ui.composer = ed
    ui.composeHead = label(ed, "", 40, 18, 760, 22, "section")
    ui.composeHelp = label(ed, "", 40, 44, 760, 20, "help")
    -- Recap: pick one of my started activities.
    ui.recapPicks = {}
    local i
    for i = 1, 2 do
        local p = C.FilterPill(ed, "", function()
            ui.recapAct = ui.recapPicks[i]._id
            local r = D().Recaps.Get(ui.recapAct)
            ui.recapEdit:SetText(r and r.text or "")
            setMsg(ui, nil)
            Chronicle.Refresh(ui)
        end)
        ui.recapPicks[i] = p
    end
    -- Thanks: who, and optionally for which activity.
    ui.toLabel = label(ed, L.CHR_TO or "To", 40, 78, 80, 22, "section")
    ui.toEdit = C.EditBox(ed, 300, 26, 48); ui.toEdit:SetPoint("TOPLEFT", 130, -74)
    ui.forLabel = label(ed, L.CHR_FOR or "For", 40, 114, 80, 22, "section")
    ui.forPicks = {}
    for i = 1, 2 do
        local p = C.FilterPill(ed, "", function()
            ui.thanksAct = ui.forPicks[i]._id
            Chronicle.Refresh(ui)
        end)
        ui.forPicks[i] = p
    end
    ui.noteLabel = label(ed, L.CHR_NOTE or "Note", 40, 154, 80, 22, "section")
    ui.recapEdit = C.EditBox(ed, 660, 26, 120); ui.recapEdit:SetPoint("TOPLEFT", 130, -150)
    ui.noteEdit = C.EditBox(ed, 560, 26, 80); ui.noteEdit:SetPoint("TOPLEFT", 130, -150)
    ui.composeMsg = label(ed, "", 40, 192, 760, 40, "help")
    ui.composeSave = button(ed, "Save recap", 470, 240, 150, function()
        if not canSubmitComposer(ui) then return end
        if ui.compose == "recap" then
            local ok, why = D().Recaps.Save(ui.recapAct, ui.recapEdit:GetText())
            if ok then Chronicle.CloseComposer(ui, L.CHR_SAVED_RECAP or "Recap saved and shared with the guild.") return end
            setMsg(ui, REASONS[why] or "Couldn't save that.")
        else
            local ok, why = D().Thanks.Send(ui.toEdit:GetText(), ui.noteEdit:GetText(), ui.thanksAct)
            if ok then Chronicle.CloseComposer(ui, L.CHR_SENT_THANKS or "Thanks shared with the guild.") return end
            setMsg(ui, REASONS[why] or "Couldn't send that.")
        end
    end)
    ui.composeRemove = button(ed, "Take down", 300, 240, 150, function()
        if ui.compose ~= "recap" or not canSubmitComposer(ui) then return end
        if ui.recapAct and D().Recaps.Remove(ui.recapAct) then
            Chronicle.CloseComposer(ui, L.CHR_REMOVED_RECAP or "Recap taken down.")
        end
    end)
    ui.composeCancel = button(ed, "Cancel", 640, 240, 150, function() Chronicle.CloseComposer(ui) end)
    ui.pickPrev = button(ed, "<", 700, 74, 40, function()
        ui.pickPage = math.max(1, (ui.pickPage or 1) - 1); Chronicle.Refresh(ui)
    end)
    ui.pickNext = button(ed, ">", 748, 74, 40, function()
        ui.pickPage = (ui.pickPage or 1) + 1; Chronicle.Refresh(ui)
    end)
    ed:Hide()
end

function Chronicle.OpenComposer(ui, kind)
    if not ui then return end
    if not ui.composer then buildComposer(ui, ui.root) end
    ui.composeGuild = GW.Identity.GuildKey()
    ui.compose = kind
    ui.pickPage = 1
    ui.msg, ui.notice = nil, nil
    if kind == "recap" then
        local list = D().Recaps.Writable()
        ui.recapAct = list[1] and list[1].id or nil
        local r = ui.recapAct and D().Recaps.Get(ui.recapAct)
        ui.recapEdit:SetText(r and r.text or "")
    else
        ui.thanksAct = nil
        ui.toEdit:SetText(""); ui.noteEdit:SetText("")
    end
    Chronicle.Refresh(ui)
end

function Chronicle.CloseComposer(ui, notice)
    ui.compose, ui.composeGuild = nil, nil
    ui.notice = notice
    Chronicle.Refresh(ui)
end

local function paintComposer(ui)
    local ed = ui.composer
    if not ed then return end
    local on = ui.compose ~= nil
    C.SetShown(ed, on)
    if not on then return end
    local recap = ui.compose == "recap"
    local i
    local function page(list, y)
        local pages = math.max(1, math.ceil(#list / 2))
        ui.pickPage = math.max(1, math.min(ui.pickPage or 1, pages))
        C.SetShown(ui.pickPrev, ui.pickPage > 1); C.SetShown(ui.pickNext, ui.pickPage < pages)
        ui.pickPrev:ClearAllPoints(); ui.pickPrev:SetPoint("TOPLEFT", 700, -y)
        ui.pickNext:ClearAllPoints(); ui.pickNext:SetPoint("TOPLEFT", 748, -y)
        return (ui.pickPage - 1) * 2
    end
    if recap then
        local list = D().Recaps.Writable()
        Theme.SetText(ui.composeHead, L.CHR_RECAP_HEAD or "Write a recap", "section")
        Theme.SetText(ui.composeHelp, L.CHR_RECAP_HELP or "For an activity you organized, once it has started. How did it go?", "help")
        local x = 40
        local first = page(list, 74)
        for i = 1, 2 do
            local p, a = ui.recapPicks[i], list[first + i]
            C.SetShown(p, a ~= nil)
            if a then
                p._id = a.id
                p:SetText(cut(a.title, 22)); p:SetSelected(a.id == ui.recapAct)
                p:ClearAllPoints(); p:SetPoint("TOPLEFT", x, -78)
                x = x + p:FittedWidth() + 8
            end
        end
        if #list == 0 then setMsg(ui, ui.msg or (L.CHR_RECAP_NONE or "Nothing to recap yet. Activities you organize appear here once they start.")) end
        local has = ui.recapAct and D().Recaps.Get(ui.recapAct)
        C.SetShown(ui.composeRemove, has and D().Recaps.CanRemove(ui.recapAct) or false)
        ui.composeSave:SetText(L.CHR_SAVE_RECAP or "Save recap")
        C.SetShown(ui.composeSave, #list > 0)
    else
        Theme.SetText(ui.composeHead, L.CHR_THANKS_HEAD or "Thank someone", "section")
        Theme.SetText(ui.composeHelp, L.CHR_THANKS_HELP or "Entirely optional. Thanks are shown in the Chronicle, never counted or ranked.", "help")
        for i = 1, 2 do C.SetShown(ui.recapPicks[i], false) end
        local acts = { { id = false, title = L.CHR_FOR_NONE or "Just because" } }
        if D().Activities and D().Activities.Query then
            local _, a
            for _, a in ipairs(D().Activities.Query({ filter = "all" })) do
                local st = tonumber(a.startAt)
                if a.state ~= "cancelled" and (not st or st <= now()) then acts[#acts + 1] = a end
            end
        end
        local x = 130
        local first = page(acts, 106)
        for i = 1, 2 do
            local p = ui.forPicks[i]
            local a = acts[first + i]
            local isNone = a and a.id == false
            C.SetShown(p, a ~= nil or isNone)
            if a or isNone then
                p._id = a and a.id or nil
                p:SetText(isNone and (L.CHR_FOR_NONE or "Just because") or cut(a.title, 20))
                p:SetSelected(p._id == ui.thanksAct)
                p:ClearAllPoints(); p:SetPoint("TOPLEFT", x, -110)
                x = x + p:FittedWidth() + 8
            end
        end
        C.SetShown(ui.composeRemove, false)
        ui.composeSave:SetText(L.CHR_SEND_THANKS or "Share thanks")
        C.SetShown(ui.composeSave, true)
        if not ui.msg then
            local left = math.max(0, D().Thanks.PER_DAY - D().Thanks.SentToday())
            Theme.SetText(ui.composeMsg, string.format(L.CHR_THANKS_LEFT or "You can share %d more today.", left), "help")
        end
    end
    C.SetShown(ui.toLabel, not recap); C.SetShown(ui.toEdit, not recap)
    C.SetShown(ui.forLabel, not recap)
    for i = 1, 2 do if recap then C.SetShown(ui.forPicks[i], false) end end
    C.SetShown(ui.recapEdit, recap); C.SetShown(ui.noteEdit, not recap)
    local noteY = recap and 114 or 154
    ui.noteLabel:ClearAllPoints(); ui.noteLabel:SetPoint("TOPLEFT", 40, -(noteY + 4))
    ui.recapEdit:ClearAllPoints(); ui.recapEdit:SetPoint("TOPLEFT", 130, -noteY)
    Theme.SetText(ui.noteLabel, recap and (L.CHR_RECAP_WORD or "Recap") or (L.CHR_NOTE or "Note"), "section")
    if ui.msg then Theme.SetText(ui.composeMsg, ui.msg, "help") elseif recap then Theme.SetText(ui.composeMsg, "", "help") end
end

-- Read a full entry without changing the compact list or its saved record.
function Chronicle.ShowEntry(ui, text)
    if not ui.entryCover then
        local cover = CreateFrame("Frame", nil, ui.root)
        cover:SetAllPoints(); cover:SetFrameStrata("DIALOG"); cover:EnableMouse(true)
        local panel = CreateFrame("Frame", nil, cover)
        panel:SetSize(760, 300); panel:SetPoint("CENTER", cover, "CENTER", 0, 0)
        if GW.Lita and GW.Lita.PaintInset then
            GW.Lita.PaintInset(panel)
            if GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(panel) end
        end
        label(panel, (GW.L.UI_F5D624EC749E or "Chronicle entry"), 28, 16, 700, 26, "section")
        local body = C.EditBox(panel, 704, 196)
        body:SetPoint("TOPLEFT", 28, -52); body:SetMultiLine(true)
        body:GetEditBox():HookScript("OnTextChanged", function()
            if not ui.entrySetting and body:GetText() ~= ui.entryText then
                ui.entrySetting = true; body:SetText(ui.entryText or ""); ui.entrySetting = false
            end
        end)
        button(panel, "Close", 620, 258, 112, function() cover:Hide() end)
        ui.entryCover, ui.entryBody = cover, body
    end
    ui.entryGuild = ui.entriesGuild
    ui.entryText = text or ""; ui.entrySetting = true
    ui.entryBody:SetText(ui.entryText); ui.entrySetting = false
    ui.entryCover:Show()
end

-- ------------------------------------------------------------- page

local function currentRowEntry(row)
    if row._data and row.entryGuild and row.entryGuild == GW.Identity.GuildKey() then
        return row._data
    end
end

function Chronicle.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f }

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(18, 18)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("nav_chronicle")) end
    ico:SetPoint("TOPLEFT", 4, -8)
    ui.title = C.Label(f, L.NAV_CHRONICLE or "Chronicle", "section", Theme.Color.gold)
    ui.title:SetPoint("LEFT", ico, "RIGHT", 6, 0)

    ui.blurb = label(f, (GW.L.UI_FCF2C74FAF57 or "Guild news, activity recaps, and thanks from guildmates."), 8, 34, 850, 22, "help")
    if ui.blurb.SetWordWrap then ui.blurb:SetWordWrap(false) end

    ui.filterId = "all"
    ui.pills = {}
    local pi
    for pi = 1, #FILTERS do
        local spec = FILTERS[pi]
        local pill = C.FilterPill(f, spec.label, function()
            ui.filterId = spec.id
            local j
            for j = 1, #ui.pills do ui.pills[j]:SetSelected(ui.pills[j]._id == spec.id) end
            Chronicle.Refresh(ui)
        end)
        pill._id = spec.id
        pill:SetSelected(spec.id == "all")
        ui.pills[#ui.pills + 1] = pill
    end
    Chronicle.LayoutPills(ui)

    ui.recapBtn = C.Button(f, L.CHR_WRITE_RECAP or "Write a recap", 150, 26,
        function() Chronicle.OpenComposer(ui, "recap") end, "purple")
    ui.thanksBtn = C.Button(f, L.CHR_THANK or "Thank someone", 150, 26,
        function() Chronicle.OpenComposer(ui, "thanks") end, "purple")
    ui.thanksBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -6)
    ui.recapBtn:SetPoint("RIGHT", ui.thanksBtn, "LEFT", -8, 0)

    local listH = 360
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    if R and R.host then listH = math.max(140, (R.host.h or 400) - 131) end
    ui.list = C.VirtualList(f, (R and R.host and R.host.w) or 800, listH, 77, function(row, e, index)
        if not row._built then
            row._built = true
            row.timeline = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-5))
            Theme.SetColorTexture(row.timeline, LINE, 0.72)
            row.timeline:SetPoint("TOPLEFT", 14, 0)
            row.timeline:SetPoint("BOTTOMLEFT", 14, 0)
            row.timeline:SetWidth(1)

            row.band = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-6))
            row.band:SetTexture(Theme.Media("sanctum_panel_fill"))
            row.band:SetPoint("TOPLEFT", 24, -4)
            row.band:SetPoint("BOTTOMRIGHT", -4, 4)
            row.trim = Theme.GiltRule(row, 4, "ARTWORK", 1)
            row.trim:SetPoint("BOTTOMLEFT", 22, 3)
            row.trim:SetPoint("BOTTOMRIGHT", -4, 3)

            row.dateMark = row:CreateTexture(nil, "ARTWORK")
            row.dateMark:SetTexture(Theme.Icon("tip_gem"))
            row.dateMark:SetPoint("LEFT", 7, 0)
            row.dateMark:SetSize(15, 15)
            row.day = C.Label(row, "", "label", Theme.Color.gold)
            row.day:SetPoint("TOPLEFT", 34, -16)
            row.day:SetSize(74, 42)
            row.day:SetJustifyH("CENTER")
            row.day:SetJustifyV("MIDDLE")
            row.day:SetWordWrap(true)

            row.badge = row:CreateTexture(nil, "ARTWORK")
            row.badge:SetPoint("TOPLEFT", 114, -17)
            row.badge:SetSize(26, 26)
            row.kind = C.Label(row, "", "label", Theme.Color.gold)
            row.kind:SetPoint("TOPLEFT", 150, -9)
            if row.kind.SetWordWrap then row.kind:SetWordWrap(false) end
            if row.kind.SetMaxLines then pcall(row.kind.SetMaxLines, row.kind, 1) end
            row.when = C.Label(row, "", "help", Theme.Color.gold)
            row.when:SetPoint("BOTTOMLEFT", 150, 7)
            if row.when.SetWordWrap then row.when:SetWordWrap(false) end
            if row.when.SetMaxLines then pcall(row.when.SetMaxLines, row.when, 1) end

            row.image = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-3))
            row.image:SetPoint("TOPRIGHT", -6, -5)
            row.image:SetPoint("BOTTOMRIGHT", -6, 5)
            row.image:SetWidth(125)
            row.image:SetAlpha(0.69)
            row.shade = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-2))
            row.shade:SetPoint("TOPLEFT", row.image, "TOPLEFT")
            row.shade:SetPoint("BOTTOMLEFT", row.image, "BOTTOMLEFT")
            row.shade:SetWidth(52)
            row.shade:SetTexture(Theme.Media("fade"))
            row.shade:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)

            row.text = C.Label(row, "", "body", Theme.Color.white)
            row.text:SetPoint("TOPLEFT", row.kind, "BOTTOMLEFT", 0, -2)
            if row.text.SetWordWrap then row.text:SetWordWrap(true) end
            if row.text.SetMaxLines then pcall(row.text.SetMaxLines, row.text, 2) end
            if row.text.SetHeight then row.text:SetHeight(31) end
            if row.text.SetJustifyV then row.text:SetJustifyV("TOP") end
            row.act = C.Button(row, L.CHR_TAKE_BACK or "Take back", 120, 22, function()
                local h = currentRowEntry(row)
                if not h then return end
                if h.thanks then D().Thanks.Withdraw(h.thanks)
                elseif h.recap then D().Recaps.Remove(h.recap) end
            end)
            row.act:SetPoint("BOTTOMRIGHT", -8, 7)
            row:SetScript("OnClick", function()
                if currentRowEntry(row) and row._fullText then Chronicle.ShowEntry(ui, row._fullText) end
            end)
            C.SetTooltip(row, (GW.L.UI_4E0189273ED5 or "Click to read the complete entry."))
        end
        row.entryGuild = ui.entriesGuild
        -- Mark the first entry of each local day in the filtered timeline.
        -- Keep dates readable when scrolling into the middle of a day.
        local previous = ui.entries and ui.entries[index - 1]
        local t, prior = tonumber(e.t) or 0, previous and tonumber(previous.t) or 0
        local startsDay = not previous or (t > 0) ~= (prior > 0)
            or (t > 0 and dayKey(t) ~= dayKey(prior))
        C.SetShown(row.dateMark, startsDay)
        Theme.SetText(row.day, dayLabel(t), "label")
        row.badge:SetTexture(Theme.Icon(entryIcon(e.kind)))
        Theme.SetText(row.kind, KIND_LABEL[e.kind] or e.kind or "", "label")
        Theme.SetText(row.when, clock(e.t) .. "  ·  " .. sourceText(e), "help")
        local body = e.text or ""
        if e.kind ~= "thanks" and e.author and e.author ~= "" and not (body:find(e.author, 1, true)) then
            body = e.author .. " — " .. body
        end
        local can = (e.thanks and D().Thanks.CanWithdraw(e.thanks)) or (e.recap and D().Recaps.CanRemove(e.recap)) or false
        C.SetShown(row.act, can)
        if can then
            local mine = GW.Compat and GW.Compat.NamesEqual and GW.Compat.NamesEqual(e.author, GW.Compat.GetPlayerName())
            row.act:SetText((e.thanks and mine) and (L.CHR_TAKE_BACK or "Take back") or (L.CHR_TAKE_DOWN or "Take down"))
        end

        local image = e.kind == "thanks" and "approved_chronicle_thanks"
            or e.kind == "recap" and "approved_chronicle_recap"
            or (e.kind == "guild-event" or e.kind == "trophy") and "approved_chronicle_guild"
        local showImage = image and not can and row:GetWidth() >= 530
        C.SetShown(row.image, showImage)
        C.SetShown(row.shade, showImage)
        if showImage then row.image:SetTexture(Theme.Media(image)) end
        local right = showImage and -138 or can and -140 or -12
        row.kind:SetWidth(math.max(120, row:GetWidth() - 150 + right))
        row.text:SetWidth(row.kind:GetWidth())
        row.when:SetWidth(row.kind:GetWidth())
        row._fullText = GW.Story.Show(body)
        Theme.SetText(row.text, row._fullText, "body")
    end)
    ui.list:SetPoint("TOPLEFT", 4, -91)
    ui.list:SetPoint("BOTTOMRIGHT", -4, 40)

    ui.empty = C.EmptyState(ui.list, L.NAV_CHRONICLE or "Chronicle", L.CHR_EMPTY or "Nothing has been recorded yet. Posted activities and requests will appear here.")
    ui.empty:SetPoint("LEFT", ui.list, "LEFT", 24, 20)
    ui.empty:SetPoint("RIGHT", ui.list, "RIGHT", -24, 20)
    ui.empty:SetHeight(80)
    if ui.empty.SetFrameLevel and ui.list.GetFrameLevel then
        pcall(ui.empty.SetFrameLevel, ui.empty, (ui.list:GetFrameLevel() or 1) + 4)
    end

    -- An honest footer: since when, and what the game can't show.
    ui.footer = C.Label(f, "", "help", Theme.Color.gold)
    ui.footer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 10)
    if ui.footer.SetWidth then ui.footer:SetWidth(math.max(180, (R and R.host and R.host.w or 800) - 170)) end
    if ui.footer.SetWordWrap then ui.footer:SetWordWrap(false) end
    ui.hideThanks = C.Button(f, (GW.L.UI_F6268638DC9E or "Hide thanks"), 150, 24, function()
        local hidden = GW.Storage.Get("hideThanks", false) and true or false
        GW.Storage.Set("hideThanks", not hidden)
        Chronicle.Refresh(ui)
    end)
    ui.hideThanks:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 6)

    local function fit()
        local width, height = f:GetWidth(), f:GetHeight()
        if not width or width <= 20 or not height or height <= 150 then return end
        ui.blurb:SetWidth(width - 16)
        ui.footer:SetWidth(math.max(180, width - 170))
        if ui.list.SetInnerSize then ui.list:SetInnerSize(width - 8, height - 131) end
    end
    if f.HookScript then f:HookScript("OnSizeChanged", fit) end
    fit()

    f.ui = ui
    return f
end

-- Pills fitted to their text at the current text scale; they stop
-- before the two buttons on the right.
function Chronicle.LayoutPills(ui)
    local x, gap, i = 8, 6, nil
    for i = 1, #ui.pills do
        local p = ui.pills[i]
        p:SetText(FILTERS[i].label)
        p:ClearAllPoints(); p:SetPoint("TOPLEFT", ui.root, "TOPLEFT", x, -60)
        p._x = x
        x = x + p:FittedWidth() + gap
    end
    ui.pillRight = x - gap
    ui.pillScale = Theme.GetTextScale and Theme.GetTextScale() or 1
end

function Chronicle.Refresh(ui)
    if not ui then return end
    if ui.compose and not composerInCurrentGuild(ui) then
        ui.compose, ui.composeGuild, ui.recapAct, ui.thanksAct = nil, nil, nil, nil
        ui.recapEdit:SetText("")
        ui.toEdit:SetText("")
        ui.noteEdit:SetText("")
        ui.notice = L.CHR_DRAFT_GUILD_CHANGED
    end
    if Theme.GetTextScale and ui.pillScale ~= Theme.GetTextScale() then Chronicle.LayoutPills(ui) end
    -- Ask the client for a fresh log; ingest whatever is already cached.
    if GW.Compat and GW.Compat.RequestGuildEventLog then
        pcall(GW.Compat.RequestGuildEventLog)
    end
    if D() and D().Chronicle and D().Chronicle.IngestNative then
        pcall(D().Chronicle.IngestNative)
    end
    local guild = GW.Identity.GuildKey()
    if ui.entryGuild and ui.entryGuild ~= guild then
        ui.entryCover:Hide()
        ui.entryGuild, ui.entryText = nil, ""
        ui.entryBody:SetText("")
    end
    local filter = ui.filterId or "all"
    local entries = {}
    if D() and D().Recaps and D().Recaps.History then
        entries = D().Recaps.History(filter, 100) or {}
    elseif D() and D().Chronicle then
        entries = D().Chronicle.Query({ limit = 100, source = (filter == "game" or filter == "addon") and filter or nil }) or {}
    end
    local composing = ui.compose ~= nil
    local has = #entries > 0
    C.SetShown(ui.list, not composing)
    C.SetShown(ui.empty, (not has) and not composing)
    if not has then
        local empty = L.CHR_EMPTY or "Nothing has been recorded yet. Posted activities and requests will appear here."
        if filter == "game" then
            empty = L.CHR_EMPTY_GAME or "The game has not given any guild news, or this client cannot read it."
        elseif filter == "notes" then
            empty = L.CHR_EMPTY_NOTES or "No recaps or thanks yet. Organizers can write a recap once a run starts."
        end
        if ui.empty.SetMessage then ui.empty:SetMessage(L.NAV_CHRONICLE or "Chronicle", empty)
        else Theme.SetText(ui.empty, empty, "body") end
    end
    if ui.list and ui.list.SetData then
        ui.entries, ui.entriesGuild = entries, guild
        ui.list:SetData(entries)
    end
    paintComposer(ui)
    C.SetShown(ui.recapBtn, not composing); C.SetShown(ui.thanksBtn, not composing)
    local i
    for i = 1, #ui.pills do C.SetShown(ui.pills[i], not composing) end
    local hidden = GW.Storage and GW.Storage.Get and GW.Storage.Get("hideThanks", false)
    ui.hideThanks:SetText(hidden and (L.CHR_SHOW_THANKS or "Show thanks") or (L.CHR_HIDE_THANKS or "Hide thanks"))
    C.SetShown(ui.hideThanks, not composing)
    local since = D().Recaps and D().Recaps.SeenSince and D().Recaps.SeenSince()
    local foot
    if ui.notice and not composing then
        foot = ui.notice
    elseif since then
        foot = string.format(L.CHR_SINCE or "Seen by Guild Gate since %s. Game news shows only what the client gives.", shortDay(since))
    else
        foot = L.CHR_SINCE_NONE or "Guild Gate keeps only what it sees from now on. Nothing is guessed."
    end
    Theme.SetText(ui.footer, foot, "help")
end
