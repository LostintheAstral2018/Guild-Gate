-- A guild-only directory inside the Guild Hall. Publication is explicit.
local ADDON, GW = ...
local Page, V, C, Theme = {}, GW.Data.Volunteers, GW.Components, GW.Theme
GW.Volunteers = Page
local L = GW.L.HallVolunteers

local roleLabels = { n = L.roleNone, m = L.roleMain, a = L.roleAlt }
local roleOptions = {
    { id = "n", label = roleLabels.n }, { id = "m", label = roleLabels.m }, { id = "a", label = roleLabels.a },
}
local errors = {
    topics = L.errorTopics,
    availability = L.errorAvailability,
    links = L.errorLinks,
    changed = L.errorChanged,
    guild = L.errorGuild,
}

local function panel(parent)
    local f = CreateFrame("Frame", nil, parent)
    GW.Lita.PaintInset(f)
    if GW.Lita.HomePanel then GW.Lita.HomePanel(f, 18) end
    return f
end

local function label(parent, text, y, height, style)
    local f = C.Label(parent, text, style, Theme.Color.gold)
    f:SetPoint("TOPLEFT", 12, -y)
    f:SetPoint("TOPRIGHT", -12, -y)
    f:SetHeight(height)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    f:SetWordWrap(true)
    return f
end

local function input(parent, y, limit)
    local edit = C.EditBox(parent, 180, 24, limit)
    edit:SetPoint("TOPLEFT", 12, -y)
    edit:SetPoint("TOPRIGHT", -12, -y)
    return edit
end

local function button(parent, text, width, callback, kind)
    return C.Button(parent, text, width, 26, callback, kind or "purple")
end

local function editable(ui, p)
    local guild = GW.Identity.GuildKey()
    return guild and p.guild == guild and ui.view == "volunteers" and ui.root:IsShown()
end

local function setRole(p, role)
    p.role = role
    p.roleMenu:SetSelected(role, roleLabels[role])
    C.SetShown(p.nameHelp, role ~= "n")
    Theme.SetText(p.nameHelp, role == "a" and L.mainHelp
        or L.altsHelp, "help")
    for i, box in ipairs(p.linkInputs) do
        C.SetShown(box, role == "m" or (role == "a" and i == 1))
    end
end

local function openEditor(ui, p)
    if not editable(ui, p) then return end
    local mine = V.Mine()
    p.editing, p.message = mine and mine.stamp or "", nil
    p.available:SetText(mine and mine.availability or "")
    for i, box in ipairs(p.linkInputs) do box:SetText(mine and mine.links[i] or "") end
    for i, check in ipairs(p.checks) do check:SetChecked(mine and V.HasTopic(mine.topics, i) or false) end
    setRole(p, mine and mine.role ~= "x" and mine.role or "n")
    p.editorBar:SetValue(0)
    Page.Refresh(ui)
    p.available:SetFocus()
end

local function showResult(p, ok, result, queuedText, localText)
    if not ok then
        p.message = errors[result] or L.errorGeneric
    else
        p.message = result and queuedText or localText
    end
end

