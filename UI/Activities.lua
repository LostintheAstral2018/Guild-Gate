-- Guild Gate — Activities: filter pills, horizontal picture
-- cards, New Activity (officers), Sign Up / Withdraw, and a sync
-- status line. Data comes from GW.Data.Activities (local + guild sync).
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local editorText = L.ActivityEditor
local Activities = {}
GW.Activities = Activities

local FILTERS = {
    { id = "all",    label = L.FILTER_ALL    or "All"    },
    { id = "events", label = L.FILTER_EVENTS or "Events" },
    { id = "runs",   label = L.FILTER_RUNS   or "Runs"   },
    { id = "social", label = L.FILTER_SOCIAL or "Social" },
    { id = "mine",   label = (GW.L.UI_FB40E804EC10 or "My upcoming") },
}

local KIND_LABEL = {
    events = L.FILTER_EVENTS or "Events",
    runs   = L.FILTER_RUNS or "Runs",
    social = L.FILTER_SOCIAL or "Social",
}

local function reasonText(why)
    local map = {
        denied = L.ACT_DENIED or "You need officer permission to post an activity.",
        ["no-guild"] = L.STATUS_NO_GUILD or "You are not in a guild.",
        title = L.ACT_NEED_TITLE or "Please give the activity a title.",
        full = L.ACT_FULL or "That activity is full.",
        cancelled = L.ACT_CANCELLED or "That activity was cancelled.",
        organizer = L.ACT_ORGANIZER_STAYS or "The organizer stays signed up. Cancel the activity instead.",
        missing = L.ACT_MISSING or "That activity is no longer available.",
        changed = L.ACT_SIGNUP_CHANGED or "This activity changed. Check its details and sign up again.",
        ["approval-sharing"] = "Guild sharing is unavailable. Try again when sharing is available.",
        ["approval-full"] = "The approval queue is full.",
        already = "",
        officer = L.RULE_TPL_OFFICERS or "Your officers have set templates to officers only.",
    }
    local Ru = GW.Data and GW.Data.GuildRules
    if why == "denied" and Ru and Ru.Get and Ru.Get().post == "officers" then
        return L.RULE_POST_OFFICERS or "Your officers have set posting to officers only."
    end
    return map[why or ""] or (L.ACT_FAILED or "The game did not accept that.")
end

local function playFeedback()
    if GW.Compat and GW.Compat.PlayUISound then
        GW.Compat.PlayUISound()
    end
end

