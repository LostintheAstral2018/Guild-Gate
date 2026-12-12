-- Guild Hall's project ledger uses the same Sanctum inset and controls.
local ADDON, GW = ...
local Projects, P = {}, GW.Data.Projects
local C, Theme = GW.Components, GW.Theme
GW.Projects = Projects
local L = GW.L.HallProjects

local function panel(parent)
    local f = CreateFrame("Frame", nil, parent)
    GW.Lita.PaintInset(f)
    if GW.Lita.HomePanel then GW.Lita.HomePanel(f, 18) end
    return f
end

local function label(parent, text, x, y, height, style)
    local f = C.Label(parent, text, style or "body", Theme.Color.gold)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetPoint("TOPRIGHT", -x, -y)
    f:SetHeight(height)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    f:SetWordWrap(true)
    return f
end

local function button(parent, text, width, onClick, kind)
    return C.Button(parent, text, width, 26, onClick, kind or "purple")
end

function Projects.Viewport(parent, height, footer)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -24, footer)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, height)
    scroll:SetScrollChild(content)
    local bar = GW.Lita.ScrollBar(scroll, parent)
    bar:ClearAllPoints()
    bar:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -7, -12)
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -7, footer + 4)
    local function fit()
        local width = scroll:GetWidth()
        if width and width > 0 then content:SetWidth(width) end
        local range = math.max(0, height - (scroll:GetHeight() or 0))
        bar:SetMinMaxValues(0, range)
        bar:SetValue(math.min(bar:GetValue() or 0, range))
        C.SetShown(bar, range > 0)
    end
    scroll:SetScript("OnSizeChanged", fit)
    scroll:SetScript("OnShow", fit)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        bar:SetValue((bar:GetValue() or 0) - delta * 28)
    end)
    return content, bar
end

-- Tab stays inside this editor while a text field has focus. Focus also
-- scrolls the field into view when the player reaches it with the keyboard.
function Projects.FormTabs(form, bar, fields)
    local scroll = form:GetParent()
    C.EditBoxTabs(fields)
    for _, field in ipairs(fields) do
        local edit = field:GetEditBox()
        edit:HookScript("OnEditFocusGained", function()
            local formTop, fieldTop = form:GetTop(), field:GetTop()
            if not formTop or not fieldTop then return end
            local top = formTop - fieldTop - 8
            local value, viewport = bar:GetValue(), scroll:GetHeight()
            if top < value then
                bar:SetValue(top)
            elseif top + field:GetHeight() + 16 > value + viewport then
                bar:SetValue(top + field:GetHeight() + 16 - viewport)
            end
        end)
    end
end

local function field(parent, text, y, limit)
    label(parent, text, 14, y, 20, "help")
    local f = C.EditBox(parent, 280, 24, limit)
    f:SetPoint("TOPLEFT", 14, -y-19)
    f:SetPoint("TOPRIGHT", -14, -y-19)
    return f
end

local reasons = {
    title = L.errorTitle,
    goal = L.errorGoal,
    step = L.errorStep,
    duplicate = L.errorDuplicate,
    milestones = L.errorMilestones,
    limit = L.errorLimit,
    changed = L.errorChanged,
    officer = L.errorOfficer,
    guild = L.errorGuild,
}

local function mutable(ui, pane)
    return ui.view == "projects" and ui.root:IsShown()
        and pane.guild == GW.Identity.GuildKey() and P.CanManage()
end

local function result(pane, ok, id, queued)
    if not ok then
        pane.message = reasons[id] or L.errorGeneric
        return
    end
    pane.message = queued and L.savedQueued or L.savedLocal
end

local function openEditor(ui, pane, row)
    if not mutable(ui, pane) or (row and row.archived) then return end
    pane.editing = { guild = pane.guild, id = row and row.id, stamp = row and row.stamp }
    pane.name:SetText(row and row.title or "")
    pane.goal:SetText(row and row.goal or "")
    for i, field in ipairs(pane.inputs) do
        local step = row and row.steps[i]
        field:SetText(step and step.label or "")
    end
    pane.message = nil
    pane.editorBar:SetValue(0)
    Projects.Refresh(ui)
    pane.name:SetFocus()
end

