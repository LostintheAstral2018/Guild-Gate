-- Guild Gate — Requests: post a help request, offer help,
-- approve or deny offers, close. Shared with other Guild Gate
-- users in the guild through Core/Sync.lua.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Requests = {}
GW.Requests = Requests

local CATS = {
    { id = "dungeon",  label = L.REQ_CAT_DUNGEON  or "Dungeon"  },
    { id = "crafting", label = L.REQ_CAT_CRAFTING or "Crafting" },
    { id = "loot",     label = L.REQ_CAT_LOOT     or "Loot"     },
    { id = "learning", label = L.REQ_CAT_LEARNING or "Learning" },
    { id = "group",    label = L.REQ_CAT_GROUP    or "Group"    },
    { id = "other",    label = L.REQ_CAT_OTHER    or "Other"    },
}

local CAT_LABEL = {}
do
    local i
    for i = 1, #CATS do CAT_LABEL[CATS[i].id] = CATS[i].label end
end

local FILTERS = { { id = "all", label = L.FILTER_ALL or "All" } }
for _, category in ipairs(CATS) do FILTERS[#FILTERS + 1] = category end

local function reasonText(why)
    local map = {
        denied = L.REQ_DENIED or "You cannot do that on this request.",
        ["no-guild"] = L.STATUS_NO_GUILD or "You are not in a guild.",
        title = L.REQ_NEED_TITLE or "Please give the request a short title.",
        author = L.REQ_SELF or "You cannot offer help on your own request.",
        closed = L.REQ_CLOSED or "That request is closed.",
        missing = L.REQ_MISSING or "That request is no longer available.",
        ["no-offer"] = L.REQ_NO_OFFER or "There is no offer to decide on.",
        ["expiry-limit"] = "This request is already at or beyond the guild's current time limit.",
        already = "",
    }
    return map[why or ""] or (L.REQ_FAILED or "The game did not accept that.")
end

local function showEditor(ui)
    if ui.editor then
        C.SetShown(ui.editor, true)
        if ui.editor.Raise then pcall(ui.editor.Raise, ui.editor) end
        return
    end
    local ed = CreateFrame("Frame", nil, ui.root)
    ed:SetFrameStrata("FULLSCREEN_DIALOG")
    if ed.SetFrameLevel then pcall(ed.SetFrameLevel, ed, 80) end
    ed:SetSize(500, 440)
    ed:SetPoint("CENTER", ui.root, "CENTER", 0, 8)
    if GW.Lita and GW.Lita.PaintInset then
        GW.Lita.PaintInset(ed)
        if GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(ed) end
    elseif Theme.ApplyDialogBackdrop then
        Theme.ApplyDialogBackdrop(ed)
    else
        local bg = ed:CreateTexture(nil, "BACKGROUND")
        Theme.SetColorTexture(bg, Theme.Color.black, 1)
        bg:SetAllPoints()
        if Theme.GoldBevel then Theme.GoldBevel(ed) end
    end
    ui.editor = ed
    local heading = C.Label(ed, L.BTN_NEW_REQUEST or "New Request", "section", Theme.Color.gold)
    heading:SetPoint("TOP", 0, -18)
    local rule
    if GW.Lita and GW.Lita.GoldDivider then
        rule = GW.Lita.GoldDivider(ed, 6)
    else
        rule = ed:CreateTexture(nil, "ARTWORK")
        if Theme.SetColorTexture then Theme.SetColorTexture(rule, Theme.Color.gold, 0.9) end
        rule:SetHeight(6)
    end
    rule:SetPoint("TOPLEFT", 24, -40)
    rule:SetPoint("TOPRIGHT", -24, -40)

    local cap = C.Label(ed, L.REQ_FIELD_TITLE or "Title", "help", Theme.Color.gold)
    cap:SetPoint("TOPLEFT", 24, -54)
    if cap.SetWidth then cap:SetWidth(452) end
    ui.edTitle = C.EditBox(ed, 452, 24, 60)
    ui.edTitle:SetPoint("TOPLEFT", 24, -70)

    local catCap = C.Label(ed, L.REQ_FIELD_CAT or "Category", "help", Theme.Color.gold)
    catCap:SetPoint("TOPLEFT", 24, -104)
    ui.edCat = "other"
    ui.edCatPills = {}
    local i, prev
    for i = 1, #CATS do
        local spec = CATS[i]
        local pill = C.FilterPill(ed, spec.label, function()
            ui.edCat = spec.id
            local j
            for j = 1, #ui.edCatPills do
                ui.edCatPills[j]:SetSelected(ui.edCatPills[j]._id == spec.id)
            end
            -- Each category has a sensible default end time.
            if Requests.SetExpiry then Requests.SetExpiry(ui, GW.Data.Requests.DefaultExpiry(spec.id)) end
        end)
        pill._id = spec.id
        if pill.SetHeight then pill:SetHeight(22) end
        -- Wrap onto a second row rather than shrink the label (Crafting
        -- and Learning did not fit a forced 72px box).
        local pw = (pill.GetWidth and pill:GetWidth()) or 80
        if not prev then
            pill:SetPoint("TOPLEFT", 24, -122)
            pill._edX, pill._edY = 24, -122
        else
            local nx = (prev._edX or 24) + ((prev.GetWidth and prev:GetWidth()) or 80) + 6
            local ny = prev._edY or -122
            if nx + pw > 452 then
                nx, ny = 24, ny - 28
            end
            pill:SetPoint("TOPLEFT", nx, ny)
            pill._edX, pill._edY = nx, ny
        end
        pill:SetSelected(spec.id == "other")
        ui.edCatPills[#ui.edCatPills + 1] = pill
        prev = pill
    end

    -- Leave a second pill row of room so wrapped categories never
    -- sit on the "When" field.
    local wCap = C.Label(ed, L.REQ_FIELD_WINDOW or "When you need it (as text)", "help", Theme.Color.gold)
    wCap:SetPoint("TOPLEFT", 24, -188)
    if wCap.SetWidth then wCap:SetWidth(452) end
    ui.edWindow = C.EditBox(ed, 452, 24, 40)
    ui.edWindow:SetPoint("TOPLEFT", 24, -204)

    local dCap = C.Label(ed, L.REQ_FIELD_DESC or "What you need", "help", Theme.Color.gold)
    dCap:SetPoint("TOPLEFT", 24, -240)
    if dCap.SetWidth then dCap:SetWidth(452) end
    ui.edDesc = C.EditBox(ed, 452, 52, 180)
    ui.edDesc:SetPoint("TOPLEFT", 24, -256)
    if ui.edDesc.SetMultiLine then ui.edDesc:SetMultiLine(true) end
    ui.edSpoilerHint = C.Label(ed, L.STORY_HINT or "Story spoiler? Put it inside [spoiler] ... [/spoiler].", "help", Theme.Color.gold)
    ui.edSpoilerHint:SetPoint("TOPLEFT", 24, -316)
    if ui.edSpoilerHint.SetWidth then ui.edSpoilerHint:SetWidth(452) end
    if ui.edSpoilerHint.SetWordWrap then ui.edSpoilerHint:SetWordWrap(false) end

    -- 0.1.0-alpha.37: the request ends on its own after this long; you
    -- get a gentle reminder before it does, and can extend it.
    local xCap = C.Label(ed, L.REQ_FIELD_ENDS or "Ends after", "help", Theme.Color.gold)
    xCap:SetPoint("TOPLEFT", 24, -346)
    ui.edExpPills = {}
    local xx = 110
    for i = 1, #GW.Data.Requests.EXPIRY do
        local spec = GW.Data.Requests.EXPIRY[i]
        local pill = C.FilterPill(ed, L["REQ_EXP_" .. string.upper(spec.id)] or spec.id, function()
            Requests.SetExpiry(ui, spec.id)
        end)
        pill._id = spec.id
        if pill.SetHeight then pill:SetHeight(22) end
        pill:SetPoint("TOPLEFT", xx, -342)
        xx = xx + ((pill.GetWidth and pill:GetWidth()) or 70) + 6
        ui.edExpPills[#ui.edExpPills + 1] = pill
    end
    Requests.SetExpiry(ui, "3d")

    ui.edErr = C.Label(ed, "", "help", Theme.Color.gold)
    ui.edErr:SetPoint("BOTTOMLEFT", 24, 48)
    if ui.edErr.SetWidth then ui.edErr:SetWidth(240) end

    local function closeEd()
        ui.edGuildKey = nil
        C.SetShown(ed, false)
    end
    ui.edSave = C.Button(ed, L.REQ_POST or "Post", 110, 26, function()
        if not ui.edGuildKey or ui.edGuildKey ~= GW.Identity.GuildKey() then
            Theme.SetText(ui.edErr, L.REQ_DRAFT_GUILD_CHANGED or "Your guild changed. This draft belongs to your previous guild.", "help")
            return
        end
        local expiry = ui.edExp or "3d"
        Requests.SetExpiry(ui, expiry)
        if ui.edExp ~= expiry then
            Theme.SetText(ui.edErr, L.REQ_EXP_REVIEW or "Review the new end time, then post again.", "help")
            return
        end
        local rec, err = GW.Data.Requests.Create({
            title = ui.edTitle:GetText() or "",
            category = ui.edCat or "other",
            window = ui.edWindow:GetText() or "",
            description = ui.edDesc:GetText() or "",
            expiresIn = GW.Data.Requests.ExpirySeconds(ui.edExp or "3d"),
        })
        if not rec then
            Theme.SetText(ui.edErr, reasonText(err), "help")
            return
        end
        Theme.SetText(ui.edErr, "", "help")
        closeEd()
        Requests.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    ui.edSave:SetPoint("BOTTOMRIGHT", -24, 20)
    ui.edCancel = C.Button(ed, L.CANCEL or "Cancel", 110, 26, closeEd)
    ui.edCancel:SetPoint("RIGHT", ui.edSave, "LEFT", -10, 0)
end

function Requests.SetExpiry(ui, id)
    local R = GW.Data.GuildRules
    local max = R and R.MaxRequestSecs() or 14 * 86400
    if GW.Data.Requests.ExpirySeconds(id) > max then id = R.Get().reqMax end
    ui.edExp = id
    local j
    for j = 1, #(ui.edExpPills or {}) do
        local p = ui.edExpPills[j]
        p:SetSelected(p._id == id)
        C.SetShown(p, GW.Data.Requests.ExpirySeconds(p._id) <= max)
    end
end

local function currentBoardRequest(ui, req)
    if not req then return end
    if not ui.boardGuildKey or ui.boardGuildKey ~= GW.Identity.GuildKey() then
        Requests.Refresh(ui)
        return
    end
    return req
end

local function offerHelp(ui, req)
    local ok, why = GW.Data.Requests.Offer(req.id)
    if not ok then GW.Print(reasonText(why)) end
    if ok and GW.Compat and GW.Compat.PlayUISound then GW.Compat.PlayUISound() end
    Requests.Refresh(ui)
    if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
end

local function paintPanel(frame)
    if Theme.ApplyInset then Theme.ApplyInset(frame) end
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(frame, 16) end
end

local function tableLine(board, ui)
    local row = CreateFrame("Button", nil, board)
    row:SetHeight(36)
    row.tint = row:CreateTexture(nil, "BACKGROUND")
    Theme.SetColorTexture(row.tint, {0.32, 0.12, 0.54}, 0.28)
    row.tint:SetAllPoints(); row.tint:Hide()
    row:SetScript("OnEnter", function() row.tint:Show() end)
    row:SetScript("OnLeave", function() row.tint:Hide() end)
    row:SetScript("OnClick", function()
        local req = currentBoardRequest(ui, row.request)
        if req then ui.selection = req.id; Requests.Refresh(ui) end
    end)
    row.rule = Theme.GiltRule(row, 2, "ARTWORK", 1)
    row.rule:SetPoint("BOTTOMLEFT", 3, 0); row.rule:SetPoint("BOTTOMRIGHT", -3, 0)
    row.rule:SetAlpha(0.4)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(19, 19); row.icon:SetPoint("LEFT", 12, 0)
    row.title = C.Label(row, "", "label", Theme.Color.white)
    row.title:SetPoint("TOPLEFT", 41, -4)
    row.category = C.Label(row, "", "help", Theme.Color.gold)
    row.category:SetPoint("BOTTOMLEFT", 41, 4)
    row.author = C.Label(row, "", "body", Theme.Color.white)
    row.when = C.Label(row, "", "help", Theme.Color.white)
    row.offers = C.Label(row, "", "label", Theme.Color.gold)
    for _, field in ipairs({row.title, row.category, row.author, row.when, row.offers}) do
        field:SetWordWrap(false)
    end
    row.action = C.Button(row, "", 122, 24, function()
        local req = currentBoardRequest(ui, row.request)
        if not req then return end
        if row.canOffer then offerHelp(ui, req)
        else ui.selection = req.id; Requests.Refresh(ui) end
    end, "purple")
    row.action:SetPoint("RIGHT", -12, 0)
    return row
end

local function ensureRow(row, ui)
    if row._built then return end
    row._built = true
    paintPanel(row)
    row.title = C.Label(row, "", "section", Theme.Color.gold)
    row.title:SetPoint("TOPLEFT", 34, -12)
    -- Leave room for the Offer / Withdraw button on the right; stretch
    -- to the card instead of a fixed 420px that truncated long titles.
    row.title:SetPoint("TOPRIGHT", -130, -12)
    if row.title.SetWordWrap then row.title:SetWordWrap(false) end
    if row.title.SetMaxLines then pcall(row.title.SetMaxLines, row.title, 1) end
    row.meta = C.Label(row, "", "help", Theme.Color.gold)
    row.meta:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    row.meta:SetPoint("RIGHT", row, "RIGHT", -130, 0)
    if row.meta.SetWordWrap then row.meta:SetWordWrap(false) end
    if row.meta.SetMaxLines then pcall(row.meta.SetMaxLines, row.meta, 1) end
    row.body = C.Label(row, "", "body", Theme.Color.white)
    row.body:SetPoint("TOPLEFT", row.meta, "BOTTOMLEFT", 0, -4)
    row.body:SetPoint("RIGHT", row, "RIGHT", -130, 0)
    if row.body.SetWordWrap then row.body:SetWordWrap(true) end
    if row.body.SetHeight then row.body:SetHeight(32) end
    if row.body.SetMaxLines then pcall(row.body.SetMaxLines, row.body, 2) end
    row.offers = C.Label(row, "", "help", Theme.Color.white)
    row.offers:SetPoint("TOPLEFT", row.body, "BOTTOMLEFT", 0, -4)
    row.offers:SetPoint("RIGHT", row, "RIGHT", -130, 0)
    if row.offers.SetWordWrap then row.offers:SetWordWrap(false) end
    if row.offers.SetMaxLines then pcall(row.offers.SetMaxLines, row.offers, 1) end

    row.offerBtn = C.Button(row, L.REQ_OFFER or "Offer help", 110, 24,
        function()
            local req = currentBoardRequest(ui, row._req)
            if req then offerHelp(ui, req) end
        end, "purple")
    row.offerBtn:SetPoint("TOPRIGHT", -18, -12)

    row.withdrawBtn = C.Button(row, L.REQ_WITHDRAW or "Withdraw offer", 120, 24, function()
        local req = currentBoardRequest(ui, row._req)
        if not req then return end
        local ok, why = GW.Data.Requests.WithdrawOffer(req.id)
        if not ok then GW.Print(reasonText(why)) end
        if ok and GW.Compat and GW.Compat.PlayUISound then GW.Compat.PlayUISound() end
        Requests.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    row.withdrawBtn:SetPoint("TOPRIGHT", -14, -12)
    C.SetShown(row.withdrawBtn, false)

    row.closeBtn = C.Button(row, L.REQ_CLOSE or "Close", 80, 22, function()
        local req = currentBoardRequest(ui, row._req)
        if not req then return end
        local ok, why = GW.Data.Requests.Close(req.id)
        if not ok then GW.Print(reasonText(why)) end
        Requests.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    row.closeBtn:SetPoint("TOPRIGHT", row.offerBtn, "BOTTOMRIGHT", 0, -6)

    -- 0.1.0-alpha.37: the author can keep a request going longer.
    row.extendBtn = C.Button(row, L.REQ_EXTEND or "Extend", 80, 22, function()
        local req = currentBoardRequest(ui, row._req)
        if not req then return end
        local ok, why = GW.Data.Requests.Extend(req.id, GW.Data.Requests.ExpirySeconds(GW.Data.Requests.DefaultExpiry(req.category)))
        if not ok then GW.Print(reasonText(why)) end
        Requests.Refresh(ui)
        if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
    end)
    row.extendBtn:SetPoint("TOPRIGHT", row.closeBtn, "BOTTOMRIGHT", 0, -6)
    C.SetTooltip(row.extendBtn, L.TIP_REQ_EXTEND or "Keep this request open for longer.")
    C.SetShown(row.extendBtn, false)

    -- One decision row per card; browse every offer without deciding earlier ones.
    row.deciders = {}
    local d
    for d = 1, 1 do
        local slot = CreateFrame("Frame", nil, row)
        slot:SetSize(246, 22)
        slot:SetPoint("TOPLEFT", row.offers, "BOTTOMLEFT", 0, -2 - (d - 1) * 24)
        slot.name = C.Label(slot, "", "help", Theme.Color.white)
        slot.name:SetPoint("LEFT", 0, 0)
        if slot.name.SetWidth then slot.name:SetWidth(98) end
        if slot.name.SetWordWrap then slot.name:SetWordWrap(false) end
        slot.yes = C.Button(slot, L.REQ_APPROVE or "Approve", 80, 20, function()
            local req = currentBoardRequest(ui, row._req)
            if not req or not slot._name then return end
            local ok, why = GW.Data.Requests.Approve(req.id, slot._name)
            if not ok then GW.Print(reasonText(why)) end
            Requests.Refresh(ui)
            if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
        end)
        slot.yes:SetPoint("LEFT", 100, 0)
        slot.no = C.Button(slot, L.REQ_DENY or "Deny", 70, 20, function()
            local req = currentBoardRequest(ui, row._req)
            if not req or not slot._name then return end
            local ok, why = GW.Data.Requests.Deny(req.id, slot._name)
            if not ok then GW.Print(reasonText(why)) end
            Requests.Refresh(ui)
            if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
        end, "crimson")
        slot.no:SetPoint("LEFT", slot.yes, "RIGHT", 6, 0)
        C.SetShown(slot, false)
        row.deciders[d] = slot
    end
    row.offerPrev = C.Button(row, "<", 30, 20, function()
        row._offerPage = math.max(1, (row._offerPage or 1) - 1); Requests.Refresh(ui)
    end)
    row.offerPrev:SetPoint("LEFT", row.deciders[1], "RIGHT", 14, 0)
    row.offerNext = C.Button(row, ">", 30, 20, function()
        row._offerPage = (row._offerPage or 1) + 1; Requests.Refresh(ui)
    end)
    row.offerNext:SetPoint("LEFT", row.offerPrev, "RIGHT", 4, 0)
    row.offerCount = C.Label(row, "", "help", Theme.Color.white)
    row.offerCount:SetPoint("LEFT", row.offerNext, "RIGHT", 8, 0)
    C.SetTooltip(row.offerPrev, (GW.L.UI_6582C6149DEC or "Previous offer. This does not approve or decline anyone."))
    C.SetTooltip(row.offerNext, (GW.L.UI_C3432D7AF57E or "Next offer. This does not approve or decline anyone."))
end

function Requests.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f, rows = {}, page = 1, category = "all", filters = {} }

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(18, 18)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("nav_requests")) end
    ui.title = C.Label(f, L.NAV_REQUESTS or "Requests", "section", Theme.Color.gold)
    ico:SetPoint("TOPLEFT", 12, -7)
    ui.title:SetPoint("LEFT", ico, "RIGHT", 8, 0)

    ui.newBtn = C.Button(f, L.BTN_NEW_REQUEST or "New Request", 130, 24, function()
        local guild = GW.Identity.GuildKey()
        if not guild or not (GW.Data and GW.Data.Requests and GW.Data.Requests.CanCreate and GW.Data.Requests.CanCreate()) then
            GW.Print(reasonText("no-guild"))
            return
        end
        if ui.edTitle then ui.edTitle:SetText("") end
        if ui.edWindow then ui.edWindow:SetText("") end
        if ui.edDesc then ui.edDesc:SetText("") end
        if ui.edErr then Theme.SetText(ui.edErr, "", "help") end
        ui.edCat = "other"
        local j
        for j = 1, #(ui.edCatPills or {}) do
            ui.edCatPills[j]:SetSelected(ui.edCatPills[j]._id == "other")
        end
        ui.edGuildKey = guild
        showEditor(ui)
        Requests.SetExpiry(ui, GW.Data.Requests.DefaultExpiry("other"))
    end, "purple")
    ui.newBtn:SetPoint("TOPRIGHT", -12, -44)
    C.SetTooltip(ui.newBtn, L.TIP_NEW_REQUEST or "Post a bounded help request. Other Guild Gate users in the guild will see it.")

    local function selectCategory(id)
        if ui.category == id then return end
        ui.category, ui.page, ui.selection = id, 1, nil
        Requests.Refresh(ui)
    end
    for _, spec in ipairs(FILTERS) do
        local pill = C.FilterPill(f, spec.label, function() selectCategory(spec.id) end)
        pill._id = spec.id
        ui.filters[#ui.filters + 1] = pill
    end
    ui.categoryMenu = C.Dropdown(f, 164, function() return FILTERS end, selectCategory)
    ui.categoryMenu:SetPoint("TOPLEFT", 10, -44)
    local subtitle = C.Label(f, (GW.L.UI_0B82E663AAB2 or "Browse guild requests, offer help, and manage offers on your own requests."), "body", Theme.Color.white)
    subtitle:SetPoint("TOPLEFT", 38, -24)
    subtitle:SetPoint("TOPRIGHT", -16, -24)
    local board = CreateFrame("Frame", nil, f)
    board:SetPoint("TOPLEFT", 10, -79); board:SetPoint("BOTTOMRIGHT", -10, 36)
    paintPanel(board); ui.board = board
    local headings = CreateFrame("Frame", nil, board)
    headings:SetPoint("TOPLEFT", 7, -8); headings:SetPoint("TOPRIGHT", -7, -8); headings:SetHeight(25)
    local band = headings:CreateTexture(nil, "BACKGROUND")
    band:SetTexture(Theme.Media("sanctum_row_shade")); band:SetAllPoints()
    ui.headings = {}
    for i, text in ipairs({"Request", "Requester", "When", "Offers", "Actions"}) do
        ui.headings[i] = C.Label(headings, text, "label", Theme.Color.gold)
    end
    ui.headings[1]:SetPoint("LEFT", 38, 0); ui.headings[5]:SetPoint("RIGHT", -38, 0)
    ui.lines = {}
    for i = 1, 9 do
        local row = tableLine(board, ui)
        row:SetPoint("TOPLEFT", 7, -34 - (i-1)*37)
        row:SetPoint("TOPRIGHT", -7, -34 - (i-1)*37)
        ui.lines[i] = row
    end
    ui.empty = C.EmptyState(board, L.NAV_REQUESTS or "Requests", "", false)
    ui.empty:SetPoint("TOPLEFT", 16, -76)
    ui.empty:SetPoint("BOTTOMRIGHT", -16, 36)
    ui.emptyBody = ui.empty.body
    ui.emptyIcon = board:CreateTexture(nil, "ARTWORK")
    ui.emptyIcon:SetTexture(Theme.Icon("nav_requests"))
    ui.emptyIcon:SetSize(33, 33); ui.emptyIcon:SetPoint("BOTTOM", ui.empty, "TOP", 0, 3)

    local detail = CreateFrame("Frame", nil, f)
    detail:SetPoint("TOPLEFT", 10, -110); detail:SetPoint("TOPRIGHT", -10, -110)
    detail:SetHeight(130)
    ensureRow(detail, ui)
    ui.rows[1] = detail
    ui.back = C.Button(f, (GW.L.UI_1116E9C92E44 or "Back to requests"), 146, 25, function() ui.selection = nil; Requests.Refresh(ui) end)
    ui.back:SetPoint("TOPLEFT", 12, -73)
    C.SetShown(detail, false); C.SetShown(ui.back, false)

    ui.syncFS = C.Label(f, "", "help", Theme.Color.gold)
    ui.syncFS:SetPoint("BOTTOMLEFT", 4, 4)
    if ui.syncFS.SetWidth then ui.syncFS:SetWidth(520) end
    ui.pager = C.Pager(f, function(page)
        ui.page = page
        Requests.Refresh(ui)
    end)
    ui.pager:SetPoint("BOTTOMRIGHT", -4, 2)
    C.SetShown(ui.pager, false)

    f.ui = ui
    return f
end

function Requests.Refresh(ui)
    if not ui then return end
    local guild = GW.Identity.GuildKey()
    if ui.boardGuildKey ~= guild then
        ui.boardGuildKey, ui.selection, ui.page = guild, nil, 1
    end
    local width = ui.root:GetWidth() or 0
    local height = ui.root:GetHeight() or 0
    if width == 0 then width = 876 end
    if height == 0 then height = 508 end
    local x = 10
    for _, pill in ipairs(ui.filters) do
        pill:SetSelected(pill._id == ui.category)
        pill:ClearAllPoints()
        pill:SetPoint("TOPLEFT", x, -44)
        x = x + pill:FittedWidth() + 5
    end
    local compact = x > width - 155
    for _, pill in ipairs(ui.filters) do C.SetShown(pill, not compact) end
    C.SetShown(ui.categoryMenu, compact)
    ui.categoryMenu:SetSelected(ui.category, CAT_LABEL[ui.category] or FILTERS[1].label)

    local list = {}
    if GW.Data and GW.Data.Requests and GW.Data.Requests.Query then
        local requests = GW.Data.Requests.Query({}) or {}
        for _, req in ipairs(requests) do
            if ui.category == "all" or req.category == ui.category then
                list[#list + 1] = req
            end
        end
    end
    local selected
    if ui.selection then
        for _, request in ipairs(list) do
            if request.id == ui.selection then selected = request; break end
        end
        if not selected then ui.selection = nil end
    end
    C.SetShown(ui.board, selected == nil)
    C.SetShown(ui.back, selected ~= nil)
    local boardW = width - 34
    local whoX, whenX, offersX = math.floor(boardW * 0.42), math.floor(boardW * 0.59), math.floor(boardW * 0.72)
    local showWho = width >= 520
    local showWhen = showWho and offersX < boardW - 165
    if not showWhen then offersX = boardW - 187; whenX = offersX end
    for i, x in pairs({[2]=whoX,[3]=whenX,[4]=offersX}) do
        local header = ui.headings[i]
        header:ClearAllPoints(); header:SetPoint("LEFT", x, 0)
    end
    C.SetShown(ui.headings[2], showWho)
    C.SetShown(ui.headings[3], showWhen)
    local has = #list > 0
    local emptyText = ui.category == "all"
        and (L.NO_REQUESTS_PAGE or L.NO_REQUESTS or "No open requests right now. Use New Request to post one.")
        or "No open requests in this category."
    if ui.empty then
        C.SetShown(ui.emptyIcon, not has)
        C.SetShown(ui.empty, not has)
        if not has then
            if ui.empty.SetMessage then
                ui.empty:SetMessage(L.NAV_REQUESTS or "Requests", emptyText)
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
    local inGuild = GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()
    C.SetShown(ui.newBtn, true)
    if ui.newBtn.SetEnabledLook then ui.newBtn:SetEnabledLook(inGuild and true or false) end

    local pageSize = math.min(#ui.lines, math.max(1, math.floor((height - 145) / 37)))
    local total = #list
    local pages = math.max(1, math.floor((total + pageSize - 1) / pageSize))
    local page = ui.page or 1
    if page > pages then page = pages end
    ui.page = page
    local first = (page - 1) * pageSize + 1
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    for i, row in ipairs(ui.lines) do
        local request = i <= pageSize and list[first + i - 1] or nil
        row.request = request
        C.SetShown(row, request ~= nil)
        if request then
            local spec = {dungeon="nav_activities",crafting="nav_crafts",loot="nav_crafts",learning="nav_chronicle",group="nav_members"}
            row.icon:SetTexture(Theme.Icon(spec[request.category] or "nav_requests"))
            row.title:SetWidth(math.max(85, (showWho and whoX or offersX) - 49))
            row.author:ClearAllPoints(); row.author:SetPoint("LEFT", whoX, 0)
            row.author:SetWidth(math.max(60, whenX - whoX - 9))
            row.when:ClearAllPoints(); row.when:SetPoint("LEFT", whenX, 0)
            row.when:SetWidth(math.max(50, offersX - whenX - 8))
            row.offers:ClearAllPoints(); row.offers:SetPoint("LEFT", offersX + 16, 0)
            C.SetShown(row.author, showWho)
            C.SetShown(row.when, showWhen)
            Theme.SetText(row.title, GW.Story.Show(request.title or ""), "label")
            Theme.SetText(row.category, CAT_LABEL[request.category] or request.category or "", "help")
            Theme.SetText(row.author, request.author or "", "body")
            Theme.SetText(row.when, request.window and request.window ~= "" and request.window or (GW.L.UI_F62AE8AC7400 or "Not listed"), "help")
            Theme.SetText(row.offers, tostring(#(request.offers or {})), "label")
            row.canOffer = not GW.Data.Requests.IsAuthor(request) and not GW.Data.Requests.HasOffer(request, me)
                and (request.state == "open" or request.state == "help-offered")
            row.action:SetText(row.canOffer and (L.REQ_OFFER or "Offer help") or (GW.L.UI_BADD385121C5 or "View details"))
        end
    end
    local i
    for i = 1, #ui.rows do
        local row, req = ui.rows[i], selected
        if req then
            ensureRow(row, ui)
            if not row._req or row._req.id ~= req.id then row._offerPage = 1 end
            row._req = req
            C.SetShown(row, true)
            Theme.SetText(row.title, GW.Story.Show(req.title or ""), "section")
            local cat = CAT_LABEL[req.category] or req.category or ""
            local meta = cat
            if req.author and req.author ~= "" then
                meta = meta .. "  ·  " .. (L.ACT_BY or "by") .. " " .. req.author
            end
            if req.window and req.window ~= "" then
                meta = meta .. "  ·  " .. req.window
            end
            if req.target and req.target ~= "" then
                meta = meta .. "  ·  " .. string.format(L.REQ_ASKS or "asks %s", req.target)
            end
            local ends = GW.Data.Requests.EndsText and GW.Data.Requests.EndsText(req)
            if ends then meta = meta .. "  ·  " .. ends end
            if req.state == "arranged" and req.accepted then
                meta = meta .. "  ·  " .. (L.REQ_ARRANGED_WITH or "arranged with") .. " " .. req.accepted
            end
            Theme.SetText(row.meta, meta, "help")
            Theme.SetText(row.body, GW.Story.Show(req.description or ""), "body")
            local offers, oi, offerTxt = req.offers or {}, 1, ""
            local pending = 0
            for oi = 1, #offers do
                local o = offers[oi]
                local n = o.name or ""
                local st = o.state or "offered"
                if offerTxt ~= "" then offerTxt = offerTxt .. ", " end
                offerTxt = offerTxt .. n
                if st == "accepted" then offerTxt = offerTxt .. " (" .. (L.REQ_APPROVED or "approved") .. ")"
                elseif st == "denied" then offerTxt = offerTxt .. " (" .. (L.REQ_DENIED_SHORT or "declined") .. ")"
                else pending = pending + 1 end
            end
            if offerTxt == "" then
                Theme.SetText(row.offers, L.REQ_NO_OFFERS or "No offers yet.", "help")
            else
                Theme.SetText(row.offers, (L.REQ_OFFERS or "Offers:") .. " " .. offerTxt, "help")
            end
            local isAuthor = GW.Data.Requests.IsAuthor(req)
            local already = GW.Data.Requests.HasOffer(req, me)
            local myOffer = GW.Data.Requests.GetOffer and GW.Data.Requests.GetOffer(req, me)
            local ost = myOffer and (myOffer.state or "offered") or ""
            local canOffer = (not isAuthor) and (not already) and (req.state == "open" or req.state == "help-offered")
            local canWithdraw = (not isAuthor) and myOffer and (ost == "offered" or ost == "accepted")
                and req.state ~= "closed"
            C.SetShown(row.offerBtn, canOffer)
            if row.withdrawBtn then
                C.SetShown(row.withdrawBtn, canWithdraw)
            end
            C.SetShown(row.closeBtn, GW.Data.Requests.CanModerate(req))
            C.SetShown(row.extendBtn, isAuthor and req.expires ~= nil)
            -- Each page selects one pending offer; browsing never changes its state.
            local choices = {}
            for _, offer in ipairs(offers) do
                if (offer.state or "offered") == "offered" then choices[#choices + 1] = offer end
            end
            row._offerPage = math.max(1, math.min(row._offerPage or 1, math.max(1, #choices)))
            local choice = isAuthor and choices[row._offerPage]
            local slot = row.deciders[1]
            C.SetShown(slot, choice ~= nil and choice ~= false)
            slot._name = choice and choice.name or nil
            Theme.SetText(slot.name, choice and choice.name or "", "help")
            C.SetShown(row.offerPrev, isAuthor and row._offerPage > 1)
            C.SetShown(row.offerNext, isAuthor and row._offerPage < #choices)
            C.SetShown(row.offerCount, isAuthor and #choices > 1)
            Theme.SetText(row.offerCount, tostring(row._offerPage) .. " / " .. #choices, "help")
        else
            row._req = nil
            C.SetShown(row, false)
        end
    end
    if ui.pager and ui.pager.SetPage then ui.pager:SetPage(page, pages) end
    C.SetShown(ui.pager, total > pageSize and not selected)
    if ui.syncFS and GW.Sync and GW.Sync.StatusText then
        Theme.SetText(ui.syncFS, GW.Sync.StatusText(), "help")
    end
end