local function showEditor(ui)
    ui.edGuildKey = GW.Identity.GuildKey()
    if ui.editor then
        C.SetShown(ui.editor, true)
        if ui.editor.Raise then pcall(ui.editor.Raise, ui.editor) end
        if ui.edTitle and ui.edTitle.SetFocus then ui.edTitle:SetFocus() end
        return
    end
    -- 0.1.0-alpha.35: parented to the page host (not this page) so the
    -- Calendar board can open it too.
    local parent = (ui.root.GetParent and ui.root:GetParent()) or ui.root
    local ed = CreateFrame("Frame", nil, parent)
    ed:SetFrameStrata("FULLSCREEN_DIALOG")
    if ed.SetFrameLevel then pcall(ed.SetFrameLevel, ed, 80) end
    ed:SetSize(760, 500)
    ed:SetPoint("CENTER", parent, "CENTER", 0, 8)
    if GW.Lita and GW.Lita.PaintInset then
        -- Paint on the dialog itself: a child inset frame sits one
        -- level above and would cover the dialog's own labels.
        GW.Lita.PaintInset(ed)
    elseif Theme.ApplyDialogBackdrop then
        Theme.ApplyDialogBackdrop(ed)
    else
        local bg = ed:CreateTexture(nil, "BACKGROUND")
        Theme.SetColorTexture(bg, Theme.Color.black, 1)
        bg:SetAllPoints()
        if Theme.GoldBevel then Theme.GoldBevel(ed) end
    end
    ui.editor = ed
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(ed, 20) end

    -- Everything on the editor sits on a content layer above the inset
    -- art, so the inset never covers the field labels.
    local edc = CreateFrame("Frame", nil, ed)
    edc:SetAllPoints(ed)
    if edc.SetFrameLevel and ed.GetFrameLevel then edc:SetFrameLevel((ed:GetFrameLevel() or 0) + 4) end
    ui.editorContent = edc

    local title = C.Label(edc, L.BTN_NEW_ACTIVITY or "New Activity", "title", Theme.Color.goldBright)
    title:SetPoint("TOPLEFT", 58, -16)
    if edc.CreateTexture and Theme.Icon then
        local headingIcon = edc:CreateTexture(nil, "ARTWORK")
        headingIcon:SetPoint("RIGHT", title, "LEFT", -7, 0)
        headingIcon:SetSize(22, 22)
        headingIcon:SetTexture(Theme.Icon("card_quill"))
    end
    ui.edHeading = title
    local rule
    if GW.Lita and GW.Lita.GoldDivider then
        rule = GW.Lita.GoldDivider(edc, 6)
    else
        rule = edc:CreateTexture(nil, "ARTWORK")
        if Theme.SetColorTexture then Theme.SetColorTexture(rule, Theme.Color.gold, 0.9) end
        rule:SetHeight(6)
    end
    rule:SetPoint("TOPLEFT", 24, -40)
    rule:SetPoint("TOPRIGHT", -24, -40)

    -- Each field owns its label, which sits above its own box and
    -- is clipped to the column width so labels never collide.
    local function fieldAt(label, x, y, w, h, maxLetters, labelH)
        labelH = labelH or 16
        local cap = C.Label(edc, label, "help", Theme.Color.gold)
        cap:SetPoint("TOPLEFT", x, y)
        if cap.SetWidth then cap:SetWidth(w) end
        if cap.SetHeight then cap:SetHeight(labelH) end
        if cap.SetWordWrap then cap:SetWordWrap(true) end
        if cap.SetMaxLines then pcall(cap.SetMaxLines, cap, 2) end
        if cap.SetJustifyH then cap:SetJustifyH("LEFT") end
        if cap.SetJustifyV then cap:SetJustifyV("BOTTOM") end
        local box = C.EditBox(edc, w, h or 24, maxLetters or 60)
        box:SetPoint("TOPLEFT", x, y - labelH)
        return box, cap
    end
    local innerW = 712
    ui.edTemplate = C.Button(edc, L.TPL_CHOOSE or "Choose template", 160, 24, function()
        if GW.TemplatePicker then
            GW.TemplatePicker.Show(function(t) Activities.ApplyTemplate(ui, t) end)
        end
    end, "blue")
    ui.edTemplate:SetPoint("TOPLEFT", 24, -50)
    ui.edTemplateLine = C.Label(edc, L.TPL_BLANK or "Start from a ready-made activity, or fill this in yourself.", "help", Theme.Color.gold)
    ui.edTemplateLine:SetPoint("TOPLEFT", 196, -56)
    ui.edTemplateLine:SetWidth(540)
    if ui.edTemplateLine.SetMaxLines then ui.edTemplateLine:SetMaxLines(1) end
    ui.edTitle = fieldAt(L.ACT_FIELD_TITLE or "Title", 24, -84, innerW, 24, 60, 16)

    local kindCap = C.Label(edc, L.ACT_FIELD_KIND or "Type", "help", Theme.Color.gold)
    kindCap:SetPoint("TOPLEFT", 24, -136)
    ui.edKind = "events"
    ui.edKindPills = {}
    local kinds = {
        { id = "events", label = KIND_LABEL.events },
        { id = "runs",   label = KIND_LABEL.runs },
        { id = "social", label = KIND_LABEL.social },
    }
    local ki, prev
    for ki = 1, #kinds do
        local spec = kinds[ki]
        local pill = C.FilterPill(edc, spec.label, function()
            ui.edKind = spec.id
            local j
            for j = 1, #ui.edKindPills do
                ui.edKindPills[j]:SetSelected(ui.edKindPills[j]._id == spec.id)
            end
        end)
        pill._id = spec.id
        if pill.SetHeight then pill:SetHeight(22) end
        if not prev then
            pill:SetPoint("TOPLEFT", 24, -154)
        else
            pill:SetPoint("LEFT", prev, "RIGHT", 8, 0)
        end
        pill:SetSelected(spec.id == "events")
        ui.edKindPills[#ui.edKindPills + 1] = pill
        prev = pill
    end

    -- Three even columns, each with its own label above its own box:
    -- Date, Time, Capacity. Boxes share one y so nothing overlaps.
    -- Date and Time are joined into the existing `when` string on Post.
    local gap = 14
    local colW = math.floor((innerW - gap * 2) / 3)
    local x1, x2, x3 = 24, 24 + colW + gap, 24 + (colW + gap) * 2
    local rowY, rowLabelH = -190, 16
    ui.edDate = fieldAt(L.ACT_FIELD_DATE2 or L.ACT_FIELD_DATE or "Date", x1, rowY, colW, 24, 40, rowLabelH)
    ui.edTime = fieldAt(L.ACT_FIELD_TIME2 or L.ACT_FIELD_TIME or "Time", x2, rowY, colW, 24, 20, rowLabelH)
    ui.edCap = fieldAt(L.ACT_FIELD_CAP or "Capacity (0 = no limit)", x3, rowY, colW, 24, 4, rowLabelH)
    -- Group size, levels and role targets.
    ui.edSize = C.Dropdown(edc, 124, function()
        return { { id = 0, label = L.TPL_SIZE_AUTO or "Auto" },
            { id = 5, label = "5" }, { id = 10, label = "10" }, { id = 15, label = "15" },
            { id = 20, label = "20" }, { id = 25, label = "25" }, { id = 40, label = "40" } }
    end, function(v) ui.edSizeValue = tonumber(v) end)
    ui.edSize:SetPoint("TOPLEFT", 24, -264)
    local sizeCap = C.Label(edc, L.TPL_SIZE or "Group size", "help", Theme.Color.gold)
    sizeCap:SetPoint("TOPLEFT", 24, -248)
    ui.edMin = fieldAt(L.TPL_LEVEL_MIN or "Min level", 166, -248, 76, 24, 2, 16)
    ui.edMax = fieldAt(L.TPL_LEVEL_MAX or "Max level", 256, -248, 76, 24, 2, 16)
    ui.edTanks = fieldAt(L.ROLE_TANK or "Tank", 370, -248, 108, 24, 2, 16)
    ui.edHeals = fieldAt(L.ROLE_HEALER or "Healer", 492, -248, 108, 24, 2, 16)
    ui.edDps = fieldAt(L.ROLE_DAMAGE or "Damage", 614, -248, 122, 24, 2, 16)
    ui.edWeekly = C.Check(edc, L.ACT_WEEKLY or "Repeat every week", function(on) ui.edRecur = on and "weekly" or nil end)
    ui.edWeekly:SetPoint("TOPLEFT", 332, -150)
    ui.edWeekly:SetWidth(390)
    C.SetTooltip(ui.edWeekly, L.ACT_WEEKLY_TIP or "After this run is over, post next week's copy when you log in or open Activities. Sign-ups start fresh. Same realm time each week.")
    ui.edApproval = C.Check(edc, editorText.approval, function(on) ui.edApprovalValue = on end)
    ui.edApproval:SetPoint("TOPLEFT", 24, -356)
    ui.edApproval:SetWidth(264)
    C.SetTooltip(ui.edApproval, editorText.approvalHelp)
    ui.edWhere = fieldAt(L.ACT_FIELD_WHERE or "Where", 24, -306, 260, 24, 40, 16)
    ui.edDesc = fieldAt(L.ACT_FIELD_DESC or "Description", 306, -306, 430, 76, 180, 16)
    if ui.edDesc.SetMultiLine then ui.edDesc:SetMultiLine(true) end
    C.EditBoxTabs({ ui.edTitle, ui.edDate, ui.edTime, ui.edCap, ui.edMin,
        ui.edMax, ui.edTanks, ui.edHeals, ui.edDps, ui.edWhere, ui.edDesc })
    C.SetTooltip(ui.edTitle, editorText.textFieldKeys)
    ui.edSpoilerHint = C.Label(edc, L.STORY_HINT or "Story spoiler? Put it inside [spoiler] ... [/spoiler].", "help", Theme.Color.gold)
    ui.edSpoilerHint:SetPoint("TOPLEFT", 306, -404)
    if ui.edSpoilerHint.SetWidth then ui.edSpoilerHint:SetWidth(430) end
    if ui.edSpoilerHint.SetWordWrap then ui.edSpoilerHint:SetWordWrap(false) end

    ui.edErr = C.Label(edc, "", "help", Theme.Color.crimsonBright or Theme.Color.gold)
    ui.edErr:SetPoint("TOPLEFT", 24, -386)
    if ui.edErr.SetWidth then ui.edErr:SetWidth(260) end
    if ui.edErr.SetMaxLines then ui.edErr:SetMaxLines(2) end

    -- 0.1.0-alpha.35: live read-back of the Date and Time boxes, so the
    -- poster sees exactly when it lands on the calendar (their time).
    ui.edWhenHint = C.Label(edc, "", "help", Theme.Color.gold)
    ui.edWhenHint:SetPoint("TOPLEFT", 24, -432)
    if ui.edWhenHint.SetWidth then ui.edWhenHint:SetWidth(712) end
    if ui.edWhenHint.SetWordWrap then ui.edWhenHint:SetWordWrap(false) end
    if ui.edWhenHint.SetMaxLines then pcall(ui.edWhenHint.SetMaxLines, ui.edWhenHint, 1) end
    ui.UpdateWhenHint = function() Activities.UpdateWhenHint(ui) end
    local function hook(box)
        local eb = box and box.GetEditBox and box:GetEditBox()
        if eb and eb.HookScript then
            pcall(eb.HookScript, eb, "OnTextChanged", function() Activities.UpdateWhenHint(ui) end)
        end
    end
    hook(ui.edDate)
    hook(ui.edTime)

    local function closeEd()
        C.SetShown(ed, false)
    end
    ui.edSave = C.Button(edc, L.ACT_POST or "Post", 110, 26, function()
        if not ui.edGuildKey or ui.edGuildKey ~= GW.Identity.GuildKey() then
            Theme.SetText(ui.edErr, editorText.wrongGuild, "help")
            return
        end
        local fields = Activities.EditorFields(ui)
        if fields.recur == "weekly" and not fields.startAt then
            Theme.SetText(ui.edErr, L.ACT_WEEKLY_NEEDS_TIME or "Weekly activities need a clear day and time.", "help")
            return
        end
        if ui.edId and not fields.startAt and ui.edTime:GetText():find("%S") then
            local scheduled = GW.Data.Activities.Get(ui.edId)
            if scheduled and scheduled.startAt then
                ui._whenHint = L.ACT_EDIT_INVALID_SCHEDULE or "Enter a valid date and time, or clear Time to leave this activity unscheduled."
                Theme.SetText(ui.edWhenHint, ui._whenHint, "help")
                return
            end
        end
        local act, err
        if ui.edId then act, err = GW.Data.Activities.Update(ui.edId, fields)
        else act, err = GW.Data.Activities.Create(fields) end
        if not act then
            Theme.SetText(ui.edErr, reasonText(err), "help")
            return
        end
        Theme.SetText(ui.edErr, "", "help")
        closeEd()
        Activities.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end, "purple")
    ui.edSave:SetPoint("BOTTOMRIGHT", -24, 20)
    ui.edSaveTemplate = C.Button(edc, L.TPL_SAVE or "Save as template", 168, 26, function()
        local f = Activities.EditorFields(ui)
        local t, why = GW.Data.Templates.Save(f)
        if t then
            Theme.SetText(ui.edErr, L.TPL_SAVED or "Template saved.", "help")
        else
            Theme.SetText(ui.edErr, reasonText(why), "help")
        end
    end, "blue")
    ui.edSaveTemplate:SetPoint("BOTTOMLEFT", 24, 20)
    ui.edCancel = C.Button(edc, L.CANCEL or "Cancel", 110, 26, closeEd)
    ui.edCancel:SetPoint("RIGHT", ui.edSave, "LEFT", -10, 0)
    C.SetShown(ed, true)
    if ui.edTitle.SetFocus then ui.edTitle:SetFocus() end
end

-- Fields in the editor (also used by Save as template).
function Activities.EditorFields(ui)
    local function txt(k) return ui[k] and ui[k]:GetText() or "" end
    local d, tm = txt("edDate"), txt("edTime")
    local e = Activities.ParseEditorTime(ui)
    local when = (d ~= "" and tm ~= "") and (d .. "  " .. tm) or (d ~= "" and d or tm)
    if e then when = GW.Time.Format(e) .. " " .. GW.Time.ZoneLabel(e) end
    return {
        title = txt("edTitle"), kind = ui.edKind or "events", when = when,
        where = txt("edWhere"), description = txt("edDesc"), capacity = tonumber(txt("edCap")) or 0,
        startAt = e or false,
        size = ui.edSizeValue or false,
        levelMin = tonumber(txt("edMin")) or false,
        levelMax = tonumber(txt("edMax")) or false,
        needs = { tank = tonumber(txt("edTanks")) or 0, healer = tonumber(txt("edHeals")) or 0, damage = tonumber(txt("edDps")) or 0 },
        recur = ui.edRecur or false, template = ui.edTemplateId, approvalRequired = ui.edApprovalValue == true,
    }
end

function Activities.FillEditor(ui, fields)
    fields = fields or {}
    ui.edTitle:SetText(fields.title or "")
    ui.edWhere:SetText(fields.where or "")
    ui.edDesc:SetText(fields.description or fields.note or "")
    ui.edCap:SetText(tostring(tonumber(fields.capacity) or tonumber(fields.size) or 0))
    ui.edSizeValue = GW.Data.Activities.CleanSize(fields.size)
    if ui.edSize.SetSelected then ui.edSize:SetSelected(ui.edSizeValue or 0) end
    ui.edMin:SetText(fields.levelMin and tostring(fields.levelMin) or "")
    ui.edMax:SetText(fields.levelMax and tostring(fields.levelMax) or "")
    local needs = fields.needs or {}
    ui.edTanks:SetText(needs.tank and tostring(needs.tank) or "")
    ui.edHeals:SetText(needs.healer and tostring(needs.healer) or "")
    ui.edDps:SetText(needs.damage and tostring(needs.damage) or "")
    ui.edRecur = (fields.recur == "weekly") and "weekly" or nil
    ui.edWeekly:SetChecked(ui.edRecur ~= nil)
    ui.edApprovalValue = fields.approvalRequired == true
    ui.edApproval:SetChecked(ui.edApprovalValue)
    C.SetShown(ui.edApproval, ui.edId == nil)
    ui.edKind = fields.kind or "events"
    for _, pill in ipairs(ui.edKindPills or {}) do pill:SetSelected(pill._id == ui.edKind) end
    ui.edTemplateId = fields.template
    if fields.startAt and GW.Time then
        local p = GW.Time.LocalParts(fields.startAt)
        ui.edDate:SetText(string.format("%d-%02d-%02d", p.year, p.month, p.day))
        ui.edTime:SetText(string.format("%02d:%02d", p.hour, p.min))
    elseif fields.when ~= nil then
        ui.edDate:SetText(fields.when)
        ui.edTime:SetText("")
    end
    Activities.UpdateWhenHint(ui)
end

function Activities.ApplyTemplate(ui, t)
    if not (ui and t) then return end
    local f = { title = t.title, kind = t.kind, where = t.where, description = t.note, capacity = t.size or 0,
        size = t.size, levelMin = t.levelMin, levelMax = t.levelMax, needs = t.needs, template = t.id,
        approvalRequired = ui.edApprovalValue }
    Activities.FillEditor(ui, f)
    local line = (t.title or "") .. "  ·  " .. GW.Data.Templates.Summary(t)
    Theme.SetText(ui.edTemplateLine, line, "help")
end

function Activities.ParseEditorTime(ui)
    if not (GW.Time and GW.Time.Parse and ui and ui.edDate and ui.edTime) then return nil, "empty" end
    return GW.Time.Parse(ui.edDate:GetText() or "", ui.edTime:GetText() or "")
end

local HINT = {
    empty = "ACT_WHEN_EMPTY", ["no-date"] = "ACT_WHEN_NODATE", ["no-time"] = "ACT_WHEN_NOTIME",
    date = "ACT_WHEN_BADDATE", time = "ACT_WHEN_BADTIME", range = "ACT_WHEN_BADDATE",
}

function Activities.UpdateWhenHint(ui)
    if not (ui and ui.edWhenHint) then return end
    local e, why = Activities.ParseEditorTime(ui)
    local txt
    if e then
        txt = string.format(L.ACT_WHEN_OK or "On the calendar: %s (your time).", GW.Time.Format(e))
        Theme.SetTextColor(ui.edWhenHint, Theme.Color.onlineBright or Theme.Color.gold)
    else
        txt = L[HINT[why or "empty"] or "ACT_WHEN_EMPTY"] or ""
        Theme.SetTextColor(ui.edWhenHint, Theme.Color.gold)
    end
    Theme.SetText(ui.edWhenHint, txt, "help")
    ui._whenHint = txt
end

-- Open the New Activity editor from anywhere (the Calendar board).
-- prefill.date fills the Date box. Returns false when not allowed.
function Activities.OpenNew(prefill)
    local page = GW.Shell and GW.Shell.GetPage and GW.Shell.GetPage("activities")
    local ui = page and page.ui
    if not (ui and ui.newBtn) then return false end
    if not (GW.Data and GW.Data.Activities and GW.Data.Activities.CanCreate and GW.Data.Activities.CanCreate()) then
        if GW.Print then GW.Print(reasonText("denied")) end
        return false
    end
    showEditor(ui)
    ui.edId = nil
    ui.edDate:SetText("")
    ui.edTime:SetText("")
    Activities.FillEditor(ui, {})
    Theme.SetText(ui.edErr, "", "help")
    Theme.SetText(ui.edHeading, L.BTN_NEW_ACTIVITY or "New Activity", "title")
    ui.edSave:SetLabel(L.ACT_POST or "Post")
    Theme.SetText(ui.edTemplateLine, L.TPL_BLANK or "Start from a ready-made activity, or fill this in yourself.", "help")
    if prefill and prefill.date and ui.edDate then ui.edDate:SetText(prefill.date) end
    Activities.UpdateWhenHint(ui)
    return ui.editor ~= nil
end

function Activities.OpenEdit(act)
    if not (act and GW.Data.Activities.CanEdit(act)) then return false end
    local page = GW.Shell and GW.Shell.GetPage and GW.Shell.GetPage("activities")
    local ui = page and page.ui
    if not ui then return false end
    -- Existing organizers retain edit rights when new posting is restricted.
    showEditor(ui)
    ui.edDate:SetText(""); ui.edTime:SetText("")
    Theme.SetText(ui.edErr, "", "help")
    ui.edId = act.id
    Activities.FillEditor(ui, act)
    Theme.SetText(ui.edHeading, L.ACT_EDIT or "Edit activity", "title")
    ui.edSave:SetLabel(L.ACT_SAVE or "Save changes")
    return true
end

function Activities.OpenDuplicate(act)
    if not (act and GW.Data.Activities.CanCreate()) then return false end
    local f = GW.Data.Activities.DuplicateFields(act.id)
    if not f or not Activities.OpenNew() then return false end
    local ui = Activities.EditorUI()
    Activities.FillEditor(ui, f)
    Theme.SetText(ui.edHeading, L.ACT_DUPLICATE or "Duplicate activity", "title")
    return true
end

function Activities.CloseEditor()
    local page = GW.Shell and GW.Shell.GetPage and GW.Shell.GetPage("activities")
    local ui = page and page.ui
    if ui and ui.editor then C.SetShown(ui.editor, false) end
end

function Activities.EditorUI()
    local page = GW.Shell and GW.Shell.GetPage and GW.Shell.GetPage("activities")
    return page and page.ui
end

-- The wider Home frame has room for the illustrated gallery. The
-- original row layout remains available for a smaller game window.
local function galleryRect(host, index)
    if not host or host.w < 780 or host.h < 400 then return nil end
    local width = math.floor((host.w - 28) / 3)
    return { x = host.x + (index - 1) * (width + 14), y = host.y + 72,
        w = width, h = math.min(348, host.h - 112) }
end

local function arrangeGalleryCard(card)
    local function anchor(region, ...)
        region:ClearAllPoints()
        region:SetPoint(...)
    end
    anchor(card.art, "TOPLEFT", card, "TOPLEFT", 12, -12)
    card.art:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -12)
    card.art:SetHeight(111)
    -- The shared card normally gives this texture well a fixed width.
    -- Clear its width override after laying it across this card.
    card.art:SetWidth(card:GetWidth() - 24)
    anchor(card.title, "TOPLEFT", card.art, "BOTTOMLEFT", 1, -10)
    card.title:SetPoint("TOPRIGHT", card.art, "BOTTOMRIGHT", -1, -10)
    anchor(card.titleHit, "TOPLEFT", card.title, "TOPLEFT", 0, 0)
    card.titleHit:SetPoint("BOTTOMRIGHT", card.title, "BOTTOMRIGHT", 0, 0)
    anchor(card.signup, "BOTTOMLEFT", card, "BOTTOMLEFT", 16, 18)
    anchor(card.count, "TOPLEFT", card.when, "BOTTOMLEFT", 0, -24)
    if card.count.SetJustifyH then card.count:SetJustifyH("LEFT") end
    anchor(card.roleBtn, "LEFT", card.count, "RIGHT", 8, 0)
    if card.signups.SetMaxLines then card.signups:SetMaxLines(1) end
    if card.signups.SetHeight then card.signups:SetHeight(18) end
