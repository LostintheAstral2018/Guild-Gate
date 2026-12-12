-- Guild Gate — Members screen: virtualized roster, search, filters,
-- a detail panel, and private local notes.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Members = {}
GW.Members = Members

-- Column starts and widths come from Layout so Name, Rank (e.g.
-- "Traveler", "Guild Master"), Zone ("Hillsbrad Foothills") and
-- Status ("Offline") all fit without truncating. Class is an icon only.
local function colGeom()
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local width = (R and R.memList and R.memList.w) or 440
    local cols = (GW.Layout and GW.Layout.FitMemberColumns
        and GW.Layout.FitMemberColumns(width - 32)) or {}
    return {
        name = cols.name or 10, rank = cols.rank or 134,
        icon = cols.icon or 246, level = cols.level or 274,
        zone = cols.zone or 314, status = cols.status or 360,
    }, {
        name = (cols.nameW or 120) - 8, rank = (cols.rankW or 104) - 8,
        level = (cols.levelW or 40) - 4, zone = (cols.zoneW or 80) - 8,
        status = (cols.statusW or 72) - 4,
    }, (R and R.memPageSize) or 12
end
local COL, COLW, DEFAULT_PAGE = colGeom()

local function sortFieldOf(key)
    if key == "icon" then return "class" end
    if key == "status" then return "online" end
    return key
end

local function defaultSortDir(field)
    if field == "level" or field == "online" then return "desc" end
    return "asc"
end

local function editFocused(edit)
    if not edit then return false end
    if edit.HasFocus then
        local ok, v = pcall(edit.HasFocus, edit)
        if ok and v then return true end
    end
    if edit.edit and edit.edit.HasFocus then
        local ok, v = pcall(edit.edit.HasFocus, edit.edit)
        if ok and v then return true end
    end
    return false
end

local function setEditText(edit, text)
    if not edit or not edit.SetText then return end
    if editFocused(edit) then return end
    edit:SetText(text or "")
end

-- 0.1.0-alpha.33: one place for header geometry. "Class" is centred
-- over the 18px class icon (the column is an icon only) and "Lv" is
-- centred like the numbers under it, so the two never run together.
local function placeHeader(key, hit, fs, bar)
    if hit and bar then
        if hit.ClearAllPoints then hit:ClearAllPoints() end
        -- The virtual row starts 12 units inside the list well.
        hit:SetPoint("LEFT", bar, "LEFT", 12 + (COL[key] or 0), 0)
        if hit.SetSize then hit:SetSize(key == "icon" and 18 or (COLW[key] or 60), 20) end
    end
    if not fs then return end
    if fs.ClearAllPoints then fs:ClearAllPoints() end
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if key == "icon" then
        fs:SetPoint("CENTER", hit or bar, "CENTER", 0, 0)
        if fs.SetJustifyH then fs:SetJustifyH("CENTER") end
    else
        fs:SetPoint("LEFT", hit or bar, "LEFT", 0, 0)
        if fs.SetWidth then fs:SetWidth(COLW[key] or 60) end
        if fs.SetJustifyH then fs:SetJustifyH(key == "level" and "CENTER" or "LEFT") end
    end
end

function Members.PaintHeaders(ui)
    if not ui or not ui.headerFS then return end
    local k, fs
    for k, fs in pairs(ui.headerFS) do
        if Theme.SetTextColor then
            if ui.sort == sortFieldOf(k) then
                Theme.SetTextColor(fs, Theme.Color.goldBright or Theme.Color.white)
            else
                Theme.SetTextColor(fs, Theme.Color.gold)
            end
        end
    end
end

local function applyGeom(row)
    if not row then return end
    local scale = 1
    if Theme.GetTextScale then scale = Theme.GetTextScale() end
    local rh = math.max(18, math.floor(20 * scale + 0.5))
    if row.icon and row.icon.SetPoint then
        row.icon:ClearAllPoints()
        row.icon:SetPoint("LEFT", COL.icon, 0)
    end
    local function place(fs, name, justify)
        if not fs then return end
        if fs.ClearAllPoints then fs:ClearAllPoints() end
        fs:SetPoint("LEFT", COL[name], 0)
        if fs.SetWidth then fs:SetWidth(COLW[name] or 40) end
        if fs.SetHeight then fs:SetHeight(rh) end
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        if justify and fs.SetJustifyH then fs:SetJustifyH(justify) end
    end
    place(row.name, "name")
    place(row.rank, "rank")
    place(row.level, "level", "CENTER")
    place(row.zone, "zone")
    place(row.status, "status")
    if row.dot and row.status then
        row.dot:ClearAllPoints()
        row.dot:SetPoint("LEFT", row.status, "RIGHT", 4, 0)
    end
end

local function rowEnsure(row)
    if row._built then
        applyGeom(row)
        return
    end
    row._built = true
    row.sanctumSelection = row:CreateTexture(nil, "BACKGROUND")
    row.sanctumSelection:SetAllPoints(row)
    row.sanctumSelection:SetTexture(Theme.Media("sanctum_row_shade"))
    row.sanctumSelection:Hide()
    row.sanctumSelectionRule = Theme.GiltRule(row, 3, "ARTWORK", 1)
    row.sanctumSelectionRule:SetPoint("BOTTOMLEFT", 2, 0)
    row.sanctumSelectionRule:SetPoint("BOTTOMRIGHT", -2, 0)
    C.SetShown(row.sanctumSelectionRule, false)
    local separator = row:CreateTexture(nil, "BACKGROUND")
    separator:SetPoint("BOTTOMLEFT", 4, 0)
    separator:SetPoint("BOTTOMRIGHT", -4, 0)
    separator:SetHeight(1)
    Theme.SetColorTexture(separator, Theme.Color.gold, 0.18)
    row.icon = C.ClassIcon(row, 18)
    row.icon:SetPoint("LEFT", COL.icon, 0)

    local function col(name, style, w, justify)
        local fs = Theme.CreateFontString(row, "OVERLAY", style)
        Theme.SetText(fs, "", style)
        Theme.SetTextColor(fs, Theme.Color.white)
        fs:SetPoint("LEFT", COL[name], 0)
        fs:SetWidth(w or COLW[name])
        if fs.SetJustifyH then fs:SetJustifyH(justify or "LEFT") end
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        if fs.SetHeight then fs:SetHeight(18) end
        return fs
    end
    row.name   = col("name",   "label", COLW.name)
    row.rank   = col("rank",   "label", COLW.rank)
    row.level  = col("level",  "label", COLW.level, "CENTER")
    row.zone   = col("zone",   "label", COLW.zone)
    row.status = col("status", "label", COLW.status)
    -- Online marker: a soft frameless glow (not a flat square).
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetSize(10, 10)
    row.dot:SetPoint("LEFT", row.status, "RIGHT", 6, 0)
    if row.dot.SetTexture then pcall(row.dot.SetTexture, row.dot, Theme.Media("glow_round")) end
    if row.dot.SetBlendMode then pcall(row.dot.SetBlendMode, row.dot, "ADD") end
    if row.dot.SetVertexColor then
        local oc = Theme.Color.online or { 0.18, 0.77, 0.36 }
        pcall(row.dot.SetVertexColor, row.dot, oc[1] or oc.r or 0.18, oc[2] or oc.g or 0.77, oc[3] or oc.b or 0.36, 1)
    end
    applyGeom(row)
    -- Class is the icon in the Class column; no class-name text.
end

