-- Guild Gate — Crafts & Loot page (0.1.0-alpha.37).
-- Three views: the guild's crafting directory (search who can craft
-- what, and request a craft), my loot wishlist (wanted drops per raid
-- or dungeon), and boss loot (each boss's notable drops and who in the
-- guild wants them). Built the first time the page is shown; nothing
-- runs while the window is closed.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local Crafts = {}
GW.Crafts = Crafts

local ROWS, LOOT_LINES, WISH_ROWS = 8, 17, 8
local DIR_START, DIR_STEP = 85, 42
local WISH_START, WISH_STEP = 144, 42
local LOOT_START, LOOT_STEP = 77, 24

local function panel(frame)
    if Theme.ApplyInset then Theme.ApplyInset(frame) end
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(frame, 17) end
end

local function visibleRows(ui, start, step, maximum)
    local h = ui.root:GetHeight() or 0
    if h == 0 then h = 508 end
    -- The views start at 78 and leave 32 pixels for status and paging.
    return math.min(maximum, math.max(1, math.floor((h - 110 - start) / step)))
end

local function str(k, fb) return (GW.L and GW.L[k]) or fb end
local function Cr() return GW.Data.Crafting end
local function Wl() return GW.Data.Wishlist end
local function Lo() return GW.Data.Loot end
local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function nameList(list, max, withSkill)
    local parts, i = {}, nil
    max = max or 4
    for i = 1, math.min(#list, max) do
        local c = list[i]
        local s = c.name or ""
        if withSkill and c.skill and c.skill > 0 then s = s .. " " .. c.skill end
        if c.online then s = "|cff4fd16a" .. s .. "|r" end
        parts[#parts + 1] = s
    end
    local txt = table.concat(parts, ", ")
    if #list > max then txt = txt .. string.format(str("ACT_SIGNUP_MORE", ", +%d more"), #list - max) end
    return txt
end

local function wantersText(w, max)
    local parts, i = {}, nil
    max = max or 4
    for i = 1, math.min(#w, max) do
        local s = w[i].name or ""
        if (w[i].prio or 2) >= 3 then s = s .. " (" .. Wl().PrioLabel(3) .. ")" end
        parts[#parts + 1] = s
    end
    local txt = table.concat(parts, ", ")
    if #w > max then txt = txt .. string.format(str("ACT_SIGNUP_MORE", ", +%d more"), #w - max) end
    return txt
end
Crafts._WantersText = wantersText

local function result(ui, ok, why)
    if ok then
        ui._msg = nil
        return
    end
    local map = {
        ["no-guild"] = str("STATUS_NO_GUILD", "You are not in a guild."),
        item = str("WISH_NEED_ITEM", "Type the item's name (or pick a notable drop)."),
        full = str("WISH_FULL", "Your wishlist is full (30 items). Remove one first."),
        title = str("REQ_NEED_TITLE", "Please give the request a short title."),
    }
    ui._msg = map[why or ""] or str("REQ_FAILED", "The game did not accept that.")
end

-- ------------------------------------------------------------ build

local function row(parent, w, h, withButton, onClick, btnLabel)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(w, h)
    r.title = C.Label(r, "", "section", Theme.Color.gold)
    r.title:SetPoint("TOPLEFT", 10, -4)
    r.title:SetPoint("RIGHT", r, "RIGHT", withButton and -136 or -10, 0)
    if r.title.SetMaxLines then pcall(r.title.SetMaxLines, r.title, 1) end
    if r.title.SetWordWrap then r.title:SetWordWrap(false) end
    r.sub = C.Label(r, "", "help", Theme.Color.white)
    r.sub:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -3)
    r.sub:SetPoint("RIGHT", r, "RIGHT", withButton and -136 or -10, 0)
    if r.sub.SetMaxLines then pcall(r.sub.SetMaxLines, r.sub, 1) end
    if r.sub.SetWordWrap then r.sub:SetWordWrap(false) end
    r.rule = Theme.GiltRule(r, 2, "ARTWORK", 1)
    if r.rule then
        r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 4, 0)
        r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -4, 0)
        if r.rule.SetAlpha then r.rule:SetAlpha(0.35) end
    end
    if withButton then
        r.btn = C.Button(r, btnLabel or "", 120, 24, function() onClick(r) end, "purple")
        r.btn:SetPoint("RIGHT", r, "RIGHT", -8, 0)
    end
    return r
end

local function build(f)
    local ui = f.ui
    if ui.built then return ui end
    ui.built = true
    local W = tonumber(f:GetWidth()) or 0
    if W <= 0 then W = 876 end

    local ico = f:CreateTexture(nil, "ARTWORK")
    ico:SetSize(20, 20)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon("nav_crafts")) end
    ico:SetPoint("TOPLEFT", 12, -8)
    ui.title = C.Label(f, str("NAV_CRAFTS", "Crafts & Loot"), "section", Theme.Color.gold)
    ui.title:SetPoint("LEFT", ico, "RIGHT", 6, 0)
    ui.subtitle = C.Label(f, "", "body", Theme.Color.white)
    ui.subtitle:SetPoint("TOPLEFT", 38, -28); ui.subtitle:SetPoint("TOPRIGHT", -12, -28)

    ui.pills = {}
    local views = {
        { id = "crafters", label = str("CRAFTS_VIEW_DIR", "Crafters") },
        { id = "wishlist", label = str("CRAFTS_VIEW_WISH", "My wishlist") },
        { id = "loot", label = str("CRAFTS_VIEW_LOOT", "Boss loot") },
    }
    local x, i = 12, nil
    for i = 1, #views do
        local v = views[i]
        local pill = C.FilterPill(f, v.label, function() Crafts.SetView(f, v.id) end)
        pill._id = v.id
        pill:SetPoint("TOPLEFT", x, -46)
        x = x + ((pill.FittedWidth and pill:FittedWidth()) or 90) + 8
        ui.pills[#ui.pills + 1] = pill
    end

    ui.msg = C.Label(f, "", "help", Theme.Color.gold)
    ui.msg:SetPoint("BOTTOMLEFT", 4, 6)
    if ui.msg.SetWidth then ui.msg:SetWidth(600) end
    if ui.msg.SetMaxLines then pcall(ui.msg.SetMaxLines, ui.msg, 1) end
    ui.pager = C.Pager(f, function(page) ui.page = page; Crafts.Refresh(ui) end)
    if ui.pager.SetWidth then ui.pager:SetWidth(200) end
    ui.pager:SetPoint("BOTTOMRIGHT", -4, 2)

    -- Crafters -----------------------------------------------------
    local dir = CreateFrame("Frame", nil, f)
    dir:SetPoint("TOPLEFT", 8, -78)
    dir:SetPoint("BOTTOMRIGHT", -8, 32)
    panel(dir)
    ui.dir = dir
    local sCap = C.Label(dir, str("CRAFT_SEARCH", "Find a recipe"), "help", Theme.Color.gold)
    sCap:SetPoint("TOPLEFT", 14, -12)
    ui.search = C.EditBox(dir, math.min(300, W - 310), 24, 40)
    ui.search:SetPoint("TOPLEFT", 110, -7)
    local eb = ui.search.GetEditBox and ui.search:GetEditBox()
    if eb and eb.SetScript then
        eb:SetScript("OnTextChanged", function() ui.page = 1; Crafts.Refresh(ui) end)
        eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    ui.prof = C.Dropdown(dir, 170, function()
        local opts = { { id = "all", label = str("CRAFT_ALL_PROFS", "All professions") } }
        local j
        for j = 1, #Cr().PROFS do
            local p = Cr().PROFS[j]
            if p.crafts then opts[#opts + 1] = { id = p.key, label = Cr().ProfLabel(p.key) } end
        end
        return opts
    end, function(id) ui.profKey = (id ~= "all") and id or nil; ui.page = 1; Crafts.Refresh(ui) end)
    ui.prof:SetPoint("LEFT", ui.search, "RIGHT", 12, 0)
    ui.prof:SetSelected("all", str("CRAFT_ALL_PROFS", "All professions"))
    ui.mine = C.Label(dir, "", "help", Theme.Color.white)
    ui.mine:SetPoint("TOPLEFT", 14, -38)
    ui.mine:SetPoint("RIGHT", dir, "RIGHT", -14, 0)
    if ui.mine.SetMaxLines then pcall(ui.mine.SetMaxLines, ui.mine, 1) end
    local headings = CreateFrame("Frame", nil, dir)
    headings:SetPoint("TOPLEFT", 10, -58)
    headings:SetPoint("TOPRIGHT", -10, -58)
    headings:SetHeight(21)
    local directoryBand = headings:CreateTexture(nil, "BACKGROUND")
    directoryBand:SetTexture(Theme.Media("sanctum_row_shade")); directoryBand:SetAllPoints()
    ui.dirHeader = C.Label(headings, "", "label", Theme.Color.gold)
    ui.dirHeader:SetPoint("LEFT", 10, 0)
    ui.dirProfession = C.Label(headings, (GW.L.UI_6F528041B7E1 or "Profession"), "help", Theme.Color.gold)
    ui.dirProfession:SetPoint("LEFT", 252, 0)
    ui.dirPeople = C.Label(headings, (GW.L.UI_A068A233B98D or "Available guild crafters"), "help", Theme.Color.gold)
    ui.dirPeople:SetPoint("LEFT", 394, 0)
    ui.dirActions = C.Label(headings, (GW.L.UI_C3CD636A585B or "Actions"), "help", Theme.Color.gold)
    ui.dirActions:SetPoint("RIGHT", -32, 0)
    ui.rows = {}
    for i = 1, ROWS do
        local r = row(dir, W, 38, true, function(r) Crafts.RequestRow(ui, r) end, str("CRAFT_REQUEST", "Request craft"))
        local y = -DIR_START - (i - 1) * DIR_STEP
        r:SetPoint("TOPLEFT", 8, y)
        r:SetPoint("TOPRIGHT", -8, y)
        r.recipeIcon = r:CreateTexture(nil, "ARTWORK")
        r.recipeIcon:SetTexture(Theme.Icon("nav_crafts")); r.recipeIcon:SetSize(21, 21)
        r.recipeIcon:SetPoint("LEFT", 11, 0)
        r.profession = C.Label(r, "", "body", Theme.Color.white)
        r.profession:SetPoint("LEFT", 252, 0)
        r.profession:SetWidth(130)
        r.profession:SetWordWrap(false)
        r.people = C.Label(r, "", "help", Theme.Color.white)
        r.people:SetPoint("LEFT", 394, 0)
        r.people:SetPoint("RIGHT", r, "RIGHT", -138, 0)
        r.people:SetWordWrap(false)
        ui.rows[i] = r
    end
    ui.dirEmptyCard = C.EmptyState(dir, "No crafters shared yet", "", false)
    ui.dirEmptyCard:SetPoint("TOPLEFT", 18, -153)
    ui.dirEmptyCard:SetPoint("BOTTOMRIGHT", -18, 18)
    ui.dirEmpty = ui.dirEmptyCard.body
    local emptyIcon = dir:CreateTexture(nil, "ARTWORK")
    emptyIcon:SetTexture(Theme.Icon("nav_crafts")); emptyIcon:SetSize(34, 34)
    emptyIcon:SetPoint("BOTTOM", ui.dirEmptyCard, "TOP", 0, 6)
    ui.dirEmptyIcon = emptyIcon

    -- My wishlist -------------------------------------------------
    local wish = CreateFrame("Frame", nil, f)
    wish:SetPoint("TOPLEFT", 8, -78)
    wish:SetPoint("BOTTOMRIGHT", -8, 32)
    panel(wish)
    ui.wish = wish
    local iCap = C.Label(wish, str("WISH_INSTANCE", "Raid or dungeon"), "help", Theme.Color.gold)
    iCap:SetPoint("TOPLEFT", 14, -8)
    local narrow = W < 762
    local fieldW = narrow and math.min(184, math.floor((W - 58) / 2)) or 210
    local function instOpts()
        local opts, j = {}, nil
        for j = 1, #Lo().INSTANCES do opts[#opts + 1] = { id = Lo().INSTANCES[j].id, label = Lo().INSTANCES[j].name } end
        return opts
    end
    ui.wInst = C.Dropdown(wish, fieldW, instOpts, function(id)
        ui.wInstId, ui.wBoss = id, 0
        ui.wBossDD:SetSelected(0, str("WISH_ANY_BOSS", "Any boss"))
        Crafts.Refresh(ui)
    end)
    ui.wInst:SetPoint("TOPLEFT", 14, -25)
    local bCap = C.Label(wish, str("WISH_BOSS", "Boss"), "help", Theme.Color.gold)
    bCap:SetPoint("LEFT", iCap, "LEFT", fieldW + 10, 0)
    ui.wBossDD = C.Dropdown(wish, fieldW, function()
        local inst = Lo().Get(ui.wInstId)
        local opts = { { id = 0, label = str("WISH_ANY_BOSS", "Any boss") } }
        local j
        for j = 1, #(inst and inst.bosses or {}) do opts[#opts + 1] = { id = j, label = inst.bosses[j].name } end
        return opts
    end, function(id) ui.wBoss = tonumber(id) or 0 end)
    ui.wBossDD:SetPoint("LEFT", ui.wInst, "RIGHT", 10, 0)
    local dCap = C.Label(wish, str("WISH_DROPS", "Notable drops"), "help", Theme.Color.gold)
    if narrow then dCap:SetPoint("TOPLEFT", 14, -53)
    else dCap:SetPoint("LEFT", bCap, "LEFT", fieldW + 10, 0) end
    ui.wDrop = C.Dropdown(wish, fieldW, function()
        local inst = Lo().Get(ui.wInstId)
        local opts, j, k = {}, nil, nil
        for j = 1, #(inst and inst.bosses or {}) do
            if (ui.wBoss or 0) == 0 or ui.wBoss == j then
                for k = 1, #inst.bosses[j].items do
                    if #opts < 14 then opts[#opts + 1] = { id = inst.bosses[j].items[k], label = inst.bosses[j].items[k] } end
                end
            end
        end
        if #opts == 0 then opts[1] = { id = "", label = str("WISH_NO_DROPS", "None listed: type the name") } end
        return opts
    end, function(id) if id and id ~= "" then ui.wItem:SetText(id) end end)
    ui.wDrop:SetPoint("TOPLEFT", dCap, "BOTTOMLEFT", 0, -2)
    ui.wDrop:SetSelected("", str("WISH_PICK", "Pick a drop…"))
    local itCap = C.Label(wish, str("WISH_ITEM", "Item (any item, by name)"), "help", Theme.Color.gold)
    local itemX = narrow and (fieldW + 24) or 14
    itCap:SetPoint("TOPLEFT", itemX, -53)
    ui.wItem = C.EditBox(wish, narrow and fieldW or 300, 24, 60)
    ui.wItem:SetPoint("TOPLEFT", itCap, "BOTTOMLEFT", 0, -2)
    ui.wPrio, ui.wPrioPills = 2, {}
    local px = 14
    local p
    for p = 1, 3 do
        local pill = C.FilterPill(wish, Wl().PrioLabel(p), function()
            ui.wPrio = p
            local j
            for j = 1, #ui.wPrioPills do ui.wPrioPills[j]:SetSelected(j == p) end
        end)
        pill:SetPoint("TOPLEFT", px, -97)
        pill:SetSelected(p == 2)
        px = px + ((pill.FittedWidth and pill:FittedWidth()) or 90) + 6
        ui.wPrioPills[p] = pill
    end
    ui.wAdd = C.Button(wish, str("WISH_ADD", "Add to wishlist"), 150, 26, function()
        local ok, why = Wl().Add({ inst = ui.wInstId, boss = ui.wBoss, item = ui.wItem:GetText(), prio = ui.wPrio })
        result(ui, ok, why)
        if ok then ui.wItem:SetText("") end
        Crafts.Refresh(ui)
    end, "purple")
    ui.wAdd:SetPoint("TOPRIGHT", -16, -97)
    ui.wHead = C.Label(wish, "", "label", Theme.Color.gold)
    ui.wHead:SetPoint("TOPLEFT", 14, -125)
    ui.wRows = {}
    for i = 1, WISH_ROWS do
        local r = row(wish, W, 40, true, function(r)
            if r._e then
                local ok, why = Wl().Remove(r._e.inst, r._e.item)
                result(ui, ok, why)
                Crafts.Refresh(ui)
            end
        end, str("WISH_REMOVE", "Remove"))
        r.ask = C.Button(r, str("WISH_ASK", "Ask the guild"), 120, 24, function() Crafts.AskLoot(ui, r._e) end)
        r.ask:SetPoint("RIGHT", r.btn, "LEFT", -8, 0)
        r.title:SetPoint("RIGHT", r, "RIGHT", -270, 0)
        r.sub:SetPoint("RIGHT", r, "RIGHT", -270, 0)
        local y = -WISH_START - (i - 1) * WISH_STEP
        r:SetPoint("TOPLEFT", 8, y)
        r:SetPoint("TOPRIGHT", -8, y)
        ui.wRows[i] = r
    end

    local preview = CreateFrame("Frame", nil, wish)
    preview:SetPoint("TOPRIGHT", -10, -125)
    preview:SetPoint("BOTTOMRIGHT", -10, 9)
    preview:SetWidth(290)
    panel(preview)
    ui.wLootPreview = preview
    ui.wLootTitle = C.Label(preview, (GW.L.UI_72FE8B37A3D8 or "Boss Loot"), "section", Theme.Color.gold)
    ui.wLootTitle:SetPoint("TOPLEFT", 16, -11)
    ui.wLootTitle:SetWidth(258)
    ui.wLootTitle:SetWordWrap(false)
    local previewHead = C.Label(preview, (GW.L.UI_C014FF014AF7 or "Item and who wants it"), "label", Theme.Color.gold)
    previewHead:SetPoint("TOPLEFT", 14, -39)
    local full = C.Button(preview, (GW.L.UI_BDD1C9AB7A29 or "Browse boss loot"), 138, 24, function()
        ui.lInstId = ui.wInstId
        ui.lInst:SetSelected(ui.lInstId, Lo().Get(ui.lInstId).name)
        Crafts.SetView(f, "loot")
    end, "purple")
    full:SetPoint("BOTTOMRIGHT", -12, 12)
    ui.wLootRows = {}
    for i = 1, 5 do
        local item = C.Label(preview, "", "label", Theme.Color.white)
        item:SetPoint("TOPLEFT", 14, -62 - (i - 1) * 37)
        item:SetPoint("TOPRIGHT", -14, -62 - (i - 1) * 37)
        item:SetWordWrap(false)
        local want = C.Label(preview, "", "help", Theme.Color.gold)
        want:SetPoint("TOPLEFT", item, "BOTTOMLEFT", 0, -2)
        want:SetPoint("RIGHT", preview, "RIGHT", -14, 0)
        want:SetWordWrap(false)
        ui.wLootRows[i] = {item = item, want = want}
    end

    -- Boss loot ---------------------------------------------------
    local loot = CreateFrame("Frame", nil, f)
    loot:SetPoint("TOPLEFT", 8, -78)
    loot:SetPoint("BOTTOMRIGHT", -8, 32)
    panel(loot)
    ui.loot = loot
    local lCap = C.Label(loot, str("WISH_INSTANCE", "Raid or dungeon"), "help", Theme.Color.gold)
    lCap:SetPoint("TOPLEFT", 14, -12)
    ui.lInst = C.Dropdown(loot, 210, instOpts, function(id) ui.lInstId = id; ui.page = 1; Crafts.Refresh(ui) end)
    ui.lInst:SetPoint("TOPLEFT", 127, -7)
    ui.lNote = C.Label(loot, str("LOOT_NOTE", "Notable drops only. Anyone can wish for other items by name on My wishlist."), "help", Theme.Color.white)
    ui.lNote:SetPoint("TOPLEFT", 14, -38)
    ui.lNote:SetPoint("RIGHT", loot, "RIGHT", -16, 0)
    if ui.lNote.SetMaxLines then pcall(ui.lNote.SetMaxLines, ui.lNote, 1) end
    local whoX = math.floor(W * 0.45)
    local itemHead = C.Label(loot, (GW.L.UI_ECDDA59AEA5E or "Item"), "label", Theme.Color.gold)
    itemHead:SetPoint("TOPLEFT", 16, -56)
    local whoHead = C.Label(loot, (GW.L.UI_B7B2A9413A3C or "Guild members who want it"), "label", Theme.Color.gold)
    whoHead:SetPoint("TOPLEFT", whoX, -56)
    ui.lLines = {}
    for i = 1, LOOT_LINES do
        local y = -LOOT_START - (i - 1) * LOOT_STEP
        local item = C.Label(loot, "", "help", Theme.Color.white)
        item:SetPoint("TOPLEFT", 16, y)
        if item.SetWidth then item:SetWidth(whoX - 25) end
        if item.SetMaxLines then pcall(item.SetMaxLines, item, 1) end
        local who = C.Label(loot, "", "help", Theme.Color.white)
        who:SetPoint("TOPLEFT", whoX, y)
        who:SetPoint("RIGHT", loot, "RIGHT", -16, 0)
        if who.SetMaxLines then pcall(who.SetMaxLines, who, 1) end
        ui.lLines[i] = { item = item, who = who }
    end

    ui.view = ui.view or "crafters"
    ui.wInstId, ui.lInstId = "mc", "mc"
    ui.wInst:SetSelected("mc", Lo().Get("mc").name)
    ui.lInst:SetSelected("mc", Lo().Get("mc").name)
    ui.wBoss = 0
    ui.wBossDD:SetSelected(0, str("WISH_ANY_BOSS", "Any boss"))
    return ui
end

function Crafts.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.ui = { root = f, page = 1, view = "crafters" }
    return f
end

function Crafts.SetView(f, id)
    local ui = f.ui or f
    ui.view, ui.page, ui._msg = id, 1, nil
    Crafts.Refresh(ui)
end

-- ------------------------------------------------------------ actions

function Crafts.RequestRow(ui, r)
    local hit = r._hit
    if not hit then return end
    local names = {}
    local i
    for i = 1, math.min(#hit.crafters, 3) do names[i] = hit.crafters[i].name end
    local who = (#names == 1) and names[1] or nil
    local R = GW.Data.Requests
    local guild = GW.Identity.GuildKey()
    local audience = who and string.format(str("CRAFT_REQ_ASKS", "It asks %s."), who)
        or string.format(str("CRAFT_REQ_ASKS_ANY", "Anyone who can craft it may offer (%s)."), table.concat(names, ", "))
    local function confirm()
        local expiry = R.DefaultExpiry("crafting")
        local duration = str("REQ_EXP_" .. expiry:upper(), expiry)
        local body = string.format(str("CRAFT_REQ_CONFIRM", "Post a crafting request for %s? %s Duration: %s unless extended."),
            hit.recipe, audience, duration)
        C.Confirm(str("CRAFT_REQUEST", "Request craft"), body, str("REQ_POST", "Post"), str("CANCEL", "Cancel"), function()
            if not guild or guild ~= GW.Identity.GuildKey() then
                ui._msg = str("CRAFT_REQ_GUILD_CHANGED", "Your guild changed. Open the crafting request again.")
                Crafts.Refresh(ui)
                return
            end
            if R.DefaultExpiry("crafting") ~= expiry then
                confirm()
                return
            end
            local rec, why = Cr().RequestCraft(hit.recipe, who or names, hit.key)
            if rec then
                ui._msg = string.format(str("CRAFT_REQ_DONE", "Posted on Requests: %s."), rec.title or hit.recipe)
            else
                result(ui, false, why)
            end
            Crafts.Refresh(ui)
        end)
    end
    confirm()
end

function Crafts.AskLoot(ui, e)
    if not e then return end
    local R = GW.Data.Requests
    local inst = Lo().Get(e.inst)
    local boss = Lo().BossName(e.inst, e.boss)
    local where = inst and inst.name or ""
    if boss then where = boss .. ", " .. where end
    local rec, why = R.Create({
        category = "loot",
        title = string.format(str("WISH_REQ_TITLE", "Looking for: %s"), e.item),
        description = string.format(str("WISH_REQ_DESC", "I'm after %s (%s). If you have a spare, or are going there, let me know."), e.item, where),
        expiresIn = R.ExpirySeconds(R.DefaultExpiry("loot")),
    })
    if rec then
        ui._msg = string.format(str("CRAFT_REQ_DONE", "Posted on Requests: %s."), rec.title or e.item)
    else
        result(ui, false, why)
    end
    Crafts.Refresh(ui)
end

-- ------------------------------------------------------------ paint

local function paintCrafters(ui)
    local q = plain(ui.search:GetText()) or ""
    local mine = Cr().MyProfessions()
    local parts, i = {}, nil
    for i = 1, #mine do
        local m = mine[i]
        local s = Cr().ProfLabel(m.key) .. " " .. m.skill
        if m.count > 0 then s = s .. " (" .. GW.Plural(m.count, "CRAFT_RECIPE1", "CRAFT_RECIPES", "%d recipe", "%d recipes") .. ")" end
        parts[#parts + 1] = s
    end
    Theme.SetText(ui.mine, #parts > 0 and (str("CRAFT_YOU", "You:") .. " " .. table.concat(parts, ", ") .. ".  " .. str("CRAFT_OPEN_HINT", "Open a profession window once to share its recipes."))
        or str("CRAFT_NONE_MINE", "No professions read yet. Open your profession window once and Guild Gate shares what you can craft."), "help")
    -- Ask for lists we know about but do not hold (a couple at a time).
    if GW.Sync and GW.Sync.AskRecipes and GW.Shell and GW.Shell.IsShown and GW.Shell.IsShown() then
        local miss = Cr().Missing(2)
        for i = 1, #miss do GW.Sync.AskRecipes(miss[i].owner, miss[i].key, miss[i].hash, miss[i].cursor) end
    end
    local list, mode = {}, "search"
    if #q >= 2 then
        list = Cr().Search(q, ui.profKey)
    elseif ui.profKey then
        mode = "crafters"
        local cs = Cr().Crafters(ui.profKey)
        for i = 1, #cs do list[#list + 1] = { crafter = cs[i] } end
    else
        mode = "overview"
        list = Cr().Overview()
    end
    local perPage = visibleRows(ui, DIR_START, DIR_STEP, ROWS)
    local showColumns = mode == "search" and (ui.root:GetWidth() or 0) >= 780
    C.SetShown(ui.dirProfession, showColumns)
    C.SetShown(ui.dirPeople, showColumns)
    C.SetShown(ui.dirActions, mode == "search")
    local heading = mode == "search" and (showColumns and "Recipe" or "Recipe and available guild crafters")
        or (mode == "crafters" and "Guild crafters" or "Professions shared by your guild")
    Theme.SetText(ui.dirHeader, heading, "label")
    local pages = math.max(1, math.ceil(#list / perPage))
    ui.page = math.max(1, math.min(pages, ui.page or 1))
    local first = (ui.page - 1) * perPage
    for i = 1, ROWS do
        local r, it = ui.rows[i], i <= perPage and list[first + i] or nil
        r._hit = nil
        C.SetShown(r, it ~= nil)
        if it then
            r.title:ClearAllPoints()
            if showColumns then
                r.title:SetPoint("LEFT", 40, 0)
                r.title:SetWidth(200)
            else
                r.title:SetPoint("TOPLEFT", 39, -4)
                r.title:SetPoint("RIGHT", r, "RIGHT", -136, 0)
            end
            r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -3)
            r.sub:SetPoint("RIGHT", r, "RIGHT", -136, 0)
            C.SetShown(r.sub, not showColumns)
            C.SetShown(r.profession, showColumns)
            C.SetShown(r.people, showColumns)
            if mode == "search" then
                r._hit = it
                Theme.SetText(r.title, it.recipe, "section")
                local profession, people = Cr().ProfLabel(it.key), nameList(it.crafters, 5, true)
                if showColumns then
                    Theme.SetText(r.profession, profession, "body")
                    Theme.SetText(r.people, people, "help")
                else
                    Theme.SetText(r.sub, profession .. "  ·  " .. people, "help")
                end
                C.SetShown(r.btn, true)
            elseif mode == "crafters" then
                local c = it.crafter
                Theme.SetText(r.title, c.name, "section")
                local sub = Cr().ProfLabel(ui.profKey) .. " " .. c.skill .. (c.max > 0 and ("/" .. c.max) or "")
                if c.count > 0 then sub = sub .. "  ·  " .. GW.Plural(c.count, "CRAFT_RECIPE1", "CRAFT_RECIPES", "%d recipe", "%d recipes") end
                if c.online then sub = sub .. "  ·  |cff4fd16a" .. str("ONLINE", "Online") .. "|r" end
                Theme.SetText(r.sub, sub, "help")
                C.SetShown(r.btn, false)
            else
                Theme.SetText(r.title, it.label, "section")
                Theme.SetText(r.sub, GW.Plural(#it.crafters, "CRAFT_CRAFTER1", "CRAFT_CRAFTERS", "%d crafter", "%d crafters")
                    .. ":  " .. nameList(it.crafters, 6, true), "help")
                C.SetShown(r.btn, false)
            end
        end
    end
    local empty = ""
    if #list == 0 then
        if mode == "search" and #q >= 2 then
            empty = string.format(str("CRAFT_NO_HITS", "Nobody in the guild has shared a recipe matching \"%s\" yet."), q)
        elseif mode == "overview" then
            empty = str("CRAFT_EMPTY", "No crafters shared yet. When guildmates with Guild Gate open their profession window, what they can craft shows here. Type two or more letters to search recipes.")
        else
            empty = str("CRAFT_NO_CRAFTERS", "Nobody with this profession has shared yet.")
        end
    end
    if empty ~= "" then
        local header = mode == "search" and "No matching recipes" or "No crafters shared yet"
        ui.dirEmptyCard:SetMessage(header, empty)
    end
    C.SetShown(ui.dirEmptyCard, empty ~= "")
    C.SetShown(ui.dirEmptyIcon, empty ~= "")
    return pages
end

local function paintWishlist(ui)
    local h, w = ui.root:GetHeight() or 0, ui.root:GetWidth() or 0
    local showPreview = w >= 790 and h >= 430
    C.SetShown(ui.wLootPreview, showPreview)
    if showPreview then
        local groups = Wl().ForInstance(ui.wInstId)
        local inst = Lo().Get(ui.wInstId)
        Theme.SetText(ui.wLootTitle, inst and ("Boss loot — " .. inst.name) or (GW.L.UI_8891FC6AF6EA or "Boss loot"), "section")
        local relevant, boss = {}, Lo().BossName(ui.wInstId, ui.wBoss)
        local max = math.min(#ui.wLootRows, math.max(1, math.floor((h - 330) / 37)))
        for _, group in ipairs(groups) do
            if not boss or group.name == boss then
                for _, item in ipairs(group.items or {}) do
                    if #relevant < max then relevant[#relevant + 1] = item end
                end
            end
        end
        for i, entry in ipairs(ui.wLootRows) do
            local item = relevant[i]
            C.SetShown(entry.item, item ~= nil or i == 1)
            C.SetShown(entry.want, item ~= nil)
            Theme.SetText(entry.item, item and item.item or (i == 1 and "No notable drops in this selection." or ""), "label")
            Theme.SetText(entry.want, item and (#item.wanters > 0 and wantersText(item.wanters, 3) or "Nobody has wished for it yet.") or "", "help")
        end
    end
    local mine = Wl().Mine()
    Theme.SetText(ui.wHead, string.format(str("WISH_HEAD", "My wishlist (%d of %d)"), #mine, Wl().MAX_ITEMS), "label")
    local perPage = visibleRows(ui, WISH_START, WISH_STEP, WISH_ROWS)
    local pages = math.max(1, math.ceil(#mine / perPage))
    ui.page = math.max(1, math.min(pages, ui.page or 1))
    local first = (ui.page - 1) * perPage
    local i
    for i = 1, WISH_ROWS do
        local r, e = ui.wRows[i], i <= perPage and mine[first + i] or nil
        r._e = e
        C.SetShown(r, e ~= nil)
        if e then
            local y = -WISH_START - (i - 1) * WISH_STEP
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 8, y)
            r:SetPoint("TOPRIGHT", showPreview and -312 or -8, y)
            local inst = Lo().Get(e.inst)
            local sub = (inst and inst.name or e.inst)
            local boss = Lo().BossName(e.inst, e.boss)
            if boss then sub = sub .. "  ·  " .. boss end
            sub = sub .. "  ·  " .. Wl().PrioLabel(e.prio)
            Theme.SetText(r.title, e.item, "section")
            Theme.SetText(r.sub, sub, "help")
        end
    end
    if #mine == 0 and not ui._msg then
        ui._hint = str("WISH_EMPTY", "Nothing on your wishlist yet. Pick a raid or dungeon, then a drop (or type any item), and press Add.")
    else
        ui._hint = nil
    end
    return pages
end

local function paintLoot(ui)
    local groups = Wl().ForInstance(ui.lInstId)
    local lines, i = {}, nil
    for i = 1, #groups do
        local g = groups[i]
        if #g.items > 0 then
            lines[#lines + 1] = { head = g.name }
            local j
            for j = 1, #g.items do lines[#lines + 1] = { it = g.items[j] } end
        end
    end
    local perPage = visibleRows(ui, LOOT_START, LOOT_STEP, LOOT_LINES)
    local pages = math.max(1, math.ceil(#lines / perPage))
    ui.page = math.max(1, math.min(pages, ui.page or 1))
    local first = (ui.page - 1) * perPage
    for i = 1, LOOT_LINES do
        local slot, ln = ui.lLines[i], i <= perPage and lines[first + i] or nil
        C.SetShown(slot.item, ln ~= nil)
        C.SetShown(slot.who, ln ~= nil)
        if ln and ln.head then
            Theme.SetText(slot.item, ln.head, "label")
            Theme.SetTextColor(slot.item, Theme.Color.gold)
            Theme.SetText(slot.who, "", "help")
        elseif ln then
            Theme.SetText(slot.item, "   " .. ln.it.item, "help")
            Theme.SetTextColor(slot.item, Theme.Color.white)
            if #ln.it.wanters > 0 then
                Theme.SetText(slot.who, str("LOOT_WANTED_BY", "Wanted by:") .. " " .. wantersText(ln.it.wanters, 5), "help")
                Theme.SetTextColor(slot.who, Theme.Color.white)
            else
                Theme.SetText(slot.who, str("LOOT_NOBODY", "nobody yet"), "help")
                Theme.SetTextColor(slot.who, Theme.Color.silver)
            end
        else
            Theme.SetText(slot.item, "", "help")
            Theme.SetText(slot.who, "", "help")
        end
    end
    return pages
end

function Crafts.Refresh(ui)
    if not ui then return end
    if ui.ui then ui = ui.ui end
    local f = ui.root
    if f.IsShown and not f:IsShown() then return end
    build(f)
    local i
    for i = 1, #ui.pills do ui.pills[i]:SetSelected(ui.pills[i]._id == ui.view) end
    C.SetShown(ui.dir, ui.view == "crafters")
    C.SetShown(ui.wish, ui.view == "wishlist")
    C.SetShown(ui.loot, ui.view == "loot")
    ui._hint = nil
    local pages = 1
    local headings = {
        crafters = {"Crafts & Loot — Crafters", "Find guild crafters and request a recipe."},
        wishlist = {"Crafts & Loot — My Wishlist", "Track the items you want and ask your guild for help."},
        loot = {"Crafts & Loot — Boss Loot", "See notable drops and the guild members who want them."},
    }
    local heading = headings[ui.view] or headings.crafters
    Theme.SetText(ui.title, heading[1], "section")
    Theme.SetText(ui.subtitle, heading[2], "body")
    if ui.view == "crafters" then pages = paintCrafters(ui)
    elseif ui.view == "wishlist" then pages = paintWishlist(ui)
    else pages = paintLoot(ui) end
    ui.pager:SetPage(ui.page, pages)
    C.SetShown(ui.pager, pages > 1)
    local msg = ui._msg or ui._hint
    if not msg and GW.Sync and GW.Sync.StatusText then msg = GW.Sync.StatusText() end
    Theme.SetText(ui.msg, msg or "", "help")
end

function Crafts.UI(f) return f and f.ui end