end

local function addGalleryMetadata(card)
    local calendar = card:CreateTexture(nil, "ARTWORK")
    calendar:SetTexture(Theme.Icon("act_calendar"))
    calendar:SetSize(14, 14)
    calendar:SetPoint("TOPLEFT", card.meta, "BOTTOMLEFT", 0, -6)
    card.galleryClock = calendar
    card.when:ClearAllPoints()
    card.when:SetPoint("LEFT", calendar, "RIGHT", 7, 0)
    card.when:SetPoint("RIGHT", card, "RIGHT", -14, 0)
    card.galleryWhere = C.Label(card, "", "body", Theme.Color.white)
    card.galleryWhere:SetPoint("TOPLEFT", calendar, "BOTTOMLEFT", 21, -5)
    card.galleryWhere:SetPoint("RIGHT", card, "RIGHT", -14, 0)
    card.galleryWhere:SetHeight(16)
    card.galleryWhere:SetWordWrap(false)
    local placeIcon = card:CreateTexture(nil, "ARTWORK")
    placeIcon:SetTexture(Theme.Icon("act_original"))
    placeIcon:SetSize(14, 14)
    placeIcon:SetPoint("RIGHT", card.galleryWhere, "LEFT", -7, 0)
    card.galleryPlace = placeIcon
    local countIcon = card:CreateTexture(nil, "ARTWORK")
    countIcon:SetTexture(Theme.Icon("nav_members"))
    countIcon:SetSize(14, 14)
    countIcon:SetPoint("TOPLEFT", calendar, "BOTTOMLEFT", 0, -27)
    card.galleryPeople = countIcon
    card.count:ClearAllPoints()
    card.count:SetPoint("LEFT", countIcon, "RIGHT", 7, 0)
    card.signups:ClearAllPoints()
    card.signups:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -86)
    card.signups:SetPoint("RIGHT", card, "RIGHT", -14, 0)