local function renderRow(row, mem, index, selected)
    rowEnsure(row)
    applyGeom(row)
    C.SetShown(row.bg, false)
    C.SetShown(row.selTop, false)
    C.SetShown(row.selBot, false)
    C.SetShown(row.sanctumSelection, selected)
    C.SetShown(row.sanctumSelectionRule, selected)
    local display = mem.shortName or mem.name or ""
    Theme.SetText(row.name, display, "label")
    local r, g, b = GW.Compat.ClassColor(mem.classFile)
    if row.name.SetTextColor then pcall(row.name.SetTextColor, row.name, r, g, b, 1) end
    Theme.SetText(row.level, tostring(mem.level or ""), "label")
    Theme.SetTextColor(row.level, Theme.Color.white)
    Theme.SetText(row.rank, mem.rank or "", "label")
    Theme.SetTextColor(row.rank, Theme.Color.white)
    if row.icon and row.icon.SetClass then
        row.icon:SetClass(mem.class, mem.classFile)
    end
    if row.zone then
        Theme.SetText(row.zone, mem.zone or mem.area or "", "label")
        Theme.SetTextColor(row.zone, Theme.Color.white)
    end
    if row.status then
        local st = mem.online and (L.ONLINE or "Online") or (L.OFFLINE or "Offline")
        if mem.online and (mem.away or mem.isAFK) then st = L.AWAY or st end
        Theme.SetText(row.status, st, "label")
        if mem.online then
            Theme.SetTextColor(row.status, Theme.Color.online or { 0.18, 0.77, 0.36 })
        else
            Theme.SetTextColor(row.status, Theme.Color.white)
        end
    end
    if row.dot then
        if mem.online then
            if row.dot.Show then row.dot:Show() end
        else
            if row.dot.Hide then row.dot:Hide() end
        end
    end
end