function Projects.Ensure(ui)
    if ui.projects then return end
    local f = CreateFrame("Frame", nil, ui.root)
    f:SetAllPoints()
    local pane = { root = f, page = 1, archived = false, rows = {} }
    ui.projects, ui.frames.projects = pane, f

    local list = panel(f)
    list:SetPoint("TOPLEFT", 10, -72)
    list:SetPoint("BOTTOMLEFT", 10, 28)
    list:SetWidth(216)
    label(list, L.title, 14, 14, 28, "section")

    local function filter(archived)
        pane.archived, pane.page, pane.selected, pane.editing = archived, 1, nil, nil
        pane.message = nil
        Projects.Refresh(ui)
    end
    pane.active = C.FilterPill(list, L.active, function() filter(false) end)
    pane.active:SetPoint("TOPLEFT", 14, -45)
    pane.retired = C.FilterPill(list, L.archived, function() filter(true) end)
    pane.retired:SetPoint("LEFT", pane.active, "RIGHT", 6, 0)
    pane.empty = label(list, "", 14, 85, 84, "help")
    for i = 1, 5 do
        local b = button(list, "", 188, function(self)
            if pane.guild ~= GW.Identity.GuildKey() or not self.project then return end
            pane.selected, pane.editing, pane.message = self.project, nil, nil
            pane.detailBar:SetValue(0)
            Projects.Refresh(ui)
        end, "blue")
        b:SetPoint("TOPLEFT", 14, -83-(i-1)*32)
        pane.rows[i] = b
    end
    pane.back = button(list, L.prev, 76, function()
        pane.selected, pane.editing, pane.page = nil, nil, pane.page - 1
        Projects.Refresh(ui)
    end, "blue")
    pane.back:SetPoint("BOTTOMLEFT", 14, 12)
    pane.next = button(list, L.next, 76, function()
        pane.selected, pane.editing, pane.page = nil, nil, pane.page + 1
        Projects.Refresh(ui)
    end, "blue")
    pane.next:SetPoint("BOTTOMRIGHT", -14, 12)
    pane.pageText = C.Label(list, "", "help", Theme.Color.gold)
    pane.pageText:SetPoint("BOTTOM", 0, 17)
    pane.list = list

    local detail = panel(f)
    detail:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
    detail:SetPoint("BOTTOMRIGHT", -10, 28)
    pane.detail = detail
    local body
    body, pane.detailBar = Projects.Viewport(detail, 281, 76)
    pane.heading = label(body, "", 12, 12, 39, "section")
    pane.objective = label(body, "", 12, 55, 50)
    pane.progress = label(body, "", 12, 106, 25, "label")

    local track = body:CreateTexture(nil, "ARTWORK")
    track:SetPoint("TOPLEFT", 16, -139)
    track:SetPoint("TOPRIGHT", -16, -139)
    track:SetHeight(7)
    Theme.SetColorTexture(track, {0.10, 0.05, 0.21}, 1)
    pane.fill = body:CreateTexture(nil, "OVERLAY")
    pane.fill:SetPoint("LEFT", track, "LEFT")
    pane.fill:SetHeight(7)
    Theme.SetColorTexture(pane.fill, Theme.Color.amethystBright or Theme.Color.gold, 1)
    pane.track = track
    pane.steps = {}
    for i = 1, P.MAX_STEPS do
        local y = 157 + (i - 1) * 38
        local step = label(body, "", 12, y, 34)
        step:ClearAllPoints()
        step:SetPoint("TOPLEFT", 16, -y)
        step:SetPoint("TOPRIGHT", -109, -y)
        local toggle = button(body, "", 92, function()
            local row = pane.row
            if not mutable(ui, pane) or not row or not row.steps[i] then return end
            result(pane, P.SetProgress(pane.guild, row.id, row.stamp, i, not row.steps[i].done))
            Projects.Refresh(ui)
        end)
        toggle:SetPoint("TOPRIGHT", -12, -y)
        pane.steps[i] = { label = step, toggle = toggle }
    end
    pane.new = button(detail, L.create, 122, function() openEditor(ui, pane) end)
    pane.new:SetPoint("BOTTOMLEFT", 16, 12)
    pane.edit = button(detail, L.edit, 88, function()
        if pane.row then openEditor(ui, pane, pane.row) end
    end)
    pane.edit:SetPoint("BOTTOMLEFT", 16, 44)
    pane.archive = button(detail, L.archive, 104, function()
        local row, guild = pane.row, pane.guild
        if not mutable(ui, pane) or not row then return end
        local action = row.archived and L.restore or L.archive
        C.Confirm(row.archived and L.confirmRestore or L.confirmArchive, row.title .. "\n\n" ..
            (row.archived and L.restoreHelp or L.archiveHelp),
            action, L.cancel, function()
                if not mutable(ui, pane) or pane.guild ~= guild or pane.selected ~= row.id then return end
                result(pane, P.SetArchived(guild, row.id, row.stamp, not row.archived))
                pane.selected = nil
                Projects.Refresh(ui)
            end)
    end, "blue")
    pane.archive:SetPoint("BOTTOMRIGHT", -16, 44)

    local editor = panel(f)
    editor:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
    editor:SetPoint("BOTTOMRIGHT", -10, 28)
    pane.editor = editor
    local form
    form, pane.editorBar = Projects.Viewport(editor, 245, 47)
    pane.name = field(form, L.name, 8, P.MAX_TITLE)
    pane.goal = field(form, L.goal, 54, P.MAX_GOAL)
    pane.inputs = {}
    for i = 1, P.MAX_STEPS do
        pane.inputs[i] = field(form, string.format(L.milestone, i), 100 + (i-1)*46, P.MAX_STEP)
    end
    Projects.FormTabs(form, pane.editorBar, { pane.name, pane.goal, unpack(pane.inputs) })
    local save = button(editor, L.save, 108, function()
        local edit = pane.editing
        if not edit or not mutable(ui, pane) then return end
        local labels = {}
        for i, input in ipairs(pane.inputs) do labels[i] = input:GetText() end
        local ok, id, queued = P.Save(edit.guild, edit.id, edit.stamp, pane.name:GetText(), pane.goal:GetText(), labels)
        result(pane, ok, id, queued)
        if ok then pane.editing, pane.selected, pane.archived = nil, id, false end
        Projects.Refresh(ui)
    end)
    save:SetPoint("BOTTOMLEFT", 14, 12)
    local cancel = button(editor, L.cancel, 78, function()
        pane.editing, pane.message = nil, nil
        Projects.Refresh(ui)
    end, "blue")
    cancel:SetPoint("LEFT", save, "RIGHT", 8, 0)
    pane.status = C.Label(f, "", "help", Theme.Color.gold)
    pane.status:SetPoint("BOTTOMLEFT", 12, 2)
    pane.status:SetPoint("BOTTOMRIGHT", -12, 2)
    pane.status:SetHeight(23)
    pane.status:SetJustifyH("LEFT")