end

local function showGalleryMetadata(card, activity)
    if not card.galleryClock then return end
    local title = activity.title or activity.name or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    Theme.SetText(card.title, title, "title")
    local when = activity.whenLocal or activity.when or activity.time or ""
    local where = activity.where or ""
    Theme.SetText(card.when, when, "body")
    Theme.SetText(card.galleryWhere, where, "body")
    C.SetShown(card.galleryClock, when ~= "")
    C.SetShown(card.galleryPlace, where ~= "")
    C.SetShown(card.galleryPeople, card.count:GetText() ~= "")
end

local function setFilter(ui, id)
    ui.filterId = id
    ui.page = 1
    for _, pill in ipairs(ui.pills) do
        pill:SetSelected(pill._id == id)
    end
    Theme.SetText(ui.title, id == "unscheduled" and L.ACT_NO_TIME_TITLE or (L.TAB_ACTIVITIES or "Activities"), "title")
end

local function selectFilter(ui, id)
    setFilter(ui, id)
    Activities.Refresh(ui)
end

function Activities.OpenUnscheduled()
    local page = GW.Shell.GetPage("activities")
    if not (page and page.ui) then return end
    setFilter(page.ui, "unscheduled")
    GW.Shell.ShowTab("activities")
end

function Activities.OpenMine()
    if not GW.Shell then return end
    GW.Shell.ShowTab("activities")
    local page = GW.Shell.GetPage("activities")
    if page and page.ui then selectFilter(page.ui, "mine") end