function Members.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, search = "", onlineOnly = false, rank = nil, sort = "name" }
    COL, COLW, DEFAULT_PAGE = colGeom()

    -- Empty (no guild) overlay
    ui.empty = C.Label(f, L.EMPTY_NO_GUILD, "body", Theme.Color.white)
    ui.empty:SetPoint("TOPLEFT", 16, -16)
    ui.empty:SetPoint("RIGHT", -16, 0)
    if ui.empty.SetWordWrap then ui.empty:SetWordWrap(true) end

    -- Header: "Members (N Online)" on the left, search on the right.
    ui.toolbar = CreateFrame("Frame", nil, f)
    local lr0 = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local host = lr0 and lr0.host
    if lr0 and lr0.memTitle and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.toolbar, f, {
            x = lr0.memTitle.x, y = (lr0.host and lr0.host.y) or lr0.memTitle.y,
            w = (lr0.host and lr0.host.w) or 662, h = 32,
        }, host)
    else
        ui.toolbar:SetPoint("TOPLEFT", 0, 0)
        ui.toolbar:SetPoint("TOPRIGHT", 0, 0)
        ui.toolbar:SetHeight(32)
    end

    ui.memTitle = C.Label(f, L.MEMBERS_TITLE or "Members", "title", Theme.Color.goldBright)
    if lr0 and lr0.memTitle and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.memTitle, f, lr0.memTitle, host)
    else
        ui.memTitle:SetPoint("TOPLEFT", ui.toolbar, "TOPLEFT", 4, -4)
    end
    local titleIco = ui.toolbar:CreateTexture(nil, "ARTWORK")
    titleIco:SetSize(24, 24)
    titleIco:SetPoint("RIGHT", ui.memTitle, "LEFT", -4, 0)
    if titleIco.SetTexture then pcall(titleIco.SetTexture, titleIco, Theme.Icon("nav_members")) end
    ui.subtitle = C.Label(ui.toolbar, (GW.L.UI_12D36198EF23 or "Guild roster, ranks, and member details."), "help", Theme.Color.white)
    ui.subtitle:SetPoint("TOPLEFT", ui.memTitle, "BOTTOMLEFT", 0, 2)
    C.SetShown(ui.subtitle, false)

    ui.searchBox = C.EditBox(f, 168, 22, 60)
    if lr0 and lr0.memSearch and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.searchBox, f, lr0.memSearch, host)
    else
        ui.searchBox:SetPoint("TOPRIGHT", ui.toolbar, "TOPRIGHT", 0, -4)
    end
    ui.searchBox:SetScript("OnTextChanged", function()
        ui.search = ui.searchBox:GetText() or ""
        ui.page = 1
        Members.RefreshList(ui)
    end)
    ui.searchBox:SetScript("OnEnterPressed", function(self)
        if self.ClearFocus then self:ClearFocus() end
    end)
    ui.searchCap = C.Label(ui.searchBox, L.MEMBERS_SEARCH or "Search members…", "help", Theme.Color.dimGold)
    ui.searchCap:SetPoint("LEFT", ui.searchBox, "LEFT", 22, 0)
    -- Hide the placeholder when the user types.
    local _onTxt = ui.searchBox:GetScript("OnTextChanged")
    ui.searchBox:SetScript("OnTextChanged", function(self, ...)
        local txt = self:GetText() or ""
        C.SetShown(ui.searchCap, txt == "")
        if _onTxt then _onTxt(self, ...) end
    end)
    ui.onlineOnly = false
    ui.rank = nil
    ui.sort = "name"
    ui.sortDir = "asc"
    ui.page = 1
    ui.pageSize = DEFAULT_PAGE or 12

    -- Online-only filter, left of the search box.
    ui.onlineCheck = C.Check(f, L.SORT_ONLINE or L.FILTER_ONLINE or "Online", function(on)
        ui.onlineOnly = on and true or false
        ui.page = 1
        Members.RefreshList(ui)
    end)
    if ui.onlineCheck.SetSize then ui.onlineCheck:SetSize(120, 22) end
    if C.SetTooltip then
        C.SetTooltip(ui.onlineCheck, L.FILTER_ONLINE or "Online only")
    end
    if lr0 and lr0.memOnline and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.onlineCheck, f, lr0.memOnline, host)
    else
        ui.onlineCheck:SetPoint("RIGHT", ui.searchBox, "LEFT", -8, 0)
    end

    -- Rank filter.
    ui.rankBtn = C.Dropdown(f, 110, function()
        local opts = { { id = "", label = L.FILTER_RANK or "All ranks" } }
        if GW.Data and GW.Data.Members and GW.Data.Members.Ranks then
            local ranks = GW.Data.Members.Ranks() or {}
            local i
            for i = 1, #ranks do
                opts[#opts + 1] = { id = ranks[i].name, label = ranks[i].name }
            end
        end
        return opts
    end, function(id)
        if not id or id == "" then
            ui.rank = nil
        else
            ui.rank = id
        end
        ui.page = 1
        Members.RefreshList(ui)
    end)
    if ui.rankBtn.SetSelected then
        ui.rankBtn:SetSelected("", L.FILTER_RANK or "All ranks")
    end
    if lr0 and lr0.memRank and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.rankBtn, f, lr0.memRank, host)
    else
        ui.rankBtn:SetPoint("RIGHT", ui.onlineCheck, "LEFT", -8, 0)
    end
    -- Older RefreshList Show/Hide calls used a sort button; headers
    -- now do the sorting. Keep a harmless handle.
    ui.sortBtn = ui.rankBtn

    -- Column headers (clickable to sort)
    ui.headerBar = CreateFrame("Frame", nil, f)
    local memW = (lr0 and lr0.memHeaders and lr0.memHeaders.w) or 440
    ui.headerBar:SetSize(memW, 20)
    -- The roster uses the same violet-and-gold hierarchy as the detail panel.
    local bg = ui.headerBar:CreateTexture(nil, "BACKGROUND")
    Theme.SetColorTexture(bg, Theme.Color.plumHeader or Theme.Color.black, 0.9)
    bg:SetAllPoints()
    local hdrRule = Theme.GiltRule(ui.headerBar, 4, "ARTWORK", 1)
    hdrRule:SetPoint("TOPLEFT", ui.headerBar, "BOTTOMLEFT", 0, 2)
    hdrRule:SetPoint("TOPRIGHT", ui.headerBar, "BOTTOMRIGHT", 0, 2)
    ui.headerRule = hdrRule
    ui.headerFS = {}
    ui.headerHit = {}
    local function col(key, x, text)
        local hit = CreateFrame("Button", nil, ui.headerBar)
        hit:SetPoint("LEFT", ui.headerBar, "LEFT", x, 0)
        hit:SetSize((COLW[key] or 60), 20)
        if hit.EnableMouse then hit:EnableMouse(true) end
        local hhl = hit:CreateTexture(nil, "HIGHLIGHT")
        hhl:SetAllPoints()
        Theme.NativeHighlight(hhl, 0.45)
        if hit.RegisterForClicks then
            pcall(hit.RegisterForClicks, hit, "LeftButtonUp")
        end
        hit:SetScript("OnClick", function()
            local field = sortFieldOf(key)
            if ui.sort == field then
                ui.sortDir = (ui.sortDir == "desc") and "asc" or "desc"
            else
                ui.sort = field
                ui.sortDir = defaultSortDir(field)
            end
            ui.page = 1
            Members.RefreshList(ui)
            Members.PaintHeaders(ui)
        end)
        local fs = C.Label(hit, text, "help", Theme.Color.gold)
        placeHeader(key, hit, fs, ui.headerBar)
        ui.headerFS[key] = fs
        ui.headerHit[key] = hit
        return fs
    end
    col("name",   COL.name,   L.COL_NAME)
    col("rank",   COL.rank,   L.COL_RANK)
    col("icon",   COL.icon,   L.COL_CLASS)
    col("level",  COL.level,  L.COL_LV or L.COL_LEVEL or "Lv")
    col("zone",   COL.zone,   L.COL_ZONE or "Zone")
    col("status", COL.status, L.COL_STATUS)
    ui.headers = ui.headerBar
    Members.PaintHeaders(ui)

    local listW = (lr0 and lr0.memList and lr0.memList.w) or 440
    local listH = (lr0 and lr0.memList and lr0.memList.h) or 278
    local rowH = math.floor(listH / (ui.pageSize or 8))
    if rowH < 24 then rowH = 24 end
    ui.list = C.VirtualList(f, listW, listH, rowH, function(row, mem, index)
        local current = ui._member
        local selected = current and ((current.guid and current.guid == mem.guid) or current.name == mem.name)
        renderRow(row, mem, index, selected)
    end, function(mem)
        Members.ShowDetail(ui, mem)
    end)
    if GW.Lita and GW.Lita.HomePanel then
        for _, layer in ipairs({"gwWellBg", "gwWellFill", "gwWellBorder"}) do
            C.SetShown(ui.list[layer], false)
        end
        GW.Lita.HomePanel(ui.list, 15)
    end
    if lr0 and lr0.memList and lr0.memHeaders and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.headerBar, f, lr0.memHeaders, host)
        GW.Layout.ApplyPoint(ui.list, f, lr0.memList, host)
    else
        ui.headerBar:SetPoint("TOPLEFT", ui.toolbar, "BOTTOMLEFT", 0, -4)
        ui.list:SetPoint("TOPLEFT", ui.headerBar, "BOTTOMLEFT", 0, -2)
    end

    ui.footer = C.Label(f, "", "help", Theme.Color.gold)
    if lr0 and lr0.memFooter and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.footer, f, lr0.memFooter, host)
    else
        ui.footer:SetPoint("TOPLEFT", ui.list, "BOTTOMLEFT", 0, -4)
    end

    ui.pager = C.Pager(f, function(page, pages)
        ui.page = page
        Members.RefreshList(ui)
    end)
    ui.pager:SetWidth(160)
    if lr0 and lr0.memPager and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.pager, f, lr0.memPager, host)
    else
        ui.pager:SetPoint("TOPRIGHT", ui.list, "BOTTOMRIGHT", 0, -2)
    end

    ui.none = C.Label(f, L.EMPTY_ROSTER, "body", Theme.Color.white)
    ui.none:SetPoint("CENTER", ui.list, "CENTER", 0, 0)

    -- Member detail: INSIDE the window, on the right, a gold-bordered
    -- black panel (not a separate pop-out LITA frame).
    ui.detail = CreateFrame("Frame", nil, f)
    local pr0 = lr0 and lr0.memDetail
    ui.detail:SetSize((pr0 and pr0.w) or 214, (pr0 and pr0.h) or 320)
    if Theme.ApplyInset then Theme.ApplyInset(ui.detail) end
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(ui.detail, 18) end
    if pr0 and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.detail, f, pr0, host)
    else
        ui.detail:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -32)
    end
    ui.detail:Hide()
    ui.detailPrompt = CreateFrame("Frame", nil, f)
    ui.detailPrompt:SetAllPoints(ui.detail)
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(ui.detailPrompt, 18)
    elseif Theme.ApplyInset then Theme.ApplyInset(ui.detailPrompt) end
    local emblem = ui.detailPrompt:CreateTexture(nil, "ARTWORK")
    emblem:SetSize(46, 46)
    emblem:SetPoint("BOTTOM", ui.detailPrompt, "CENTER", 0, 33)
    emblem:SetTexture(Theme.Icon("nav_members"))
    local promptTitle = C.Label(ui.detailPrompt, L.DETAIL_TITLE or "Member details", "title", Theme.Color.goldBright)
    promptTitle:SetPoint("TOP", emblem, "BOTTOM", 0, -14)
    promptTitle:SetJustifyH("CENTER")
    local promptText = C.Label(ui.detailPrompt, L.DETAIL_EMPTY or "Select a member to see their details.", "body", Theme.Color.white)
    promptText:SetPoint("TOP", promptTitle, "BOTTOM", 0, -10)
    promptText:SetPoint("LEFT", ui.detailPrompt, "LEFT", 20, 0)
    promptText:SetPoint("RIGHT", ui.detailPrompt, "RIGHT", -20, 0)
    promptText:SetJustifyH("CENTER")
    promptText:SetWordWrap(true)
    ui.detailPrompt:Hide()

    -- Close sits on the inner rail, clear of this panel's corner gem.
    ui.dClose = C.CloseButton(ui.detail, function()
        Members.ShowDetail(ui, nil)
    end)
    -- In-window panel has no close X; selecting another row or leaving
    -- the tab is enough. Keep the button hidden so ShowDetail is safe.
    C.SetShown(ui.dClose, false)

    -- Content host, inside the 12px gold inset trim.
    ui.dInner = CreateFrame("Frame", nil, ui.detail)
    ui.dInner:SetPoint("TOPLEFT", 18, -18)
    ui.dInner:SetPoint("BOTTOMRIGHT", -18, 18)
    local portraitBand = ui.dInner:CreateTexture(nil, "BACKGROUND")
    portraitBand:SetPoint("TOPLEFT")
    portraitBand:SetPoint("TOPRIGHT")
    portraitBand:SetHeight(82)
    portraitBand:SetTexture(Theme.Media("sanctum_row_shade"))
    portraitBand:SetAlpha(0.76)
    local portraitTrim = Theme.GiltRule(ui.dInner, 4, "ARTWORK", 1)
    portraitTrim:SetPoint("TOPLEFT", portraitBand, "BOTTOMLEFT", 0, 1)
    portraitTrim:SetPoint("TOPRIGHT", portraitBand, "BOTTOMRIGHT", 0, 1)

    -- Plaque already says "Member"; keep a hidden handle for the harness.
    ui.dHdr = C.Label(ui.dInner, L.DETAIL_TITLE or "Member", "section", Theme.Color.gold)
    C.SetShown(ui.dHdr, false)

    -- Class portrait (no ivory).
    ui.portrait = C.Portrait(ui.dInner, 56)
    ui.portrait:SetPoint("TOPLEFT", ui.dInner, "TOPLEFT", 0, 0)
    C.SetShown(ui.portrait, false)

    ui.dName = C.Label(ui.dInner, L.DETAIL_EMPTY, "section", Theme.Color.gold)
    ui.dName:SetPoint("TOPLEFT", ui.portrait, "TOPRIGHT", 14, -2)
    ui.dName:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    if ui.dName.SetHeight then ui.dName:SetHeight(22) end
    if ui.dName.SetWordWrap then ui.dName:SetWordWrap(false) end
    if ui.dName.SetJustifyH then ui.dName:SetJustifyH("LEFT") end

    ui.dMeta = C.Label(ui.dInner, "", "body", Theme.Color.white)
    ui.dMeta:SetPoint("TOPLEFT", ui.dName, "BOTTOMLEFT", 0, -6)
    ui.dMeta:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    if ui.dMeta.SetWordWrap then ui.dMeta:SetWordWrap(false) end
    if ui.dMeta.SetHeight then ui.dMeta:SetHeight(18) end
    if ui.dMeta.SetJustifyH then ui.dMeta:SetJustifyH("LEFT") end

    -- 0.1.0-alpha.33: gold label and white value share one line (the
    -- native character-sheet stat rhythm). Three stacked label/value
    -- pairs took ~160px and squeezed the notes to nothing; this takes
    -- ~72px and leaves the public/officer notes room to read.
    local KV_LABEL_W = 64
    local function kvRow(anchor, title, first)
        local lab = C.Label(ui.dInner, title, "label", Theme.Color.gold)
        lab:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, first and -10 or -6)
        if lab.SetWidth then lab:SetWidth(KV_LABEL_W) end
        if lab.SetHeight then lab:SetHeight(18) end
        if lab.SetWordWrap then lab:SetWordWrap(false) end
        if lab.SetJustifyH then lab:SetJustifyH("LEFT") end
        local val = C.Label(ui.dInner, "", "body", Theme.Color.white)
        val:SetPoint("TOPLEFT", lab, "TOPRIGHT", 6, 0)
        val:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
        if val.SetHeight then val:SetHeight(18) end
        if val.SetWordWrap then val:SetWordWrap(false) end
        if val.SetJustifyH then val:SetJustifyH("LEFT") end
        return lab, val
    end
    -- A spacer frame under the portrait/meta so the first row starts
    -- below whichever of those is lower (the 56-px portrait).
    local belowHead = CreateFrame("Frame", nil, ui.dInner)
    belowHead:SetPoint("TOPLEFT", ui.portrait, "BOTTOMLEFT", 0, 0)
    belowHead:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    belowHead:SetHeight(8)
    ui.dRankT,   ui.dRank   = kvRow(belowHead, L.COL_RANK or "Rank", true)
    ui.dZoneT,   ui.dZone   = kvRow(ui.dRankT, L.COL_ZONE or "Zone")
    ui.dStatusT, ui.dStatus = kvRow(ui.dZoneT, L.COL_STATUS or "Status")
    -- dStatus was previously a single gold line; it is now the value.

    -- Public and officer notes sit in a clipping host so a long note
    -- cannot push the private-note box into the action buttons.
    ui.notesHost = CreateFrame("Frame", nil, ui.dInner)
    ui.notesHost:SetPoint("TOPLEFT", ui.dStatusT, "BOTTOMLEFT", 0, -16)
    ui.notesHost:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    -- Bottom is set after the private-note label exists.
    if ui.notesHost.SetClipsChildren then pcall(ui.notesHost.SetClipsChildren, ui.notesHost, true) end

    ui.dPublicT = C.Label(ui.notesHost, L.PUBLIC_NOTE, "label", Theme.Color.gold)
    ui.dPublicT:SetPoint("TOPLEFT", 0, 0)
    -- Full-width title row so the Edit button sits at the right end,
    -- clear of the words (alpha.33; it used to cover them).
    ui.dPublicT:SetPoint("RIGHT", ui.notesHost, "RIGHT", 0, 0)
    if ui.dPublicT.SetJustifyH then ui.dPublicT:SetJustifyH("LEFT") end
    ui.dPublic = C.Label(ui.notesHost, L.NOTE_EMPTY, "body", Theme.Color.white)
    ui.dPublic:SetPoint("TOPLEFT", ui.dPublicT, "BOTTOMLEFT", 0, -4)
    ui.dPublic:SetPoint("RIGHT", 0, 0)
    if ui.dPublic.SetWordWrap then ui.dPublic:SetWordWrap(true) end
    if ui.dPublic.SetMaxLines then pcall(ui.dPublic.SetMaxLines, ui.dPublic, 3) end
    if ui.dPublic.SetJustifyV then ui.dPublic:SetJustifyV("TOP") end

    ui.dOfficerT = C.Label(ui.notesHost, L.OFFICER_NOTE, "label", Theme.Color.gold)
    ui.dOfficerT:SetPoint("TOPLEFT", ui.dPublic, "BOTTOMLEFT", 0, -10)
    ui.dOfficerT:SetPoint("RIGHT", ui.notesHost, "RIGHT", 0, 0)
    if ui.dOfficerT.SetJustifyH then ui.dOfficerT:SetJustifyH("LEFT") end
    ui.dOfficer = C.Label(ui.notesHost, L.NOTE_EMPTY, "body", Theme.Color.white)
    ui.dOfficer:SetPoint("TOPLEFT", ui.dOfficerT, "BOTTOMLEFT", 0, -4)
    ui.dOfficer:SetPoint("RIGHT", 0, 0)
    if ui.dOfficer.SetWordWrap then ui.dOfficer:SetWordWrap(true) end
    if ui.dOfficer.SetMaxLines then pcall(ui.dOfficer.SetMaxLines, ui.dOfficer, 3) end
    if ui.dOfficer.SetJustifyV then ui.dOfficer:SetJustifyV("TOP") end

    -- Click-to-edit for native public and officer notes, gated by the
    -- actual Can* flags (a member may also try to edit their own public
    -- note). The edit box replaces the label so the panel does not grow.
    ui.dPublicEdit = C.EditBox(ui.notesHost, 180, 44, 200)
    ui.dPublicEdit:SetMultiLine(true)
    ui.dPublicEdit:SetPoint("TOPLEFT", ui.dPublicT, "BOTTOMLEFT", 0, -2)
    ui.dPublicEdit:SetPoint("RIGHT", 0, 0)
    ui.dPublicEdit:SetHeight(36)
    C.SetShown(ui.dPublicEdit, false)
    ui.dPublicSave = C.Button(ui.notesHost, L.NOTE_SAVE, 110, 20, function()
        local mem = ui._member
        if not mem or not mem.index then return end
        local ctx = { playerName = GW.Compat.GetPlayerName() }
        local allowOwn = GW.Permissions.CanEditThisPublicNote(mem, ctx)
        local ok, reason = GW.Compat.SetPublicNote(mem.index, ui.dPublicEdit:GetText(), allowOwn)
        if ok then
            ui._editingPublic = false
            GW.Print(L.PUBLIC_NOTE_SAVED)
            Members.Refresh(ui)
        elseif reason == "denied" then
            GW.Print(L.PUBLIC_NOTE_DENIED)
        else
            GW.Print(L.PUBLIC_NOTE_FAILED)
        end
    end)
    ui.dPublicSave:SetPoint("TOPLEFT", ui.dPublicEdit, "BOTTOMLEFT", 0, -4)
    C.SetShown(ui.dPublicSave, false)
    local function beginPublicEdit()
        if not ui._canEditPublic then return end
        ui._editingPublic = true
        C.SetShown(ui.dPublic, false)
        C.SetShown(ui.dPublicHit, false)
        C.SetShown(ui.dPublicEditBtn, false)
        C.SetShown(ui.dPublicEdit, true)
        C.SetShown(ui.dPublicSave, true)
        ui.dOfficerT:ClearAllPoints()
        ui.dOfficerT:SetPoint("TOPLEFT", ui.dPublicSave, "BOTTOMLEFT", 0, -8)
        ui.dPublicEdit:SetFocus()
    end
    ui.dPublicEditBtn = C.Button(ui.notesHost, L.NOTE_EDIT, 60, 18, beginPublicEdit)
    ui.dPublicEditBtn:SetPoint("TOPRIGHT", ui.dPublicT, "TOPRIGHT", 0, 2)
    C.SetShown(ui.dPublicEditBtn, false)
    C.SetTooltip(ui.dPublicEditBtn, L.TIP_PUBLIC_NOTE)
    -- Invisible Frame over the text (FontStrings cannot take mouse in-game).
    ui.dPublicHit = CreateFrame("Frame", nil, ui.notesHost)
    ui.dPublicHit:SetPoint("TOPLEFT", ui.dPublic, "TOPLEFT", 0, 0)
    ui.dPublicHit:SetPoint("TOPRIGHT", ui.dPublic, "TOPRIGHT", 0, 0)
    ui.dPublicHit:SetHeight(40)
    ui.dPublicHit:EnableMouse(true)
    ui.dPublicHit:SetScript("OnMouseUp", beginPublicEdit)
    C.SetTooltip(ui.dPublicHit, L.TIP_PUBLIC_NOTE)

    ui.dOfficerEdit = C.EditBox(ui.notesHost, 180, 44, 200)
    ui.dOfficerEdit:SetMultiLine(true)
    ui.dOfficerEdit:SetPoint("TOPLEFT", ui.dOfficerT, "BOTTOMLEFT", 0, -2)
    ui.dOfficerEdit:SetPoint("RIGHT", 0, 0)
    ui.dOfficerEdit:SetHeight(36)
    C.SetShown(ui.dOfficerEdit, false)
    ui.dOfficerSave = C.Button(ui.notesHost, L.NOTE_SAVE, 110, 20, function()
        local mem = ui._member
        if not mem or not mem.index then return end
        local ok, reason = GW.Compat.SetOfficerNote(mem.index, ui.dOfficerEdit:GetText())
        if ok then
            ui._editingOfficer = false
            GW.Print(L.OFFICER_NOTE_SAVED)
            Members.Refresh(ui)
        elseif reason == "denied" then
            GW.Print(L.OFFICER_NOTE_DENIED)
        else
            GW.Print(L.OFFICER_NOTE_FAILED)
        end
    end)
    ui.dOfficerSave:SetPoint("TOPLEFT", ui.dOfficerEdit, "BOTTOMLEFT", 0, -4)
    C.SetShown(ui.dOfficerSave, false)
    local function beginOfficerEdit()
        if not ui._canEditOfficer then return end
        ui._editingOfficer = true
        C.SetShown(ui.dOfficer, false)
        C.SetShown(ui.dOfficerHit, false)
        C.SetShown(ui.dOfficerEditBtn, false)
        C.SetShown(ui.dOfficerEdit, true)
        C.SetShown(ui.dOfficerSave, true)
        ui.dOfficerEdit:SetFocus()
    end
    ui.dOfficerEditBtn = C.Button(ui.notesHost, L.NOTE_EDIT, 60, 18, beginOfficerEdit)
    ui.dOfficerEditBtn:SetPoint("TOPRIGHT", ui.dOfficerT, "TOPRIGHT", 0, 2)
    C.SetShown(ui.dOfficerEditBtn, false)
    C.SetTooltip(ui.dOfficerEditBtn, L.TIP_OFFICER_NOTE)
    ui.dOfficerHit = CreateFrame("Frame", nil, ui.notesHost)
    ui.dOfficerHit:SetPoint("TOPLEFT", ui.dOfficer, "TOPLEFT", 0, 0)
    ui.dOfficerHit:SetPoint("TOPRIGHT", ui.dOfficer, "TOPRIGHT", 0, 0)
    ui.dOfficerHit:SetHeight(40)
    ui.dOfficerHit:EnableMouse(true)
    ui.dOfficerHit:SetScript("OnMouseUp", beginOfficerEdit)
    C.SetTooltip(ui.dOfficerHit, L.TIP_OFFICER_NOTE)

    -- Action buttons first, pinned to the bottom of the panel, so the
    -- private-note editor can sit in a fixed band above them.
    ui.btnWhisper = C.Button(ui.detail, L.WHISPER, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local ok = GW.Compat.OpenWhisper(mem.name)
        if not ok then
            GW.Print(string.format(L.WHISPER_FAIL, mem.shortName or mem.name))
        end
    end)
    ui.btnWhisper:SetPoint("BOTTOMLEFT", ui.dInner, "BOTTOMLEFT", 0, 0)

    ui.btnInvite = C.Button(ui.detail, L.INVITE, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local ok, reason = GW.Compat.InviteToGroup(mem.name)
        if not ok then
            if reason == "combat" then GW.Print(L.INVITE_COMBAT) else GW.Print(L.INVITE_FAIL) end
        end
    end)
    ui.btnInvite:SetPoint("LEFT", ui.btnWhisper, "RIGHT", 6, 0)

    ui.btnInspect = C.Button(ui.detail, L.INSPECT, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local tname = GW.Compat.TargetName()
        local _, short = GW.Compat.SplitQualifiedName(mem.name)
        if not tname or (tname ~= mem.shortName and tname ~= short and tname ~= mem.name) then
            GW.Print(L.INSPECT_NEED_TARGET)
            return
        end
        local ok, reason = GW.Compat.Inspect("target")
        if not ok then
            if reason == "combat" then GW.Print(L.INSPECT_COMBAT) else GW.Print(L.INSPECT_NEED_TARGET) end
        end
    end)
    ui.btnInspect:SetPoint("LEFT", ui.btnInvite, "RIGHT", 6, 0)
    C.SetTooltip(ui.btnWhisper, L.TIP_WHISPER)
    C.SetTooltip(ui.btnInvite, L.TIP_INVITE)
    C.SetTooltip(ui.btnInspect, L.TIP_INSPECT)

    -- Native roster management, shown only when the player actually
    -- has the matching permission. Remove asks for confirmation.
    ui.btnPromote = C.Button(ui.detail, L.PROMOTE, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local ok, reason = GW.Compat.Promote(mem.name)
        if ok then
            GW.Print(string.format(L.PROMOTE_OK, mem.shortName or mem.name))
            GW.Compat.RequestRoster()
        else
            if reason == "denied" then GW.Print(L.PROMOTE_DENIED)
            else GW.Print(string.format(L.PROMOTE_FAIL, mem.shortName or mem.name)) end
        end
    end)
    ui.btnPromote:SetPoint("BOTTOMLEFT", ui.btnWhisper, "TOPLEFT", 0, 12)
    C.SetTooltip(ui.btnPromote, L.TIP_PROMOTE)

    ui.btnDemote = C.Button(ui.detail, L.DEMOTE, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local ok, reason = GW.Compat.Demote(mem.name)
        if ok then
            GW.Print(string.format(L.DEMOTE_OK, mem.shortName or mem.name))
            GW.Compat.RequestRoster()
        else
            if reason == "denied" then GW.Print(L.DEMOTE_DENIED)
            else GW.Print(string.format(L.DEMOTE_FAIL, mem.shortName or mem.name)) end
        end
    end)
    ui.btnDemote:SetPoint("LEFT", ui.btnPromote, "RIGHT", 6, 0)
    C.SetTooltip(ui.btnDemote, L.TIP_DEMOTE)

    ui.btnRemove = C.Button(ui.detail, L.REMOVE, 72, 24, function()
        local mem = ui._member
        if not mem then return end
        local who = mem.shortName or mem.name
        C.Confirm(
            L.REMOVE_CONFIRM_TITLE,
            string.format(L.REMOVE_CONFIRM, who),
            L.CONFIRM_YES, L.CONFIRM_NO,
            function()
                local ok, reason = GW.Compat.RemoveFromGuild(mem.name)
                if ok then
                    GW.Print(string.format(L.REMOVE_OK, who))
                    GW.Compat.RequestRoster()
                    Members.ShowDetail(ui, nil)
                    Members.RefreshList(ui)
                else
                    if reason == "denied" then GW.Print(L.REMOVE_DENIED)
                    else GW.Print(string.format(L.REMOVE_FAIL, who)) end
                end
            end
        )
    end, "crimson")
    ui.btnRemove:SetPoint("LEFT", ui.btnDemote, "RIGHT", 6, 0)
    C.SetTooltip(ui.btnRemove, L.TIP_REMOVE)

    ui.dPrivateSave = C.Button(ui.detail, L.NOTE_SAVE, 120, 24, function()
        local mem = ui._member
        if not mem then return end
        local key = GW.Identity.GuildKey()
        if not key then return end
        GW.Storage.SetPrivateNote(key, mem, ui.dPrivateEdit:GetText())
        ui._privateDirty = false
        GW.Print(L.NOTE_SAVED)
    end)
    ui.dPrivateSave:SetPoint("BOTTOMLEFT", ui.btnPromote, "TOPLEFT", 0, 14)

    -- Fixed-height, clipped private-note box. Text that is longer than
    -- the box scrolls/clips inside the rim; it cannot overflow onto
    -- the buttons.
    ui.dPrivateEdit = C.EditBox(ui.detail, 200, 56, 500)
    ui.dPrivateEdit:SetMultiLine(true)
    local privateEdit = ui.dPrivateEdit:GetEditBox()
    if privateEdit.HookScript then privateEdit:HookScript("OnTextChanged", function(_, userInput)
        if userInput then ui._privateDirty = true end
    end) end
    ui.dPrivateEdit:SetPoint("BOTTOMLEFT", ui.dPrivateSave, "TOPLEFT", 0, 10)
    ui.dPrivateEdit:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    ui.dPrivateEdit:SetHeight(56)
    if ui.dPrivateEdit.SetClipsChildren then pcall(ui.dPrivateEdit.SetClipsChildren, ui.dPrivateEdit, true) end

    ui.dPrivateHelp = C.Label(ui.detail, L.PRIVATE_NOTE_HELP, "help", Theme.Color.white)
    ui.dPrivateHelp:SetPoint("BOTTOMLEFT", ui.dPrivateEdit, "TOPLEFT", 0, 8)
    ui.dPrivateHelp:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)
    if ui.dPrivateHelp.SetWordWrap then ui.dPrivateHelp:SetWordWrap(true) end
    if ui.dPrivateHelp.SetMaxLines then pcall(ui.dPrivateHelp.SetMaxLines, ui.dPrivateHelp, 2) end
    if ui.dPrivateHelp.SetJustifyV then ui.dPrivateHelp:SetJustifyV("BOTTOM") end

    ui.dPrivateT = C.Label(ui.detail, L.PERSONAL_NOTE or "Personal note", "label", Theme.Color.gold)
    ui.dPrivateT:SetPoint("BOTTOMLEFT", ui.dPrivateHelp, "TOPLEFT", 0, 8)
    ui.dPrivateT:SetPoint("RIGHT", ui.dInner, "RIGHT", 0, 0)

    ui.notesHost:SetPoint("BOTTOMLEFT", ui.dPrivateT, "TOPLEFT", 0, 10)
    ui.notesHost:SetPoint("BOTTOMRIGHT", ui.dPrivateT, "TOPRIGHT", 0, 10)

    f.ui = ui
    Members.ShowDetail(ui, nil)
    return f