end

function Projects.Refresh(ui)
    local p = ui.projects
    local guild = GW.Identity.GuildKey()
    if p.guild ~= guild then
        p.guild, p.selected, p.editing, p.page, p.message = guild, nil, nil, 1, nil
    end
    local managed = P.CanManage()
    if not managed then p.editing = nil end
    local projects = guild and P.List(p.archived) or {}
    local capacity = math.max(1, math.min(#p.rows, math.floor(((p.list:GetHeight() or 355) - 124) / 32)))
    local pages = math.max(1, math.ceil(#projects / capacity))
    p.page = math.max(1, math.min(p.page, pages))
    for i, row in ipairs(projects) do
        if row.id == p.selected then p.page = math.floor((i - 1) / capacity) + 1; break end
    end
    local first = (p.page - 1) * capacity + 1
    local row = p.selected and P.Get(p.selected)
    if not row or row.archived ~= p.archived then row = projects[first] end
    p.row, p.selected = row, row and row.id
    p.active:SetSelected(not p.archived)
    p.retired:SetSelected(p.archived)
    Theme.SetText(p.empty, not guild and L.noGuild
        or p.archived and L.noArchived or L.noActive, "help")
    C.SetShown(p.empty, #projects == 0)
    for i, button in ipairs(p.rows) do
        local project = i <= capacity and projects[first + i - 1]
        C.SetShown(button, project and true or false)
        button.project = project and project.id or nil
        if project then
            button:SetLabel(project.title)
            C.SetTooltip(button, project.title)
        end
    end
    p.back:SetEnabledLook(p.page > 1)
    p.next:SetEnabledLook(p.page < pages)
    Theme.SetText(p.pageText, p.page .. " / " .. pages, "help")
    C.SetShown(p.editor, p.editing ~= nil)
    C.SetShown(p.detail, p.editing == nil)
    C.SetShown(p.new, managed and not p.archived)
    C.SetShown(p.edit, managed and row and not row.archived and true or false)
    C.SetShown(p.archive, managed and row ~= nil)
    p.archive:SetLabel(row and row.archived and L.restore or L.archive)
    C.SetShown(p.fill, row and row.completed > 0 or false)
    C.SetShown(p.track, row ~= nil)
    Theme.SetText(p.heading, row and row.title or L.milestones, "section")
    Theme.SetText(p.objective, row and row.goal or
        (managed and L.officerHint or L.memberHint), "body")
    Theme.SetText(p.progress, row and string.format(L.progress, row.completed, #row.steps) or "", "label")
    if row then p.fill:SetWidth(math.max(1, (p.track:GetWidth() or 1) * row.completed / #row.steps)) end
    for i, item in ipairs(p.steps) do
        local step = row and row.steps[i]
        C.SetShown(item.label, step ~= nil)
        C.SetShown(item.toggle, step and managed and not row.archived and true or false)
        if step then
            Theme.SetText(item.label, string.format(step.done and L.done or L.todo, step.label), "body")
            item.toggle:SetLabel(step.done and L.undo or L.mark)
        end
    end
    Theme.SetText(ui.status, "", "help")
    Theme.SetText(p.status, p.message or L.status, "help")
end