end

function Activities.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, filter = "all", filterId = "all", pills = {}, cards = {}, page = 1, pageSize = 3 }
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local host = R and R.host

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(24, 24)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("nav_activities")) end
    ui.titleIco = ico

    ui.title = C.Label(f, L.TAB_ACTIVITIES or "Activities", "title", Theme.Color.goldBright)
    local gallery = galleryRect(host, 1)
    if gallery then
        ico:SetPoint("TOPLEFT", 6, -4)
        ui.title:SetPoint("LEFT", ico, "RIGHT", 8, 0)
    elseif R and R.actTitle and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.title, f, R.actTitle, host)
        ico:SetPoint("RIGHT", ui.title, "LEFT", -4, 0)
    else
        ico:SetPoint("TOPLEFT", 4, -6)
        ui.title:SetPoint("LEFT", ico, "RIGHT", 6, 0)
    end

    ui.newBtn = C.Button(f, L.BTN_NEW_ACTIVITY or "New Activity", 130, 24, function()
        if not (GW.Data and GW.Data.Activities and GW.Data.Activities.CanCreate and GW.Data.Activities.CanCreate()) then
            GW.Print(reasonText("denied"))
            return
        end
        Activities.OpenNew()
    end, "purple")
    if gallery then
        ui.newBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -3)
        ui.subtitle = C.Label(f, (GW.L.UI_3566BB5AA748 or "Browse and sign up for guild events, runs, and socials."), "help", Theme.Color.white)
        ui.subtitle:SetPoint("TOPLEFT", ui.title, "BOTTOMLEFT", 0, -1)
        ui.subtitle:SetPoint("RIGHT", f, "RIGHT", -160, 0)
    elseif R and R.actNew and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.newBtn, f, R.actNew, host)
    else
        ui.newBtn:SetPoint("LEFT", ui.title, "RIGHT", 16, 0)
    end
    C.SetTooltip(ui.newBtn, L.TIP_NEW_ACTIVITY or "Officers can post an activity. Other Guild Gate users in the guild will receive it.")

    -- Filter pills, right-aligned in the header.
    local pillHost = CreateFrame("Frame", nil, f)
    if gallery then
        pillHost:SetPoint("TOPLEFT", 4, -46)
        pillHost:SetSize(320, 24)
    elseif R and R.actPills and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(pillHost, f, R.actPills, host)
    else
        pillHost:SetPoint("TOPRIGHT", -4, -4)
        pillHost:SetSize(300, 24)
    end
    ui.pillHost = pillHost
    local i, prev
    for i = 1, #FILTERS do
        local spec = FILTERS[i]
        local pill = C.FilterPill(pillHost, spec.label, function()
            selectFilter(ui, spec.id)
        end)
        pill._id = spec.id
        if pill.SetHeight then pill:SetHeight(22) end
        if not prev then
            pill:SetPoint("LEFT", pillHost, "LEFT", 0, 0)
        else
            pill:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        end
        pill:SetSelected(spec.id == "all")
        ui.pills[#ui.pills + 1] = pill
        prev = pill
    end

    local names = { "actCard1", "actCard2", "actCard3" }
    local ci
    for ci = 1, 3 do
        local rect = galleryRect(host, ci) or (R and R[names[ci]])
        local w = (rect and rect.w) or 662
        local h = (rect and rect.h) or 100
        local card = C.ActivityCard(f, w, h)
        if rect and GW.Layout and GW.Layout.ApplyPoint then
            GW.Layout.ApplyPoint(card, f, rect, host)
        else
            card:SetPoint("TOPLEFT", 0, -44 - (ci - 1) * (h + 10))
        end
        if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(card, 18) end
        if gallery then
            arrangeGalleryCard(card)
            addGalleryMetadata(card)
        end
        local function afterChange()
            Activities.Refresh(ui)
            if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
        end
        local function currentCardActivity()
            if not card._act or not card._act.id
                or not card._guildKey or card._guildKey ~= GW.Identity.GuildKey() then
                Activities.Refresh(ui)
                return
            end
            local act = GW.Data.Activities.Get(card._act.id)
            if not act then Activities.Refresh(ui) end
            return act
        end
        card:SetOnSignUp(function(displayed)
            local act = currentCardActivity()
            if not act or act.completedAt or act.state == "cancelled" then return end
            if act.approvalRequired and GW.Calendar then
                GW.Calendar.ShowDetail(act)
                return
            end
            local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
            local signed = GW.Data.Activities.IsSigned(act, me)
            if not displayed or (signed and true or false) ~= (displayed.signedByMe and true or false) then
                Activities.Refresh(ui)
                return
            end
            if signed and GW.Data.Activities.SamePlayer(act.author, me) and GW.SignupDialog then
                GW.SignupDialog.Open(act, function(ok, why)
                    if not ok then GW.Print(reasonText(why)) else playFeedback() end
                    afterChange()
                end)
                return
            end
            if signed then
                local ok, why = GW.Data.Activities.Withdraw(act.id)
                if not ok then
                    GW.Print(reasonText(why))
                else
                    playFeedback()
                end
                afterChange()
                return
            end
            -- 0.1.0-alpha.36: role (your class's usual one picked),
            -- going or tentative, and a note; a full activity's sign-up
            -- joins the waitlist.
            if GW.SignupDialog then
                GW.SignupDialog.Open(act, function(ok, why)
                    if not ok then GW.Print(reasonText(why)) else playFeedback() end
                    afterChange()
                end)
            end
        end)
        if card.SetOnRole then
            card:SetOnRole(function()
                local act = currentCardActivity()
                if not act or act.completedAt or act.state == "cancelled" or not GW.SignupDialog then return end
                GW.SignupDialog.Open(act, function(ok, why)
                    if not ok then GW.Print(reasonText(why)) else playFeedback() end
                    afterChange()
                end)
            end)
        end
        C.SetShown(card, false)
        -- Details: times, waitlist, roster, and the organizer's edit,
        -- duplicate and cancel.
        local details = C.Button(card, L.ACT_DETAILS or "Details", 96, gallery and 26 or 18, function()
            local act = currentCardActivity()
            if act and GW.Calendar and GW.Calendar.ShowDetail then
                GW.Calendar.ShowDetail(act)
            end
        end)
        if gallery then details:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -16, 18)
        else details:SetPoint("TOP", card.signup or card, "BOTTOM", 0, -20) end
        C.SetShown(details, false)
        card.detailBtn = details
        ui.cards[ci] = card
    end

    ui.empty = C.EmptyState(f, L.ACTIVITIES_NOT_SCHEDULED or "No activities to show", L.ACTIVITIES_EMPTY, false)
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(ui.empty, 20)
    elseif Theme.ApplyInset then Theme.ApplyInset(ui.empty) end
    local emblem = ui.empty:CreateTexture(nil, "ARTWORK")
    emblem:SetSize(56, 56)
    emblem:SetPoint("BOTTOM", ui.empty, "CENTER", 0, 35)
    emblem:SetTexture(Theme.Icon("nav_activities"))
    ui.empty.title:ClearAllPoints()
    ui.empty.title:SetPoint("BOTTOM", ui.empty, "CENTER", 0, 8)
    if gallery then
        ui.empty:SetPoint("TOPLEFT", 4, -78)
        ui.empty:SetPoint("BOTTOMRIGHT", -4, 36)
    elseif R and R.actCard1 and R.actCard3 and GW.Layout and GW.Layout.ApplyPoint then
        local r = {
            x = R.actCard1.x,
            y = R.actCard1.y,
            w = R.actCard1.w,
            h = (R.actCard3.y + R.actCard3.h) - R.actCard1.y,
        }
        GW.Layout.ApplyPoint(ui.empty, f, r, host)
    else
        ui.empty:SetPoint("TOPLEFT", 16, -56)
        ui.empty:SetPoint("BOTTOMRIGHT", -16, 36)
    end
    -- Alias kept so older Refresh lines that SetText the body still work.
    ui.emptyBody = ui.empty.body

    ui.syncFS = C.Label(f, "", "help", Theme.Color.gold)
    if R and R.actSync and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.syncFS, f, R.actSync, host)
        if GW.Layout.ApplyTextBox then GW.Layout.ApplyTextBox(ui.syncFS, R.actSync) end
    else
        ui.syncFS:SetPoint("BOTTOMLEFT", 4, 4)
        if ui.syncFS.SetWidth then ui.syncFS:SetWidth(520) end
    end
    if ui.syncFS.SetWordWrap then ui.syncFS:SetWordWrap(false) end

    ui.pager = C.Pager(f, function(page)
        ui.page = page
        Activities.Refresh(ui)
    end)
    if R and R.actPager and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.pager, f, R.actPager, host)
    else
        ui.pager:SetPoint("BOTTOMRIGHT", -4, 2)
    end
    C.SetShown(ui.pager, false)

    ui.footer = C.Label(f, "", "help", Theme.Color.gold)
    if R and R.actFooter and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.footer, f, R.actFooter, host)
    else
        ui.footer:SetPoint("BOTTOMLEFT", 4, 4)
    end

    -- Hidden aliases so older Show/Hide and the harness stay harmless.
    ui.listBox = f
    ui.detail = f
    ui.detailTitle = ui.title
    ui.detailBody = ui.emptyBody
    ui.later = ui.emptyBody
    -- ui.empty stays the EmptyState frame (SetMessage). Do not alias
    -- it to the body FontString — Refresh would then call SetMessage
    -- on a label and error.
    ui.filterCap = ui.title
    -- Keep a stub table with SetSelected so an old harness line is safe.
    ui.filter = { SetSelected = function() end }
    ui.signup = C.Button(f, L.SIGN_UP or "Sign Up", 96, 24, function() end)
    C.SetShown(ui.signup, false)
    ui.thumbFrame = CreateFrame("Frame", nil, f)
    C.SetShown(ui.thumbFrame, false)
    ui.thumb = ui.thumbFrame:CreateTexture(nil, "ARTWORK")
    ui.cardHost = CreateFrame("Frame", nil, f)
    C.SetShown(ui.cardHost, false)
    ui.well = f

    f.ui = ui
    return f