end

function Members.ShowDetail(ui, mem)
    local guild = GW.Identity.GuildKey()
    local same = ui._member and mem and ui._member.name == mem.name and ui._draftGuild == guild
    if not same then
        ui._editingPublic, ui._editingOfficer, ui._privateDirty = false, false, false
        if ui.dPublicEdit then ui.dPublicEdit:ClearFocus() end
        if ui.dOfficerEdit then ui.dOfficerEdit:ClearFocus() end
        if ui.dPrivateEdit then ui.dPrivateEdit:ClearFocus() end
    end
    ui._draftGuild = guild
    ui._member = mem
    C.SetShown(ui.detailPrompt, mem == nil and GW.Compat.IsInGuild())
    if ui.detail then
        if mem then
            if ui.detail.Show then ui.detail:Show() end
        else
            if ui.detail.Hide then ui.detail:Hide() end
        end
    end
    if not mem then
        if ui.portrait then
            if ui.portrait.SetMember then ui.portrait:SetMember({}) end
            C.SetShown(ui.portrait, false)
        end
        Theme.SetText(ui.dName, L.DETAIL_EMPTY, "section")
        Theme.SetText(ui.dMeta, "", "body")
        if ui.dRank then Theme.SetText(ui.dRank, "", "body") end
        if ui.dZone then Theme.SetText(ui.dZone, "", "body") end
        Theme.SetText(ui.dStatus, "", "body")
        Theme.SetText(ui.dPublic, L.NOTE_EMPTY, "body")
        Theme.SetText(ui.dOfficer, L.NOTE_EMPTY, "body")
        ui.dPrivateEdit:SetText("")
        ui._canEditPublic = false
        ui._canEditOfficer = false
        C.SetShown(ui.dPublic, true)
        C.SetShown(ui.dPublicEdit, false)
        C.SetShown(ui.dPublicSave, false)
        C.SetShown(ui.dPublicEditBtn, false)
        C.SetShown(ui.dPublicHit, false)
        C.SetShown(ui.dOfficer, true)
        C.SetShown(ui.dOfficerEdit, false)
        C.SetShown(ui.dOfficerSave, false)
        C.SetShown(ui.dOfficerEditBtn, false)
        C.SetShown(ui.dOfficerHit, false)
        ui.dOfficerT:ClearAllPoints()
        ui.dOfficerT:SetPoint("TOPLEFT", ui.dPublic, "BOTTOMLEFT", 0, -10)
        ui.btnWhisper:SetEnabledLook(false)
        ui.btnInvite:SetEnabledLook(false)
        ui.btnInspect:SetEnabledLook(false)
        C.SetShown(ui.btnPromote, false)
        C.SetShown(ui.btnDemote, false)
        C.SetShown(ui.btnRemove, false)
        return
    end
    local title = mem.shortName or mem.name or ""
    if mem.realm then title = title .. " - " .. mem.realm end
    if ui.portrait then
        C.SetShown(ui.portrait, true)
        if ui.portrait.SetMember then ui.portrait:SetMember(mem) end
    end
    Theme.SetText(ui.dName, title, "section")
    local r, g, b = GW.Compat.ClassColor(mem.classFile)
    if ui.dName.SetTextColor then pcall(ui.dName.SetTextColor, ui.dName, r, g, b, 1) end

    local meta = "Level " .. tostring(mem.level or "?")
    if mem.class then meta = meta .. "  " .. mem.class end
    Theme.SetText(ui.dMeta, meta, "body")
    if ui.dRank then
        Theme.SetText(ui.dRank, mem.rank or "", "body")
        Theme.SetTextColor(ui.dRank, Theme.Color.white)
    end
    if ui.dZone then
        Theme.SetText(ui.dZone, mem.zone or mem.area or "", "body")
        Theme.SetTextColor(ui.dZone, Theme.Color.white)
    end

    if mem.online then
        local st = L.ONLINE or "Online"
        if mem.isMobile then st = st .. "  ·  " .. (L.MOBILE or "Mobile") end
        if mem.away or mem.isAFK then st = L.AWAY or st end
        Theme.SetText(ui.dStatus, st, "body")
        Theme.SetTextColor(ui.dStatus, { r, g, b })
    else
        local last = GW.Compat.FormatLastOnline and GW.Compat.FormatLastOnline(mem)
        if last then
            Theme.SetText(ui.dStatus, string.format(L.LAST_ONLINE, last), "body")
        else
            Theme.SetText(ui.dStatus, L.OFFLINE or L.LAST_ONLINE_UNKNOWN or "Offline", "body")
        end
        Theme.SetTextColor(ui.dStatus, Theme.Color.silverBright or Theme.Color.white)
    end
    if ui.dStatusT then
        Theme.SetText(ui.dStatusT, L.COL_STATUS or "Status", "label")
        Theme.SetTextColor(ui.dStatusT, Theme.Color.gold)
    end

    local pub = mem.publicNote
    local pubRaw = (type(pub) == "string" and pub) or ""
    if pubRaw == "" then pub = L.NOTE_EMPTY else pub = pubRaw end
    Theme.SetText(ui.dPublic, pub, "body")
    if not ui._editingPublic then setEditText(ui.dPublicEdit, pubRaw) end
    local ctx = { playerName = GW.Compat.GetPlayerName() }
    ui._canEditPublic = GW.Permissions.CanEditThisPublicNote(mem, ctx)
    ui._editingPublic = ui._editingPublic and ui._canEditPublic
    C.SetShown(ui.dPublic, not ui._editingPublic)
    C.SetShown(ui.dPublicEdit, ui._editingPublic)
    C.SetShown(ui.dPublicSave, ui._editingPublic)
    C.SetShown(ui.dPublicEditBtn, ui._canEditPublic and not ui._editingPublic)
    C.SetShown(ui.dPublicHit, ui._canEditPublic and not ui._editingPublic)
    ui.dOfficerT:ClearAllPoints()
    ui.dOfficerT:SetPoint("TOPLEFT", ui._editingPublic and ui.dPublicSave or ui.dPublic, "BOTTOMLEFT", 0, -10)

    if GW.Permissions.CanViewOfficerNotes() then
        local off = mem.officerNote
        local offRaw = (type(off) == "string" and off) or ""
        if offRaw == "" then off = L.NOTE_EMPTY else off = offRaw end
        Theme.SetText(ui.dOfficer, off, "body")
        Theme.SetText(ui.dOfficerT, L.OFFICER_NOTE, "label")
        if not ui._editingOfficer then setEditText(ui.dOfficerEdit, offRaw) end
        ui._canEditOfficer = GW.Permissions.CanEditOfficerNote()
    else
        Theme.SetText(ui.dOfficer, L.OFFICER_HIDDEN, "body")
        setEditText(ui.dOfficerEdit, "")
        ui._canEditOfficer = false
    end
    ui._editingOfficer = ui._editingOfficer and ui._canEditOfficer
    C.SetShown(ui.dOfficer, not ui._editingOfficer)
    C.SetShown(ui.dOfficerEdit, ui._editingOfficer)
    C.SetShown(ui.dOfficerSave, ui._editingOfficer)
    C.SetShown(ui.dOfficerEditBtn, ui._canEditOfficer and not ui._editingOfficer)
    C.SetShown(ui.dOfficerHit, ui._canEditOfficer and not ui._editingOfficer)

    local key = GW.Identity.GuildKey()
    local note = ""
    if key then note = GW.Storage.GetPrivateNote(key, mem) end
    if not ui._privateDirty then setEditText(ui.dPrivateEdit, note) end

    -- Do not invite yourself.
    local selfName = GW.Compat.GetPlayerName()
    local isSelf = false
    if selfName and mem and GW.Compat.NamesEqual then
        isSelf = GW.Compat.NamesEqual(selfName, mem.shortName)
            or GW.Compat.NamesEqual(selfName, mem.name)
    elseif selfName and mem then
        isSelf = selfName == mem.shortName or selfName == mem.name
    end
    ui.btnWhisper:SetEnabledLook(not isSelf)
    ui.btnInvite:SetEnabledLook(not isSelf and not GW.Compat.InCombat())
    ui.btnInspect:SetEnabledLook(not isSelf)

    -- Native rank actions: only the buttons the player may actually use.
    local canP = (not isSelf) and GW.Permissions.CanPromote()
    local canD = (not isSelf) and GW.Permissions.CanDemote()
    local canR = (not isSelf) and GW.Permissions.CanRemove()
    C.SetShown(ui.btnPromote, canP)
    C.SetShown(ui.btnDemote, canD)
    C.SetShown(ui.btnRemove, canR)
    if canP then ui.btnPromote:SetEnabledLook(true) end
    if canD then ui.btnDemote:SetEnabledLook(true) end
    if canR then ui.btnRemove:SetEnabledLook(true) end
    -- When the manage row is hidden, the private-note save sits above whisper.
    if canP or canD or canR then
        ui.dPrivateSave:ClearAllPoints()
        ui.dPrivateSave:SetPoint("BOTTOMLEFT", ui.btnPromote, "TOPLEFT", 0, 14)
    else
        ui.dPrivateSave:ClearAllPoints()
        ui.dPrivateSave:SetPoint("BOTTOMLEFT", ui.btnWhisper, "TOPLEFT", 0, 14)
    end
