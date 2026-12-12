-- Guild Gate — roster builder panel (0.1.0-alpha.36).
-- One activity's sign-ups on the left, its groups on the right (one
-- party of five, or a raid of up to eight groups), balance and
-- warnings underneath. The organizer and officers click (or drag) a
-- name into a slot; everyone else sees the same roster, read-only.
-- "Invite all" invites the placed players (or everyone going) only
-- when pressed, a few at a time. Built the first time it is opened.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local Panel = {}
GW.RosterPanel = Panel

local PW, PH = 1040, 592
local POOL_ROWS, BENCH_ROWS = 13, 4
local LOOT_ROWS = 10
local ui

local function str(k, fb) return (GW.L and GW.L[k]) or fb end
local function R() return GW.Data.Roster end
local function A() return GW.Data.Activities end

local function currentActivity()
    if not (ui and ui.cover:IsShown() and ui._id) then return end
    local act
    if ui._guildKey == GW.Identity.GuildKey() then act = A().Get(ui._id) end
    if not act then Panel.Close() end
    return act
end

local ROLE_SHORT = { tank = "ROLE_TANK_SHORT", healer = "ROLE_HEALER_SHORT", damage = "ROLE_DAMAGE_SHORT" }
local ROLE_FB = { tank = "Tank", healer = "Heal", damage = "DPS" }
local function roleShort(r) return str(ROLE_SHORT[r] or "", ROLE_FB[r] or "") end

local function classRGB(file)
    if file and GW.Compat and GW.Compat.ClassColor then
        local r, g, b = GW.Compat.ClassColor(file)
        if r then return r, g, b end
    end
    return 1, 1, 1
end

local function focusFrame()
    if GetMouseFoci then
        local ok, t = pcall(GetMouseFoci)
        if ok and type(t) == "table" then return t[1] end
    end
    if GetMouseFocus then
        local ok, f = pcall(GetMouseFocus)
        if ok then return f end
    end
    return nil
end