end

local function decorate(act)
    if type(act) ~= "table" then return act end
    act = act
    act.kindLabel = KIND_LABEL[act.kind] or act.kind or ""
    act.signed = GW.Data.Activities.SignedCount(act)
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    act.signedByMe = GW.Data.Activities.IsSigned(act, me)
    -- Organizer name on the meta line.
    if act.author and act.author ~= "" then
        local kind = act.kindLabel
        act.kindLabel = kind .. "  ·  " .. (L.ACT_BY or "by") .. " " .. act.author
    end
    return act
end

function Activities.Refresh(ui)
    if GW.Data.Activities.RollRecurring then pcall(GW.Data.Activities.RollRecurring) end
    if not ui then return end
    C.SetShown(ui.title, true)
    local canPost = GW.Data and GW.Data.Activities and GW.Data.Activities.CanCreate and GW.Data.Activities.CanCreate()
    C.SetShown(ui.newBtn, true)
    if ui.newBtn.SetEnabledLook then ui.newBtn:SetEnabledLook(canPost and true or false) end

    local guildKey = GW.Identity.GuildKey()
    local acts = {}
    local mine = ui.filterId == "mine"
    if GW.Data and GW.Data.Activities and GW.Data.Activities.Query then
        local options = { filter = ui.filterId }
        if mine then
            options = { mine = true, upcoming = true }
        elseif ui.filterId == "unscheduled" then
            options = { unscheduled = true }
        end
        acts = GW.Data.Activities.Query(options) or {}
    end
    local has = type(acts) == "table" and #acts > 0
    local emptyTitle = L.ACTIVITIES_NOT_SCHEDULED or "No activities to show"
    local emptyText = canPost and L.ACTIVITIES_EMPTY_OFFICER or L.ACTIVITIES_EMPTY
    if ui.filterId == "unscheduled" then
        emptyTitle, emptyText = L.ACT_NO_TIME_TITLE, L.ACT_NO_TIME_EMPTY
    elseif mine then
        emptyTitle = "No upcoming sign-ups"
        emptyText = "Activities you join or organize appear here. Choose All to find something to join."
    end
    if ui.empty then
        C.SetShown(ui.empty, not has)
        if not has then
            if ui.empty.SetMessage then
                ui.empty:SetMessage(emptyTitle, emptyText)
                Theme.ApplyStyle(ui.empty.title, "title")
            elseif ui.emptyBody then
                Theme.SetText(ui.emptyBody, emptyText, "body")
            end
        end
    elseif ui.emptyBody then
        C.SetShown(ui.emptyBody, not has)
        if not has then
            Theme.SetText(ui.emptyBody, emptyText, "body")
        end
    end

    local pageSize = ui.pageSize or 3
    local total = #acts
    local pages = math.floor((total + pageSize - 1) / pageSize)
    if pages < 1 then pages = 1 end
    local page = ui.page or 1
    if page > pages then page = pages end
    if page < 1 then page = 1 end
    ui.page = page
    local first = (page - 1) * pageSize + 1

    local i
    for i = 1, #(ui.cards or {}) do
        local card, act = ui.cards[i], acts[first + i - 1]
        if card then
            if act then
                act = decorate(act)
                C.SetShown(card, true)
                card:SetActivity(act)
                showGalleryMetadata(card, act)
                card._act, card._guildKey = act, guildKey
                if card.detailBtn then C.SetShown(card.detailBtn, true) end
            else
                card:SetActivity({})
                card._guildKey = nil
                C.SetShown(card, false)
                if card.detailBtn then C.SetShown(card.detailBtn, false) end
            end
        end
    end

    if ui.pager and ui.pager.SetPage then
        ui.pager:SetPage(page, pages)
    end
    C.SetShown(ui.pager, total > pageSize)
    if ui.footer then
        if has then
            local last = math.min(first + pageSize - 1, total)
            Theme.SetText(ui.footer, string.format(L.SHOWING_FMT or "Showing %d of %d", last, total), "help")
        else
            Theme.SetText(ui.footer, "", "help")
        end
    end
    if ui.syncFS and GW.Sync and GW.Sync.StatusText then
        Theme.SetText(ui.syncFS, GW.Sync.StatusText(), "help")
        Theme.SetTextColor(ui.syncFS, Theme.Color.gold)
    end
end