end

function Members.RefreshList(ui)
    if not ui then return end
    COL, COLW, DEFAULT_PAGE = colGeom()
    if ui.pageSize == nil then ui.pageSize = DEFAULT_PAGE end
    local inGuild = GW.Compat.IsInGuild()
    C.SetShown(ui.empty, not inGuild)
    C.SetShown(ui.toolbar, inGuild)
    C.SetShown(ui.memTitle, inGuild)
    C.SetShown(ui.searchBox, inGuild)
    C.SetShown(ui.onlineCheck, inGuild)
    C.SetShown(ui.rankBtn, inGuild)
    C.SetShown(ui.headers, inGuild)
    C.SetShown(ui.list, inGuild)
    C.SetShown(ui.footer, inGuild)
    C.SetShown(ui.pager, inGuild)
    if not inGuild then C.SetShown(ui.detail, false) end
    C.SetShown(ui.detailPrompt, inGuild and not ui._member)
    local _, nOnline = GW.Data.Members.Count()
    if ui.memTitle then
        Theme.SetText(ui.memTitle, string.format(L.MEMBERS_ONLINE_N or "Members  (%d Online)", nOnline or 0), "title")
        Theme.SetTextColor(ui.memTitle, Theme.Color.goldBright)
    end
    -- The pop-out is shown only by ShowDetail when a member is selected
    -- AND the Members tab is up. Do not force it on just because we
    -- are in a guild — that left an empty "?" panel on every tab.
    if not inGuild then
        Theme.SetText(ui.empty, L.EMPTY_NO_GUILD, "body")
        C.SetShown(ui.none, false)
        Members.ShowDetail(ui, nil)
        return
    end
    local list = GW.Data.Members.Query({
        search = ui.search,
        onlineOnly = ui.onlineOnly,
        rank = ui.rank,
        sort = ui.sort,
        sortDir = ui.sortDir,
    }) or {}
    local pageSize = ui.pageSize or 8
    local total = #list
    local pages = math.floor((total + pageSize - 1) / pageSize)
    if pages < 1 then pages = 1 end
    local page = ui.page or 1
    if page > pages then page = pages end
    if page < 1 then page = 1 end
    ui.page = page
    local first = (page - 1) * pageSize + 1
    local last = first + pageSize - 1
    if last > total then last = total end
    local slice, i = {}, first
    if first <= last then
        for i = first, last do
            slice[#slice + 1] = list[i]
        end
    end
    ui.list:SetData(slice)
    C.SetShown(ui.none, total == 0)
    if ui.pager then
        C.SetShown(ui.pager, total > 0)
        if ui.pager.SetPage then ui.pager:SetPage(page, pages) end
    end
    if ui.footer then
        local shown = #slice
        Theme.SetText(ui.footer, string.format(L.SHOWING_FMT or "Showing %d of %d", shown, total), "help")
    end
    -- If a member is selected, refresh their detail from the new roster
    -- (online/offline, zone, notes). If filters hid them, still look
    -- them up unfiltered so the panel stays correct. If they left the
    -- guild, close the panel.
    if ui._member then
        local i, found
        for i = 1, #list do
            local m = list[i]
            if (m.guid and ui._member.guid and m.guid == ui._member.guid)
                or (m.name == ui._member.name) then
                found = m
                break
            end
        end
        if not found and GW.Data.Members.Get then
            found = GW.Data.Members.Get(ui._member.guid or ui._member.name)
        end
        Members.ShowDetail(ui, found)
    elseif total == 0 then
        Members.ShowDetail(ui, nil)
    end
    if ui.list.Refresh then ui.list:Refresh() end
    Members.PaintHeaders(ui)
end

local function rosterToolbar(R)
    if not (R and R.host and R.memHeaders and R.memTitle and R.memSearch and R.memRank and R.memOnline)
        or R.host.h < 420 or R.memHeaders.w < 458 then return end
    local w = R.memHeaders.w
    local rank, online = R.memRank.w, R.memOnline.w
    local search = w - rank - online - 16
    if search < 140 then return end
    local x, y = R.memHeaders.x, R.host.y + 38
    return { title = { x = R.memTitle.x + 32, y = R.memTitle.y, w = w - 24, h = R.memTitle.h },
        search = { x = x, y = y, w = search, h = R.memSearch.h },
        rank = { x = x + search + 8, y = y, w = rank, h = R.memRank.h },
        online = { x = x + search + rank + 16, y = y, w = online, h = R.memOnline.h },
        headers = { x = x, y = R.memHeaders.y + 32, w = w, h = R.memHeaders.h },
        list = { x = x, y = R.memList.y + 32, w = w, h = R.memList.h - 32 } }
end

function Members.ApplyLayout(ui)
    if not ui then return end
    COL, COLW, DEFAULT_PAGE = colGeom()
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local host = R and R.host
    local wide = rosterToolbar(R)
    local headers = wide and wide.headers or (R and R.memHeaders)
    local listRect = wide and wide.list or (R and R.memList)
    if ui.subtitle then C.SetShown(ui.subtitle, wide ~= nil) end
    local rowH = (R and R.memRowH) or math.max(24, math.floor(32 * ((Theme.GetTextScale and Theme.GetTextScale()) or 1) + 0.5))
    ui.pageSize = (R and R.memPageSize) or DEFAULT_PAGE or ui.pageSize or 12
    if ui.headerBar and headers and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.headerBar, ui.root or ui.headerBar:GetParent(), headers, host)
    end
    if ui.headerBar and ui.headerHit then
        local k, hit
        for k, hit in pairs(ui.headerHit) do
            placeHeader(k, hit, nil, ui.headerBar)
        end
    end
    if ui.headerFS then
        local k, fs
        for k, fs in pairs(ui.headerFS) do
            placeHeader(k, ui.headerHit and ui.headerHit[k], fs, ui.headerBar)
            if Theme.SetText then
                -- Re-apply style so the header font follows text scale.
                local label = (k == "name" and (GW.L and GW.L.COL_NAME))
                    or (k == "rank" and (GW.L and GW.L.COL_RANK))
                    or (k == "icon" and (GW.L and GW.L.COL_CLASS))
                    or (k == "level" and (GW.L and (GW.L.COL_LV or GW.L.COL_LEVEL) or "Lv"))
                    or (k == "zone" and (GW.L and GW.L.COL_ZONE or "Zone"))
                    or (k == "status" and (GW.L and GW.L.COL_STATUS))
                    or ""
                if type(label) == "string" and label ~= "" then
                    Theme.SetText(fs, label, "help")
                end
            end
        end
        Members.PaintHeaders(ui)
    end
    if R and GW.Layout and GW.Layout.ApplyPoint then
        if ui.memTitle and R.memTitle then
            GW.Layout.ApplyPoint(ui.memTitle, ui.root, wide and wide.title or R.memTitle, host)
        end
        if ui.searchBox and R.memSearch then
            GW.Layout.ApplyPoint(ui.searchBox, ui.root, wide and wide.search or R.memSearch, host)
        end
        if ui.rankBtn and R.memRank then
            GW.Layout.ApplyPoint(ui.rankBtn, ui.root, wide and wide.rank or R.memRank, host)
            if ui.rankBtn.SetSize then ui.rankBtn:SetSize(R.memRank.w, R.memRank.h) end
        end
        if ui.onlineCheck and R.memOnline then
            GW.Layout.ApplyPoint(ui.onlineCheck, ui.root, wide and wide.online or R.memOnline, host)
            if ui.onlineCheck.SetSize then ui.onlineCheck:SetSize(R.memOnline.w, R.memOnline.h) end
            if R.MEM_FILTER and R.MEM_FILTER.onlineLabel and ui.onlineCheck.label and Theme.SetText then
                Theme.SetText(ui.onlineCheck.label, R.MEM_FILTER.onlineLabel, "label")
            end
        end
    end
    if ui.list then
        local listW = (listRect and listRect.w) or (ui.list.GetWidth and ui.list:GetWidth()) or 440
        local listH = (listRect and listRect.h) or (ui.list.GetHeight and ui.list:GetHeight()) or 278
        if wide then ui.pageSize = math.max(1, math.min(ui.pageSize, math.floor((listH - 20) / rowH))) end
        if ui.list.SetRowHeight then ui.list:SetRowHeight(rowH) end
        if ui.list.SetInnerSize then ui.list:SetInnerSize(listW, listH) end
        if listRect and GW.Layout and GW.Layout.ApplyPoint then
            GW.Layout.ApplyPoint(ui.list, ui.root or ui.list:GetParent(), listRect, host)
        end
        if ui.list.EachRow then
            ui.list:EachRow(function(row)
                applyGeom(row)
            end)
        end
    end
    if ui.footer and R and R.memFooter and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.footer, ui.root or ui.footer:GetParent(), R.memFooter, host)
    end
    if ui.pager and R and R.memPager and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.pager, ui.root or ui.pager:GetParent(), R.memPager, host)
    end
    if ui.detail and R and R.memDetail and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.detail, ui.root or ui.detail:GetParent(), R.memDetail, host)
    end
end

function Members.Refresh(ui)
    if not ui then return end
    Members.ApplyLayout(ui)
    GW.Data.Members.Invalidate()
    Members.RefreshList(ui)
end