function Page.Ensure(ui)
    if ui.volunteers then return end
    local f = CreateFrame("Frame", nil, ui.root)
    f:SetAllPoints()
    local p = { root = f }
    ui.volunteers, ui.frames.volunteers = p, f
    local list = panel(f)
    list:SetPoint("TOPLEFT", 10, -72)
    list:SetPoint("BOTTOMLEFT", 10, 28)
    list:SetWidth(194)
    label(list, L.title, 12, 30, "section")
    p.empty = label(list, L.empty, 51, 54, "help")
    p.list = C.VirtualList(list, 178, 240, 32, function(row, data, _, selected)
        if not row.name then row.name = label(row, "", 7, 25, "label"); row.name:SetWordWrap(false) end
        Theme.SetText(row.name, data.name, "label")
        Theme.SetTextColor(row.name, selected and Theme.Color.gold or Theme.Color.white)
        C.SetTooltip(row, data.name)
    end, function(data)
        if p.painting or not editable(ui, p) then return end
        p.selected, p.editing, p.message = data.name, nil, nil
        p.detailBar:SetValue(0)
        Page.Refresh(ui)
    end, true)
    p.list:SetPoint("TOPLEFT", 7, -45)
    list:SetScript("OnSizeChanged", function(_, width, height)
        p.list:SetInnerSize(math.max(80, width - 14), math.max(44, height - 52))
    end)
    p.directory = list

    local detail = panel(f)
    detail:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
    detail:SetPoint("BOTTOMRIGHT", -10, 28)
    p.detail = detail
    local body
    body, p.detailBar = GW.Projects.Viewport(detail, 310, 48)
    p.title = label(body, "", 12, 36, "section")
    p.interests = label(body, "", 53, 70, "body")
    p.availability = label(body, "", 125, 68, "body")
    p.links = label(body, "", 198, 103, "help")
    p.mine = button(detail, L.mine, 98, function() openEditor(ui, p) end)
    p.mine:SetPoint("BOTTOMLEFT", 12, 12)
    p.withdraw = button(detail, L.withdraw, 92, function()
        local mine, guild = V.Mine(), p.guild
        if not editable(ui, p) or not mine or mine.role == "x" then return end
        C.Confirm(L.confirmWithdraw,
            L.withdrawHelp,
            L.withdraw, L.cancel, function()
                if not editable(ui, p) or p.guild ~= guild then return end
                local ok, result = V.Withdraw(guild, mine.stamp)
                showResult(p, ok, result, L.withdrawnQueued, L.withdrawnLocal)
                Page.Refresh(ui)
            end)
    end, "blue")
    p.withdraw:SetPoint("BOTTOMRIGHT", -12, 12)

    local editor = panel(f)
    editor:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
    editor:SetPoint("BOTTOMRIGHT", -10, 28)
    p.editor = editor
    local form
    form, p.editorBar = GW.Projects.Viewport(editor, 558, 48)
    label(form, L.editor, 12, 29, "section")
    label(form, L.publishHelp, 45, 39, "help")
    p.checks = {}
    for i, name in ipairs(L.topics) do
        local check = C.Check(form, name)
        check:SetPoint("TOPLEFT", 12, -84-(i-1)*29)
        check:SetPoint("TOPRIGHT", -12, -84-(i-1)*29)
        p.checks[i] = check
    end
    label(form, L.availabilityLabel, 264, 26, "label")
    p.available = input(form, 290, V.MAX_AVAILABILITY)
    label(form, L.linkLabel, 326, 26, "label")
    p.roleMenu = C.Dropdown(form, 220, roleOptions, function(role)
        if role ~= p.role then for _, box in ipairs(p.linkInputs) do box:SetText("") end end
        setRole(p, role)
    end)
    p.roleMenu:SetPoint("TOPLEFT", 12, -350)
    p.nameHelp = label(form, "", 383, 38, "help")
    p.linkInputs = {}
    for i = 1, V.MAX_LINKS do p.linkInputs[i] = input(form, 421+(i-1)*28, 40) end
    GW.Projects.FormTabs(form, p.editorBar, { p.available, unpack(p.linkInputs) })
    label(form, L.linkHelp, 506, 49, "help")
    p.share = button(editor, L.publish, 98, function()
        if not p.editing or not editable(ui, p) then return end
        local mask, links = 0, {}
        for i, check in ipairs(p.checks) do if check:GetChecked() then mask = mask + 2^(i-1) end end
        if p.role ~= "n" then
            for i = 1, p.role == "a" and 1 or V.MAX_LINKS do links[i] = p.linkInputs[i]:GetText() end
        end
        local ok, result = V.Publish(p.guild, p.editing, mask, p.available:GetText(), p.role, links)
        showResult(p, ok, result, L.publishedQueued, L.publishedLocal)
        if ok then p.editing, p.selected = nil, GW.Compat.GetPlayerName() end
        Page.Refresh(ui)
    end)
    p.share:SetPoint("BOTTOMLEFT", 12, 12)
    local cancel = button(editor, L.cancel, 88, function()
        p.editing, p.message = nil, nil
        Page.Refresh(ui)
    end, "blue")
    cancel:SetPoint("BOTTOMRIGHT", -12, 12)
    p.status = C.Label(f, "", "help", Theme.Color.gold)
    p.status:SetPoint("BOTTOMLEFT", 12, 2)
    p.status:SetPoint("BOTTOMRIGHT", -12, 2)
    p.status:SetHeight(24)
    p.status:SetJustifyH("LEFT")
end

function Page.Refresh(ui)
    local p = ui.volunteers
    local guild = GW.Identity.GuildKey()
    if p.guild ~= guild then
        p.guild, p.selected, p.editing, p.message = guild, nil, nil, nil
        p.list:ClearSelection()
    end
    local profiles = guild and V.List() or {}
    C.SetShown(p.empty, #profiles == 0)
    local i = 1
    for index, row in ipairs(profiles) do
        if GW.Permissions.SameIdentity(row.name, p.selected) then i = index; break end
    end
    local selected = profiles[i]
    p.selected = selected and selected.name
    p.painting = true
    p.list:SetData(profiles)
    p.list:SetSelected(selected and i)
    p.painting = nil
    local mine = guild and V.Mine()
    C.SetShown(p.mine, guild ~= nil)
    C.SetShown(p.withdraw, mine and mine.role ~= "x" or false)
    C.SetShown(p.detail, not p.editing)
    C.SetShown(p.editor, p.editing ~= nil)
    Theme.SetText(p.title, selected and selected.name or L.profiles, "section")
    local interests = {}
    if selected then
        for i, name in ipairs(L.topics) do
            if V.HasTopic(selected.topics, i) then interests[#interests + 1] = name end
        end
    end
    Theme.SetText(p.interests, selected and string.format(L.interests, table.concat(interests, ", ")) or
        (guild and L.publishHint or L.noGuild), "body")
    Theme.SetText(p.availability, selected and string.format(L.availability, selected.availability ~= "" and selected.availability or L.notShared) or "", "body")
    local links = selected and V.Links(selected.name) or {}
    local linkage = ""
    if #links > 0 then
        linkage = string.format(selected.role == "a" and L.main or L.alts, table.concat(links, ", ")) .. "\n" .. L.agreement
    end
    Theme.SetText(p.links, linkage, "help")
    Theme.SetText(ui.status, "", "help")
    local message = p.message
    if not message and guild then
        local incoming = V.Incoming()
        if #incoming > 0 then
            local template = incoming[1].role == "m" and L.incomingMain or L.incomingAlt
            message = string.format(template, incoming[1].name)
        end
    end
    Theme.SetText(p.status, message or L.status, "help")
end