-- One person line (sign-up list, bench, or a group slot). Frameless:
-- class crest, class-coloured name, role and level; hover glow.
local function personRow(parent, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(b)
    Theme.NativeHighlight(hl, 0.4)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints(b)
    Theme.SetColorTexture(b.sel, Theme.Color.amethystBright, 0.35)
    b.sel:Hide()
    b.icon = C.ClassIcon(b, h - 6)
    b.icon:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.name = Theme.CreateFontString(b, "OVERLAY", "help")
    b.name:SetPoint("LEFT", b, "LEFT", h + 2, 0)
    b.name:SetPoint("RIGHT", b, "RIGHT", -58, 0)
    if b.name.SetJustifyH then b.name:SetJustifyH("LEFT") end
    if b.name.SetMaxLines then pcall(b.name.SetMaxLines, b.name, 1) end
    b.tag = Theme.CreateFontString(b, "OVERLAY", "help")
    Theme.SetTextColor(b.tag, Theme.Color.gold)
    b.tag:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b.tag:SetWidth(36)
    -- 0.1.0-alpha.37: frameless role glyph (no ring), left of the level.
    b.roleIcon = C.RoleIcon(b, h - 8)
    b.roleIcon:SetPoint("RIGHT", b, "RIGHT", -42, 0)
    if b.tag.SetJustifyH then b.tag:SetJustifyH("RIGHT") end
    b.rule = Theme.GiltRule(b, 2, "ARTWORK", 1)
    if b.rule then
        b.rule:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 0)
        b.rule:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 0)
        if b.rule.SetAlpha then b.rule:SetAlpha(0.35) end
    end
    if b.RegisterForDrag then b:RegisterForDrag("LeftButton") end
    b:SetScript("OnClick", function(self) Panel.ClickRow(self) end)
    b:SetScript("OnDragStart", function(self) if self._e then Panel.Select(self._e.name) end end)
    b:SetScript("OnDragStop", function(self)
        local target = focusFrame()
        if target and target ~= self and target._dropKind then Panel.Drop(target) end
    end)
    b:SetScript("OnEnter", function(self)
        local e = self._e
        if not (e and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(e.name, classRGB(e.class))
        local line = (e.className or "") .. ((e.level and (" · " .. str("LEVEL_SHORT", "Level") .. " " .. e.level)) or "")
        if line ~= "" then GameTooltip:AddLine(line, 1, 1, 1) end
        GameTooltip:AddLine(A().RoleLabel(e.role) .. (e.chosenRole and "" or (" " .. str("ROSTER_ROLE_USUAL", "(usual for class)"))), 1, 1, 1)
        if e.seat == "waitlist" then GameTooltip:AddLine(str("ROSTER_TIP_WAITLIST", "On the waitlist"), 0.83, 0.69, 0.22) end
        if e.status == "tentative" then GameTooltip:AddLine(str("ROSTER_TIP_TENTATIVE", "Tentative"), 0.83, 0.69, 0.22) end
        if e.online == false then GameTooltip:AddLine(str("ROSTER_TIP_OFFLINE", "Offline"), 0.83, 0.69, 0.22) end
        if e.note then GameTooltip:AddLine("“" .. e.note .. "”", 1, 1, 1, true) end
        -- 0.1.0-alpha.37: what they want from this raid or dungeon.
        local W = GW.Data.Wishlist
        local inst = ui and ui._inst
        if W and inst then
            local wants = W.PersonWants(e.name, inst.id)
            local k
            for k = 1, math.min(#wants, 4) do
                local wl = wants[k]
                GameTooltip:AddLine(string.format(str("ROSTER_TIP_WANTS", "Wants: %s"), wl.item)
                    .. (wl.boss and (" (" .. wl.boss .. ")") or ""), 0.83, 0.69, 0.22)
            end
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    function b:SetPerson(e, emptyText)
        self._e = e
        if e then
            self.icon:SetClass(e.className, e.class)
            C.SetShown(self.icon, e.class ~= nil)
            Theme.SetText(self.name, e.name, "help")
            Theme.SetTextColor(self.name, { classRGB(e.class) })
            if self.roleIcon.SetRole then self.roleIcon:SetRole(e.role) end
            C.SetShown(self.roleIcon, true)
            local tag = e.level and tostring(e.level) or ""
            if e.seat == "waitlist" then tag = "W " .. tag
            elseif e.status == "tentative" then tag = "? " .. tag end
            tag = tag:gsub("%s+$", "")
            Theme.SetText(self.tag, tag, "help")
        else
            C.SetShown(self.icon, false)
            C.SetShown(self.roleIcon, false)
            Theme.SetText(self.name, emptyText or "", "help")
            Theme.SetTextColor(self.name, Theme.Color.dimSilver)
            Theme.SetText(self.tag, "", "help")
        end
        if self.sel then C.SetShown(self.sel, e ~= nil and ui and ui.selected ~= nil and A().SamePlayer(ui.selected, e.name)) end
    end
    return b
end

local function rosterSurface(parent)
    local surface = parent:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-1))
    Theme.SetColorTexture(surface, Theme.Color.plumPanel or Theme.Color.black, 0.64)
    return surface
end

local function build()
    if ui then return ui end
    local host = GW.Shell and GW.Shell.GetFrame and GW.Shell.GetFrame()
    if not host then return nil end
    local cover = CreateFrame("Frame", nil, host)
    cover:SetAllPoints(host)
    if cover.SetFrameStrata then cover:SetFrameStrata("DIALOG") end
    if cover.SetFrameLevel and host.GetFrameLevel then cover:SetFrameLevel((host:GetFrameLevel() or 0) + 60) end
    if cover.EnableMouse then cover:EnableMouse(true) end
    local dim = cover:CreateTexture(nil, "BACKGROUND")
    dim:SetPoint("TOPLEFT", 14, -14)
    dim:SetPoint("BOTTOMRIGHT", -14, 14)
    Theme.SetColorTexture(dim, Theme.Color.black, 0.78)
    local base = CreateFrame("Frame", nil, cover)
    base:SetSize(PW, PH)
    base:SetPoint("CENTER", cover, "CENTER", 0, -8)
    if GW.Lita and GW.Lita.Inset then
        local inset = GW.Lita.Inset(base)
        inset:SetAllPoints(base)
        if GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(inset) end
    end
    local p = CreateFrame("Frame", nil, base)
    p:SetAllPoints(base)
    if p.SetFrameLevel and base.GetFrameLevel then p:SetFrameLevel((base:GetFrameLevel() or 0) + 4) end
    p.cover = cover
    ui = p

    p.title = Theme.CreateFontString(p, "OVERLAY", "title")
    Theme.SetTextColor(p.title, Theme.Color.gold)
    p.title:SetPoint("TOPLEFT", 30, -22)
    p.title:SetWidth(PW - 200)
    if p.title.SetMaxLines then pcall(p.title.SetMaxLines, p.title, 1) end
    p.meta = Theme.CreateFontString(p, "OVERLAY", "help")
    Theme.SetTextColor(p.meta, Theme.Color.white)
    p.meta:SetPoint("TOPLEFT", 30, -52)
    p.meta:SetWidth(PW - 60)
    if p.meta.SetMaxLines then pcall(p.meta.SetMaxLines, p.meta, 1) end
    p.rule = Theme.GiltRule(p, 6, "ARTWORK", 1)
    p.rule:SetPoint("TOPLEFT", 30, -72)
    p.rule:SetPoint("TOPRIGHT", -30, -72)

    -- Keep the roster, groups, bench and balance visually separate.
    local poolSurface = rosterSurface(p)
    poolSurface:SetPoint("TOPLEFT", 22, -78)
    poolSurface:SetSize(278, 326)
    p.benchSurface = rosterSurface(p)
    p.balanceSurface = rosterSurface(p)
    p.poolHead = C.Label(p, "", "label", Theme.Color.gold)
    p.poolHead:SetPoint("TOPLEFT", 30, -84)
    p.pool = {}
    local i
    for i = 1, POOL_ROWS do
        local row = personRow(p, 262, 22)
        row:SetPoint("TOPLEFT", 26, -102 - (i - 1) * 23)
        row._dropKind = "pool"
        p.pool[i] = row
    end
    p.poolPrev = C.Button(p, "<", 30, 20, function() p.poolPage = math.max(1, (p.poolPage or 1) - 1); Panel.Repaint() end)
    p.poolPrev:SetPoint("TOPLEFT", 222, -82)
    p.poolNext = C.Button(p, ">", 30, 20, function() p.poolPage = (p.poolPage or 1) + 1; Panel.Repaint() end)
    p.poolNext:SetPoint("LEFT", p.poolPrev, "RIGHT", 4, 0)
    -- 0.1.0-alpha.37: the left column can show wanted loot instead.
    p.lootBtn = C.Button(p, str("ROSTER_LOOT", "Loot wishes"), 130, 24, function()
        p._lootMode = not p._lootMode
        p.poolPage = 1
        Panel.Repaint()
    end)
    p.lootBtn:SetPoint("TOPRIGHT", p, "TOPRIGHT", -28, -22)
    C.SetTooltip(p.lootBtn, str("TIP_ROSTER_LOOT", "Show the drops people on this roster want from this raid or dungeon (from their wishlists)."))
    p.loot = {}
    for i = 1, LOOT_ROWS do
        local it = C.Label(p, "", "help", Theme.Color.gold)
        it:SetPoint("TOPLEFT", 30, -104 - (i - 1) * 40)
        it:SetWidth(258)
        if it.SetMaxLines then pcall(it.SetMaxLines, it, 1) end
        local who = C.Label(p, "", "help", Theme.Color.white)
        who:SetPoint("TOPLEFT", 30, -122 - (i - 1) * 40)
        who:SetWidth(258)
        if who.SetMaxLines then pcall(who.SetMaxLines, who, 1) end
        p.loot[i] = { item = it, who = who }
    end
    p.benchHead = C.Label(p, "", "label", Theme.Color.gold)
    p.benchHead:SetPoint("TOPLEFT", 30, -408)
    p.bench = {}
    for i = 1, BENCH_ROWS do
        local row = personRow(p, 262, 22)
        row:SetPoint("TOPLEFT", 26, -426 - (i - 1) * 23)
        row._dropKind = "bench"
        p.bench[i] = row
    end

    -- Groups.
    p.groups, p.slots, p.groupSurfaces = {}, {}, {}
    local g
    for g = 1, 8 do
        p.groupSurfaces[g] = rosterSurface(p)
        local head = C.Label(p, string.format(str("ROSTER_GROUP", "Group %d"), g), "label", Theme.Color.gold)
        p.groups[g] = head
        local sIdx
        for sIdx = 1, 5 do
            local row = personRow(p, 170, 22)
            row._dropKind = "slot"
            row._slot = (g - 1) * 5 + sIdx
            p.slots[row._slot] = row
        end
    end

    -- Balance.
    p.balHead = C.Label(p, str("ROSTER_BALANCE", "Role balance"), "label", Theme.Color.gold)
    p.balHead:SetPoint("TOPLEFT", 318, -398)
    p.roles = C.Label(p, "", "body", Theme.Color.white)
    p.roles:SetPoint("TOPLEFT", 318, -418)
    p.roles:SetWidth(690)
    if p.roles.SetMaxLines then pcall(p.roles.SetMaxLines, p.roles, 1) end
    p.classes = C.Label(p, "", "help", Theme.Color.white)
    p.classes:SetPoint("TOPLEFT", 318, -440)
    p.classes:SetWidth(690)
    if p.classes.SetMaxLines then pcall(p.classes.SetMaxLines, p.classes, 1) end
    p.warn = C.Label(p, "", "help", Theme.Color.crimsonBright)
    p.warn:SetPoint("TOPLEFT", 318, -460)
    p.warn:SetWidth(690)
    if p.warn.SetWordWrap then p.warn:SetWordWrap(true) end
    if p.warn.SetMaxLines then pcall(p.warn.SetMaxLines, p.warn, 2) end
    p.status = C.Label(p, "", "help", Theme.Color.gold)
    p.status:SetPoint("BOTTOMLEFT", 30, 58)
    p.status:SetWidth(PW - 60)
    if p.status.SetMaxLines then pcall(p.status.SetMaxLines, p.status, 1) end

    -- Buttons.
    p.close = C.Button(p, str("CHECK_CLOSE", "Close"), 100, 26, function() Panel.Close() end)
    p.close:SetPoint("BOTTOMRIGHT", -28, 20)
    p.invite = C.Button(p, str("ROSTER_INVITE_ALL", "Invite all"), 130, 26, function() Panel.InviteAll() end, "purple")
    p.invite:SetPoint("RIGHT", p.close, "LEFT", -10, 0)
    C.SetTooltip(p.invite, str("TIP_ROSTER_INVITE", "Invites everyone placed in a group (or everyone going, if no groups yet), a few at a time. Turns the party into a raid when needed. Only when you press it."))
    p.stop = C.Button(p, str("ROSTER_STOP", "Stop inviting"), 130, 26, function() if GW.Invite then GW.Invite.Stop() end; Panel.Repaint() end)
    p.stop:SetPoint("RIGHT", p.close, "LEFT", -10, 0)
    p.auto = C.Button(p, str("ROSTER_AUTO", "Auto-fill"), 110, 26, function() Panel.Edit("AutoFill") end, "purple")
    p.auto:SetPoint("BOTTOMLEFT", 26, 20)
    C.SetTooltip(p.auto, str("TIP_ROSTER_AUTO", "Fills empty slots: going before waitlist and tentative, tanks and healers spread across groups."))
    p.clear = C.Button(p, str("ROSTER_CLEAR", "Clear"), 90, 26, function() Panel.Edit("Clear") end)
    p.clear:SetPoint("LEFT", p.auto, "RIGHT", 10, 0)
    p.toBench = C.Button(p, str("ROSTER_TO_BENCH", "Bench"), 90, 26, function() Panel.Edit("ToBench") end)
    p.toBench:SetPoint("LEFT", p.clear, "RIGHT", 10, 0)
    p.unplace = C.Button(p, str("ROSTER_UNPLACE", "Back to list"), 120, 26, function() Panel.Edit("Unassign") end)
    p.unplace:SetPoint("LEFT", p.toBench, "RIGHT", 10, 0)
    p.viewOnly = C.Label(p, str("ROSTER_VIEW_ONLY", "View only: the organizer and officers arrange the groups."), "help", Theme.Color.gold)
    p.viewOnly:SetPoint("BOTTOMLEFT", 30, 26)
    p.viewOnly:SetWidth(560)

    if GW.Invite then GW.Invite.OnChange = function() Panel.Repaint() end end
    cover:Hide()
    return p
end

local function layoutGroups(groups)
    local cols = groups <= 1 and 1 or (groups <= 2 and 2 or 4)
    local single = groups == 1
    local colW = single and 370 or ((cols == 2) and 330 or 170)
    local function move(region, x, y)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", x, y)
    end
    local bx, by = single and 710 or 30, single and -246 or -408
    move(ui.benchHead, bx, by)
    move(ui.benchSurface, bx - 8, by + 6)
    ui.benchSurface:SetSize(single and 284 or 278, 119)
    for i = 1, BENCH_ROWS do move(ui.bench[i], bx - 4, by - 18 - (i - 1) * 23) end

    local rx, ry = single and 710 or 318, single and -84 or -398
    local rw = single and 264 or 690
    move(ui.balanceSurface, rx - 8, ry + 6)
    ui.balanceSurface:SetSize(rw + 20, single and 148 or 106)
    move(ui.balHead, rx, ry)
    move(ui.roles, rx, ry - 20)
    ui.roles:SetWidth(rw)
    if ui.roles.SetHeight then ui.roles:SetHeight(single and 42 or 20) end
    if ui.roles.SetWordWrap then ui.roles:SetWordWrap(single) end
    if ui.roles.SetMaxLines then ui.roles:SetMaxLines(single and 2 or 1) end
    move(ui.classes, rx, ry - (single and 66 or 42))
    ui.classes:SetWidth(rw)
    move(ui.warn, rx, ry - (single and 90 or 62))
    ui.warn:SetWidth(rw)
    local g
    for g = 1, 8 do
        local head = ui.groups[g]
        local on = g <= groups
        C.SetShown(head, on)
        local col, rowN = (g - 1) % cols, math.floor((g - 1) / cols)
        local x, y = 318 + col * (colW + 4), -84 - rowN * 150
        local background = ui.groupSurfaces[g]
        C.SetShown(background, on)
        move(background, x - 4, y + 6)
        background:SetSize(colW + 4, 140)
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", x + 4, y)
        local sIdx
        for sIdx = 1, 5 do
            local row = ui.slots[(g - 1) * 5 + sIdx]
            C.SetShown(row, on)
            row:ClearAllPoints()
            row:SetSize(colW - 4, 22)
            row:SetPoint("TOPLEFT", x, y - 18 - (sIdx - 1) * 24)
        end
    end
end

function Panel.Repaint()
    local act = currentActivity()
    if not act then return end
    local Ro = R()
    local editable = Ro.CanEdit(act)
    ui._editable = editable
    local title = act.title or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    Theme.SetText(ui.title, string.format(str("ROSTER_TITLE", "Roster: %s"), title), "title")
    local bits = {}
    local shape = GW.Data.Templates and GW.Data.Templates.Summary(act) or ""
    if shape ~= "" then bits[#bits + 1] = shape end
    if act.startAt and GW.Time then bits[#bits + 1] = GW.Time.Format(act.startAt) .. " " .. GW.Time.ZoneLabel(act.startAt)
    elseif act.when and act.when ~= "" then bits[#bits + 1] = act.when end
    Theme.SetText(ui.meta, table.concat(bits, "  ·  "), "help")

    local pool = Ro.Pool(act)
    local unplaced, benched, bySlot = {}, {}, {}
    local i
    for i = 1, #pool do
        local e = pool[i]
        if e.slot then bySlot[e.slot] = e
        elseif e.bench then benched[#benched + 1] = e
        else unplaced[#unplaced + 1] = e end
    end
    local r = act.roster or { slots = {} }
    local k, v
    for k, v in pairs(r.slots or {}) do
        if not bySlot[k] then bySlot[k] = { name = v, role = "damage", seat = "unknown", slot = k } end
    end
    -- 0.1.0-alpha.37: loot wishes of the people on this roster.
    local W = GW.Data.Wishlist
    local inst, lootLines = nil, {}
    if W and W.ForActivity then inst, lootLines = W.ForActivity(act) end
    ui._inst = inst
    C.SetShown(ui.lootBtn, inst ~= nil)
    if not inst then ui._lootMode = false end
    local lootMode = ui._lootMode and true or false
    if ui.lootBtn.SetLabel then
        ui.lootBtn:SetLabel(lootMode and str("ROSTER_SHOW_SIGNUPS", "Sign-ups") or str("ROSTER_LOOT", "Loot wishes"))
    end
    local pages
    if lootMode then
        Theme.SetText(ui.poolHead, string.format(str("ROSTER_LOOT_HEAD", "Wanted from %s (%d)"), inst.name, #lootLines), "label")
        pages = math.max(1, math.ceil(#lootLines / LOOT_ROWS))
        ui.poolPage = math.max(1, math.min(pages, ui.poolPage or 1))
        for i = 1, LOOT_ROWS do
            local ln = lootLines[(ui.poolPage - 1) * LOOT_ROWS + i]
            local slot = ui.loot[i]
            C.SetShown(slot.item, true)
            C.SetShown(slot.who, true)
            if ln then
                Theme.SetText(slot.item, ln.item .. "  ·  " .. ln.boss, "help")
                Theme.SetText(slot.who, (GW.Crafts and GW.Crafts._WantersText and GW.Crafts._WantersText(ln.wanters, 4)) or "", "help")
            else
                Theme.SetText(slot.item, (i == 1) and str("ROSTER_LOOT_NONE", "Nobody on this roster has a wish from here yet.") or "", "help")
                Theme.SetText(slot.who, "", "help")
            end
        end
        for i = 1, POOL_ROWS do C.SetShown(ui.pool[i], false) end
    else
        for i = 1, LOOT_ROWS do C.SetShown(ui.loot[i].item, false); C.SetShown(ui.loot[i].who, false) end
        Theme.SetText(ui.poolHead, string.format(str("ROSTER_SIGNUPS", "Sign-ups (%d of %d to place)"), #unplaced, #pool), "label")
        pages = math.max(1, math.ceil(#unplaced / POOL_ROWS))
        ui.poolPage = math.max(1, math.min(pages, ui.poolPage or 1))
        for i = 1, POOL_ROWS do
            local e = unplaced[(ui.poolPage - 1) * POOL_ROWS + i]
            C.SetShown(ui.pool[i], true)
            ui.pool[i]:SetPerson(e, (i == 1 and #unplaced == 0) and str("ROSTER_ALL_PLACED", "Everyone is placed.") or "")
            if ui.pool[i].EnableMouse then ui.pool[i]:EnableMouse(e ~= nil or editable) end
        end
    end
    C.SetShown(ui.poolPrev, pages > 1)
    C.SetShown(ui.poolNext, pages > 1)
    C.SetShown(ui.benchHead, not lootMode)
    for i = 1, BENCH_ROWS do C.SetShown(ui.bench[i], not lootMode) end
    Theme.SetText(ui.benchHead, string.format(str("ROSTER_BENCH", "Bench (%d)"), #benched), "label")
    for i = 1, BENCH_ROWS do
        local e = benched[i]
        local txt = ""
        if i == 1 and #benched == 0 then txt = editable and str("ROSTER_BENCH_EMPTY", "Drop someone here to bench them.") or "" end
        if i == BENCH_ROWS and #benched > BENCH_ROWS then e = nil; txt = string.format(str("ACT_SIGNUP_MORE", ", +%d more"):gsub("^, ", ""), #benched - BENCH_ROWS + 1) end
        ui.bench[i]:SetPerson(e, txt)
    end
    local groups = Ro.Groups(act)
    layoutGroups(groups)
    for i = 1, groups * 5 do ui.slots[i]:SetPerson(bySlot[i], str("ROSTER_EMPTY", "Empty")) end

    local bal = Ro.Balance(act)
    local function part(role, label)
        local need = bal.need[role] or 0
        return label .. " " .. (bal.count[role] or 0) .. (need > 0 and ("/" .. need) or "")
    end
    local rolesLine = groups == 1 and "%s  ·  %s  ·  %s\n%s" or "%s   ·   %s   ·   %s   ·   %s"
    Theme.SetText(ui.roles, string.format(rolesLine,
        part("tank", str("ROLE_TANK_PL", "Tanks")), part("healer", str("ROLE_HEALER_PL", "Healers")),
        part("damage", str("ROLE_DAMAGE_PL", "Damage")),
        string.format(str("ROSTER_PLACED", "%d of %d slots"), bal.placed, Ro.Slots(act))), "body")
    local cls = {}
    for k, v in pairs(bal.classes) do cls[#cls + 1] = { k, v } end
    table.sort(cls, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    local parts = {}
    for i = 1, #cls do
        local cr, cg, cb = classRGB(cls[i][1])
        local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls[i][1]]) or (cls[i][1]:sub(1, 1) .. cls[i][1]:sub(2):lower())
        parts[#parts + 1] = string.format((GW.L.UI_B5031C79BC4A or "|cff%02x%02x%02x%s|r %d"), cr * 255, cg * 255, cb * 255, name, cls[i][2])
    end
    Theme.SetText(ui.classes, #parts > 0 and table.concat(parts, "   ") or str("ROSTER_NO_CLASSES", "Nobody placed yet."), "help")
    local w = bal.warnings
    local shown = {}
    for i = 1, math.min(#w, 4) do shown[i] = w[i] end
    if #w > 4 then shown[#shown + 1] = string.format(str("ROSTER_W_MORE", "+%d more"), #w - 4) end
    Theme.SetText(ui.warn, #shown > 0 and table.concat(shown, "  ") or str("ROSTER_BALANCED", "Looks balanced."), "help")
    Theme.SetTextColor(ui.warn, #w > 0 and Theme.Color.crimsonBright or Theme.Color.online)

    local running = GW.Invite and GW.Invite.Running()
    for _, b in ipairs({ ui.auto, ui.clear, ui.toBench, ui.unplace }) do C.SetShown(b, editable) end
    C.SetShown(ui.viewOnly, not editable)
    C.SetShown(ui.invite, editable and not running)
    C.SetShown(ui.stop, editable and running and true or false)
    local hasSel = ui.selected ~= nil
    if ui.toBench.SetEnabledLook then ui.toBench:SetEnabledLook(hasSel) end
    if ui.unplace.SetEnabledLook then ui.unplace:SetEnabledLook(hasSel) end
    local st = ui._msg
    if running then
        local s = GW.Invite.State()
        st = string.format(str("INVITE_PROGRESS", "Inviting %d of %d…"), s.done, s.total)
        if s.waiting then st = st .. " " .. str("INVITE_WAITING", "Waiting for someone to join so the party can become a raid.") end
    elseif not st and editable then
        st = hasSel and string.format(str("ROSTER_SELECTED", "%s selected: click a slot, Bench, or Back to list."), ui.selected)
            or str("ROSTER_HINT", "Click a name, then a slot (or drag it there). Click two placed names to swap them.")
    end
    Theme.SetText(ui.status, st or "", "help")
end

function Panel.Open(act)
    local guildKey = GW.Identity.GuildKey()
    if not guildKey or type(act) ~= "table" or not act.id or not A().Get(act.id) then return false end
    local p = build()
    if not p then return false end
    p._id, p._guildKey, p._editable = act.id, guildKey, false
    p.selected, p._msg, p.poolPage, p._lootMode = nil, nil, 1, false
    p.cover:Show()
    if p.cover.Raise then pcall(p.cover.Raise, p.cover) end
    Panel.Repaint()
    return true
end

function Panel.Close()
    if ui then
        ui._id, ui._guildKey, ui._editable, ui.selected = nil, nil, false, nil
        ui.cover:Hide()
    end
    if GW.Calendar and GW.Calendar.Repaint then GW.Calendar.Repaint() end
end

function Panel.Shown() return ui ~= nil and ui.cover:IsShown() and true or false end
function Panel.UI() return ui end

function Panel.Select(name)
    if not (currentActivity() and ui._editable) then return end
    ui.selected = name
    ui._msg = nil
    Panel.Repaint()
end

local REASON = { denied = "ROSTER_DENIED", slot = "ROSTER_BAD_SLOT", ["not-signed"] = "ROSTER_NOT_SIGNED", missing = "ROSTER_MISSING" }
local function result(ok, why)
    if why == "cohost-queued" then
        ui._msg = "Roster edit queued. The organizer must receive it."
    elseif why == "sharing" then
        ui._msg = "Guild sharing is unavailable. Try again."
    elseif ok then
        ui._msg = nil
    else
        ui._msg = str(REASON[why] or "CAL_D_FAIL", (GW.L.UI_6311472D0024 or "That didn't go through"))
    end
end

function Panel.Drop(target)
    if not (currentActivity() and ui._editable and ui.selected) then return end
    local name = ui.selected
    local ok, why
    if target._dropKind == "slot" then ok, why = R().Assign(ui._id, name, target._slot)
    elseif target._dropKind == "bench" then ok, why = R().ToBench(ui._id, name)
    else ok, why = R().Unassign(ui._id, name) end
    ui.selected = nil
    result(ok, why)
    Panel.Repaint()
end

function Panel.ClickRow(row)
    if not (currentActivity() and ui._editable) then return end
    local e = row._e
    if ui.selected then
        if e and A().SamePlayer(e.name, ui.selected) then ui.selected = nil; Panel.Repaint(); return end
        if row._dropKind == "slot" then return Panel.Drop(row) end
        if row._dropKind == "bench" and not e then return Panel.Drop(row) end
    end
    if e then Panel.Select(e.name) end
end

function Panel.Edit(op)
    if not (currentActivity() and ui._editable) then return end
    local ok, why
    if op == "AutoFill" or op == "Clear" then ok, why = R()[op](ui._id)
    elseif ui.selected then ok, why = R()[op](ui._id, ui.selected); ui.selected = nil
    else return end
    result(ok, why)
    Panel.Repaint()
end

local INVITE_WHY = {
    running = "INVITE_RUNNING", denied = "ROSTER_DENIED", leader = "INVITE_NOT_LEADER", unavailable = "INVITE_UNAVAILABLE", cancelled = "CAL_D_CANCELLED",
    empty = "INVITE_NOBODY", combat = "INVITE_COMBAT",
}

function Panel.InviteAll()
    local act = currentActivity()
    if not (act and ui._editable and GW.Invite) then return end
    local guildKey = ui._guildKey
    local targets = GW.Invite.Targets(act)
    if #targets == 0 then
        ui._msg = str("INVITE_NOBODY", "Nobody to invite: everyone is here, offline, or not placed.")
        Panel.Repaint()
        return
    end
    local confirmed = {}
    for _, name in ipairs(targets) do confirmed[name] = true end
    local function go()
        local current = currentActivity()
        if not current or ui._guildKey ~= guildKey or current.id ~= act.id then return end
        for _, name in ipairs(GW.Invite.Targets(current)) do
            if not confirmed[name] then
                ui._msg = str("ROSTER_INVITES_CHANGED", "The invite list changed. Review the roster and try again.")
                Panel.Repaint()
                return
            end
        end
        local ok, why = GW.Invite.Start(current)
        if not ok then ui._msg = str(INVITE_WHY[why] or "CAL_D_FAIL", (GW.L.UI_6311472D0024 or "That didn't go through")) end
        Panel.Repaint()
    end
    if not C.Confirm(str("INVITE_CONFIRM_T", "Invite all?"),
        GW.Plural(#targets, "INVITE_CONFIRM1", "INVITE_CONFIRM", "Invite %d guildmate to your group now? Offline players are skipped.", "Invite %d guildmates to your group now? Offline players are skipped."),
        GW.L and GW.L.CONFIRM_YES, GW.L and GW.L.CONFIRM_NO, go) then
        ui._msg = str("CAL_D_FAIL", "That didn't go through")
        Panel.Repaint()
    end
end
