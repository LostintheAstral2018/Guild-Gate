-- Guild Gate — LITA frame kit, ported from Questing Gate's Art.lua
-- (same owner, All Rights Reserved to Scott Hinojosa). Questing Gate was
-- only read, never edited. Every texture lives in this addon's Media/
-- folder so we never depend on QG being installed.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local Lita = {}
GW.Lita = Lita

local M = function(file)
    return Theme.Media(file)
end

local function safeTex(t, file)
    if t and t.SetTexture and file then
        pcall(t.SetTexture, t, file)
    end
    return t
end

local function tex(f, layer, sub, file, l, r, t, b)
    local x = f:CreateTexture(nil, layer or "ARTWORK", nil, GW.ClampSublevel(sub or 0))
    safeTex(x, M(file))
    if x.SetTexCoord then pcall(x.SetTexCoord, x, l or 0, r or 1, t or 0, b or 1) end
    return x
end

-- Shared Guild Gate interior. Paint behind the page and its controls,
-- inside the existing frame rails.
function Lita.Sanctum(parent)
    if parent.gwSanctumArt then return end
    local wash = tex(parent, "BACKGROUND", -6, "band_purple")
    wash:SetPoint("TOPLEFT", 12, -12)
    wash:SetPoint("BOTTOMRIGHT", -12, 12)
    wash:SetAlpha(0.36)
    local art = tex(parent, "BACKGROUND", -4, "header_astral_sanctum_subpage")
    art:SetPoint("TOPLEFT", 18, -13)
    art:SetPoint("TOPRIGHT", -18, -13)
    art:SetHeight(126)
    art:SetAlpha(0.82)
    parent.gwSanctumArt = art
    local compactCrystal = tex(parent, "BACKGROUND", -3, "sanctum_crystal_subpage")
    compactCrystal:SetPoint("TOPLEFT", parent, "TOP", 105, -14)
    compactCrystal:SetPoint("TOPRIGHT", -16, -14)
    compactCrystal:SetHeight(111)
    parent.gwSanctumCrystal = compactCrystal

    -- Paint on the shell itself so the title, corner gems and rails
    -- retain their original draw order.
    local hero = tex(parent, "BACKGROUND", -4, "header_astral_sanctum")
    hero:SetPoint("TOPLEFT", 12, -12)
    hero:SetPoint("TOPRIGHT", -12, -12)
    hero:SetHeight(242)
    local function sweep(edge, height)
        local t = tex(parent, "BACKGROUND", -2, "sanctum_sweep")
        t:SetPoint(edge .. "LEFT", 12, edge == "TOP" and -165 or 12)
        t:SetPoint(edge .. "RIGHT", -12, edge == "TOP" and -165 or 12)
        t:SetHeight(height)
        return t
    end
    local crystal = tex(parent, "BACKGROUND", -3, "approved_sanctum_crystal")
    crystal:SetPoint("TOPLEFT", parent, "TOP", 124, -14)
    crystal:SetPoint("TOPRIGHT", -14, -14)
    crystal:SetHeight(161)
    local shade = tex(parent, "BACKGROUND", -2, "sanctum_hero_shade")
    shade:SetAllPoints(hero)
    parent.gwHomeSanctum = { hero, crystal, shade, sweep("TOP", 100) }
    -- The approved violet sweep finishes the inside of every page.
    sweep("BOTTOM", 50)
end

function Lita.SetSanctumPage(parent, isHome)
    if not parent.gwSanctumArt then return end
    GW.Components.SetShown(parent.gwSanctumArt, not isHome)
    GW.Components.SetShown(parent.gwSanctumCrystal, not isHome)
    for _, texture in ipairs(parent.gwHomeSanctum) do
        GW.Components.SetShown(texture, isHome)
    end
end

function Lita.HomePanel(panel, radius)
    for _, key in ipairs({ "gwInsetBg", "gwInsetStone", "gwInsetBorder" }) do
        if panel[key] then panel[key]:Hide() end
    end
    if panel.hdrStrip and panel.hdrStrip.slices then
        for _, slice in ipairs(panel.hdrStrip.slices) do slice:Hide() end
    end
    local fill = tex(panel, "BACKGROUND", -5, "sanctum_panel_fill")
    fill:SetAllPoints()
    Lita.NineSlice(panel, "sanctum_inner_contour", radius or 28, 29, "BORDER", 1)
end

function Lita.SanctumDialog(panel, radius, sheenHeight)
    -- Keep an opaque reading surface behind the artwork, not over it.
    Theme.PanelFill(panel, nil, -6)
    Lita.HomePanel(panel, radius)
    Theme.ApplyMetallicChrome(panel, sheenHeight)
end

function Lita.SanctumPanel(panel)
    if panel.gwSanctumTint then return panel end
    local stone = panel.gwInsetStone
    if stone and stone.SetVertexColor then stone:SetVertexColor(0.54, 0.42, 0.81) end
    local tint = tex(panel, "BACKGROUND", -5, "band_purple")
    tint:SetPoint("TOPLEFT", 8, -6)
    tint:SetPoint("BOTTOMRIGHT", -8, 6)
    tint:SetAlpha(0.32)
    panel.gwSanctumTint = tint
    return panel
end

local function showParts(parts, on)
    local i
    for i = 1, #(parts or {}) do
        if parts[i].SetShown then pcall(parts[i].SetShown, parts[i], on and true or false)
        elseif on and parts[i].Show then parts[i]:Show()
        elseif (not on) and parts[i].Hide then parts[i]:Hide() end
    end
end

local function threeSlice(f, layer, sub, file, v1, v2, cap, texW, capW)
    capW = math.floor((capW or cap) + 0.5)
    local L = tex(f, layer, sub, file, 0, cap / texW, v1, v2)
    local Mid = tex(f, layer, sub, file, cap / texW, 1 - cap / texW, v1, v2)
    local R = tex(f, layer, sub, file, 1 - cap / texW, 1, v1, v2)
    L:SetPoint("TOPLEFT"); L:SetPoint("BOTTOMLEFT"); L:SetWidth(capW)
    R:SetPoint("TOPRIGHT"); R:SetPoint("BOTTOMRIGHT"); R:SetWidth(capW)
    Mid:SetPoint("TOPLEFT", L, "TOPRIGHT"); Mid:SetPoint("BOTTOMRIGHT", R, "BOTTOMLEFT")
    return { L, Mid, R }
end

function Lita.Gloss(f, alpha, layer, sub)
    local g = tex(f, layer or "ARTWORK", sub or 7, "gloss")
    if g.SetBlendMode then pcall(g.SetBlendMode, g, "ADD") end
    if g.SetAlpha then g:SetAlpha(alpha or 1) end
    g:SetAllPoints()
    return g
end

function Lita.NineSlice(f, file, cw, cap, layer, sub)
    cap = cap or 12
    cw = cw or 12
    -- Inner-frame sheets: inset and inset_silver are 256×256 (cap 96)
    -- as of 0.1.0-alpha.27; panel_well stays 128×128 (cap 16). Older
    -- 64×64 sheets still work when the file is not one of these.
    local sheet = 64
    if file == "inset" or file == "inset_silver" then
        sheet = 256
    elseif file == "panel_well" then
        sheet = 128
    end
    local c = cap / sheet
    local parts = {}
    local function p(l, r, t, b)
        local x = tex(f, layer or "BORDER", sub or 0, file, l, r, t, b)
        -- Exact pixel edges: texel snap on a modern client can leave a
        -- 1px gap or a doubled line between a corner and a rail.
        if x.SetSnapToPixelGrid then pcall(x.SetSnapToPixelGrid, x, false) end
        if x.SetTexelSnappingBias then pcall(x.SetTexelSnappingBias, x, 0) end
        parts[#parts + 1] = x
        return x
    end
    local tl, tr = p(0, c, 0, c), p(1 - c, 1, 0, c)
    local bl, br = p(0, c, 1 - c, 1), p(1 - c, 1, 1 - c, 1)
    local i
    for i = 1, 4 do
        local x = ({ tl, tr, bl, br })[i]
        x:SetSize(cw, cw)
    end
    tl:SetPoint("TOPLEFT"); tr:SetPoint("TOPRIGHT")
    bl:SetPoint("BOTTOMLEFT"); br:SetPoint("BOTTOMRIGHT")
    local top = p(c, 1 - c, 0, c)
    top:SetPoint("TOPLEFT", tl, "TOPRIGHT")
    top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
    local bot = p(c, 1 - c, 1 - c, 1)
    bot:SetPoint("TOPLEFT", bl, "TOPRIGHT")
    bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
    local lef = p(0, c, c, 1 - c)
    lef:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
    lef:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
    local rig = p(1 - c, 1, c, 1 - c)
    rig:SetPoint("TOPLEFT", tr, "BOTTOMLEFT")
    rig:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    return parts
end

-- The outer frame is the exact Questing Gate 2.0.0-beta.19 chrome
-- (QG Art.lua :Decorate): gold filigree rails, jewel corners, bottom
-- gem, gold plaque, and top-center LITA rosette crest. Interior fill
-- is a pure-black (#000000) underlay with the game's dark-stone
-- DialogBox background, same as QG beta.19. We never use
-- DialogBox-Border as the window edge, and we never decorate or
-- reskin the game's own windows — only this frame.
local function tryClientTex(tex, path)
    if not tex or not tex.SetTexture or type(path) ~= "string" or path == "" then
        return false
    end
    local ok = pcall(tex.SetTexture, tex, path)
    if not ok then return false end
    if tex.GetTexture then
        local ok2, v = pcall(tex.GetTexture, tex)
        if ok2 and (v == nil or v == "" or v == 0 or v == false) then
            return false
        end
    end
    return true
end

function Lita.Decorate(f, opts)
    opts = opts or {}
    local s = opts.scale or Theme.Size.decoScale or 0.5
    local d = { scale = s, _border = "QG-rails" }
    f.gwDeco = d
    f.qgDeco = d -- alias if any shared helper looks for it

    local function piece(layer, sub, file, w, h, texW, texH)
        local t = f:CreateTexture(nil, layer, nil, GW.ClampSublevel(sub))
        safeTex(t, M(file))
        if t.SetTexCoord then pcall(t.SetTexCoord, t, 0, w / texW, 0, h / texH) end
        return t
    end

    -- Interior fill: exact QG beta.19 — black #000000 underlay + tiled
    -- DialogBox dark-stone, inset 20*s. Rails, gems, plaque and crest
    -- are the QG Art.lua pieces and offsets below.
    d.bgFill = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-9))
    if Theme.SetColorTexture then
        Theme.SetColorTexture(d.bgFill, Theme.Color.black, 1)
    elseif d.bgFill.SetColorTexture then
        pcall(d.bgFill.SetColorTexture, d.bgFill, 0, 0, 0, 1)
    end
    d.bgFill:SetPoint("TOPLEFT", 20 * s, -20 * s)
    d.bgFill:SetPoint("BOTTOMRIGHT", -20 * s, 20 * s)
    d.bgFill:SetAlpha(opts.alpha or 1)

    d.bg = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-8))
    local bgPath = (Theme.Blizz and Theme.Blizz.dialogBg)
        or "Interface\\DialogFrame\\UI-DialogBox-Background"
    local painted = tryClientTex(d.bg, bgPath)
    d.bg:SetPoint("TOPLEFT", 20 * s, -20 * s)
    d.bg:SetPoint("BOTTOMRIGHT", -20 * s, 20 * s)
    d.bg:SetAlpha(opts.alpha or 1)
    if painted then
        if d.bg.SetHorizTile then pcall(d.bg.SetHorizTile, d.bg, true) end
        if d.bg.SetVertTile then pcall(d.bg.SetVertTile, d.bg, true) end
        d._bgSource = "dialog"
    else
        if d.bg.Hide then d.bg:Hide() end
        d._bgSource = "black"
    end

    -- Gold filigree rails: exact QG Art.lua offsets (source-art pixels
    -- times scale). These are our own textures, copied from QG.
    d.top = piece("BORDER", 0, "edge_top", 64, 64, 64, 64)
    d.top:SetPoint("TOPLEFT", 160 * s, 21 * s)
    d.top:SetPoint("TOPRIGHT", -159 * s, 21 * s)
    d.top:SetHeight(64 * s)
    d.bottom = piece("BORDER", 0, "edge_bottom", 64, 64, 64, 64)
    d.bottom:SetPoint("BOTTOMLEFT", 160 * s, -21 * s)
    d.bottom:SetPoint("BOTTOMRIGHT", -159 * s, -21 * s)
    d.bottom:SetHeight(64 * s)
    d.left = piece("BORDER", 0, "edge_left", 64, 64, 64, 64)
    d.left:SetPoint("TOPLEFT", -20 * s, -157 * s)
    d.left:SetPoint("BOTTOMLEFT", -20 * s, 157 * s)
    d.left:SetWidth(64 * s)
    d.right = piece("BORDER", 0, "edge_right", 64, 64, 64, 64)
    d.right:SetPoint("TOPRIGHT", 21 * s, -157 * s)
    d.right:SetPoint("BOTTOMRIGHT", 21 * s, 157 * s)
    d.right:SetWidth(64 * s)

    local cs = 192 * s
    local function corner(file, point, x, y)
        local t = piece("ARTWORK", 0, file, 192, 192, 256, 256)
        t:SetSize(cs, cs)
        t:SetPoint(point, f, point, x * s, y * s)
        return t
    end
    d.tl = corner("corner_tl", "TOPLEFT", -18, 21)
    d.tr = corner("corner_tr", "TOPRIGHT", 19, 21)
    d.bl = corner("corner_bl", "BOTTOMLEFT", -18, -21)
    d.br = corner("corner_br", "BOTTOMRIGHT", 19, -21)

    d.gem = piece("ARTWORK", 1, "gem_bottom", 132, 68, 256, 128)
    d.gem:SetSize(132 * s, 68 * s)
    d.gem:SetPoint("BOTTOM", f, "BOTTOM", 0, -22 * s)

    -- Round gold medallion with the LITA rosette, set into the top rail
    -- like a seal: its centre sits on the rail line. The plaque moves
    -- down just enough that the medallion only overlaps the plaque's
    -- top ornament, never the title text. Exact QG Art.lua math.
    local size, railC = opts.crestSize or Theme.Size.crestSize or 110, -11 * s
    d.drop = 0
    if opts.crest ~= false then
        local visBottom = railC - size * 123 / 256
        d.drop = math.max(0, math.floor((-33 * s) - (visBottom + 6) + 0.5))
    end
    if opts.title then
        d.plaque = piece("ARTWORK", 2, "plaque", 552, 88, 1024, 128)
        d.plaque:SetSize(552 * s, 88 * s)
        d.plaque:SetPoint("TOP", f, "TOP", 0, -33 * s - d.drop)
        d._header = "plaque"
        local text = Theme.CreateFontString(f, "OVERLAY", "plaque")
        if text.SetDrawLayer then pcall(text.SetDrawLayer, text, "OVERLAY", GW.ClampSublevel(7)) end
        text:SetPoint("CENTER", d.plaque, "CENTER", 0, 0)
        text:SetSize(552 * s - 40 * s, 88 * s)
        if text.SetJustifyH then text:SetJustifyH("CENTER") end
        if text.SetJustifyV then text:SetJustifyV("MIDDLE") end
        if text.SetWordWrap then text:SetWordWrap(false) end
        Theme.SetText(text, opts.title or (GW and GW.NAME) or "Guild Gate", "plaque")
        -- QG's L window uses white title text; that is the family look.
        local tc = opts.titleColor or Theme.Color.white or { 1, 1, 1 }
        Theme.SetTextColor(text, tc)
        d.title = text
        d.header = text
    end
    if opts.crest ~= false then
        -- Exact QG: the LITA rosette (crest.tga) on the top rail, not
        -- a tabard. The hanging shield (Shell / Layout) carries the
        -- live guild tabard.
        local t = f:CreateTexture(nil, "OVERLAY", nil, GW.ClampSublevel(6))
        safeTex(t, M("crest"))
        if t.SetTexCoord then pcall(t.SetTexCoord, t, 0, 1, 0, 1) end
        t:SetSize(size, size)
        t:SetPoint("CENTER", f, "TOP", 0, railC)
        d.crest = t
        if f.SetClipsChildren then pcall(f.SetClipsChildren, f, false) end
        if f.SetClampRectInsets then
            pcall(f.SetClampRectInsets, f, 0, 0, math.ceil(railC + size / 2), 0)
        end
    end
    return d
end

local function isPlaceholder(info)
    if not info or not info.available then return true end
    local function bad(v)
        if v == nil then return false end -- nil just means unused
        if type(v) == "number" and v == 0 then return true end
        if type(v) ~= "string" then return false end
        if v == "" then return true end
        local lower = string.lower(v)
        if string.find(lower, "questionmark", 1, true) then return true end
        if string.find(lower, "inv_misc_question", 1, true) then return true end
        if string.find(lower, "inv_misc_questionmark", 1, true) then return true end
        return false
    end
    -- If every file-like field is empty or a question mark, it's a placeholder.
    local files = { info.emblemFile, info.backgroundFile, info.borderFile,
                    info.emblem, info.background, info.border,
                    info.file1, info.file2, info.file3 }
    local any, placeholder = false, true
    local i
    for i = 1, #files do
        local v = files[i]
        if type(v) == "string" and v ~= "" then
            any = true
            if not bad(v) then placeholder = false end
        elseif type(v) == "number" and v ~= 0 then
            any = true
            placeholder = false
        end
    end
    if info.placeholder or info.isPlaceholder then return true end
    if not any and not info.canSetLarge and not info.canSetSmall then return true end
    -- If we have apply helpers we still try; ApplyMedallion decides.
    return any and placeholder
end

function Lita.ApplyMedallion(d)
    if not d or not d.crestHolder then return false end
    local function showRosette()
        if d.tabardBg then d.tabardBg:Hide() end
        if d.tabardBorder then d.tabardBorder:Hide() end
        if d.tabardEmblem then d.tabardEmblem:Hide() end
        if d.rosette then d.rosette:Show() end
        d.usingTabard = false
        return false
    end
    if not (GW.Compat and GW.Compat.GetGuildTabard) then
        return showRosette()
    end
    local info = GW.Compat.GetGuildTabard()
    if isPlaceholder(info) and not (info and (info.canSetLarge or info.canSetSmall)) then
        return showRosette()
    end
    -- Try the native Set* helpers first; they paint the real colours.
    local ok, src
    if GW.Compat.ApplyGuildTabard then
        ok, src = GW.Compat.ApplyGuildTabard(d.tabardEmblem, d.tabardBg, d.tabardBorder, { kind = "crest", large = true })
    end
    if not ok then
        return showRosette()
    end
    -- If the painted emblem looks like a question-mark placeholder, fall back.
    local em = d.tabardEmblem
    local path
    if em and em.GetTexture then
        local gok, g = pcall(em.GetTexture, em)
        if gok then path = g end
    end
    if type(path) == "string" then
        local lower = string.lower(path)
        if string.find(lower, "questionmark", 1, true) then
            return showRosette()
        end
    end
    if d.tabardBg then d.tabardBg:Show() end
    if d.tabardBorder then d.tabardBorder:Show() end
    if d.tabardEmblem then d.tabardEmblem:Show() end
    if d.rosette then d.rosette:Hide() end
    d.usingTabard = true
    d.tabardSource = src
    return true
end

-- Paint a recessed game panel onto an existing frame. One border
-- only: our original 256×256 dark-bronze nine-slice (heavy beveled
-- lip, chunky sculpted Celtic-knot corners with a recessed ruby,
-- inner #000000 falloff so the panel looks inset). The well is
-- filled with our dark leather/stone grain over a #000000 underlay,
-- inset so they sit inside the lip.
-- No gloss and no GoldBevel — those stacked on this trim and looked
-- like a website stroke. Safe to call twice; the second call is a
-- no-op. This sheet is Guild Gate's own art; it is no longer the
-- same file Questing Gate's L-window insets use.
function Lita.PaintInset(f)
    if type(f) ~= "table" or not f.CreateTexture then return f end
    if f._gwInset then return f end
    f._gwInset = true

    -- Smaller frames (tooltips, short pills) get a tighter corner
    -- so the 32px knot hardware does not swallow the panel.
    local cw = 32
    if f.GetWidth and f.GetHeight then
        local w = f:GetWidth() or 0
        local h = f:GetHeight() or 0
        if (w > 0 and w < 200) or (h > 0 and h < 110) then
            cw = 20
        end
    end
    local pad = 11
    if cw < 32 then pad = 8 end

    local bg = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-7))
    if Theme.SetColorTexture then
        Theme.SetColorTexture(bg, Theme.Color.black, 1)
    elseif bg.SetColorTexture then
        pcall(bg.SetColorTexture, bg, 0, 0, 0, 1)
    end
    bg:SetPoint("TOPLEFT", pad, -pad)
    bg:SetPoint("BOTTOMRIGHT", -pad, pad)
    f.gwInsetBg = bg
    f.bg = f.bg or bg

    local stone = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-6))
    stone:SetPoint("TOPLEFT", pad, -pad)
    stone:SetPoint("BOTTOMRIGHT", -pad, pad)
    -- Our own dark leather/stone grain. Custom TGAs do not wrap with
    -- SetHorizTile, so we stretch this 256×256 sheet. If the file is
    -- missing we fall back to the game's tiled DialogBox stone.
    local own = Theme.Media and Theme.Media("panel_fill") or nil
    local usedOwn = false
    if own and stone.SetTexture then
        usedOwn = pcall(stone.SetTexture, stone, own) and true or false
    end
    if not usedOwn then
        local path = (Theme.Blizz and Theme.Blizz.dialogBg)
            or "Interface\\DialogFrame\\UI-DialogBox-Background"
        if stone.SetTexture then pcall(stone.SetTexture, stone, path) end
        if stone.SetHorizTile then pcall(stone.SetHorizTile, stone, true) end
        if stone.SetVertTile then pcall(stone.SetVertTile, stone, true) end
    end
    f.gwInsetStone = stone

    local border = CreateFrame("Frame", nil, f)
    border:SetAllPoints(f)
    if border.EnableMouse then pcall(border.EnableMouse, border, false) end
    if border.SetFrameLevel and f.GetFrameLevel then
        pcall(border.SetFrameLevel, border, (f:GetFrameLevel() or 1) + 30)
    end
    -- 96 texel cap on the 256 sheet, displayed at cw (32, or 20 on
    -- short frames). Not a stock Tooltip-Border and not a 1px GoldBevel.
    Lita.NineSlice(border, "inset", cw, 96, "OVERLAY", 0)
    f.border = border
    f.gwInsetBorder = border
    f._gwInsetCw = cw
    return f
end

-- A recessed well without the chunky gold lip: thin dark-bronze rim,
-- inner shadow, leather fill. Used as a picture slot or a tray that
-- holds richer panels, so we do not stack a gold frame inside a gold
-- frame (the "boxes in boxes" that read as a website).
function Lita.PaintWell(f)
    if type(f) ~= "table" or not f.CreateTexture then return f end
    if f._gwWell or f._gwInset then return f end
    f._gwWell = true

    local pad = 3
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-7))
    if Theme.SetColorTexture then
        Theme.SetColorTexture(bg, Theme.Color.black, 1)
    elseif bg.SetColorTexture then
        pcall(bg.SetColorTexture, bg, 0, 0, 0, 1)
    end
    bg:SetPoint("TOPLEFT", pad, -pad)
    bg:SetPoint("BOTTOMRIGHT", -pad, pad)
    f.gwWellBg = bg

    local fill = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-6))
    fill:SetPoint("TOPLEFT", pad, -pad)
    fill:SetPoint("BOTTOMRIGHT", -pad, pad)
    local own = Theme.Media and Theme.Media("panel_fill") or nil
    local usedOwn = false
    if own and fill.SetTexture then
        usedOwn = pcall(fill.SetTexture, fill, own) and true or false
    end
    if not usedOwn then
        local path = (Theme.Blizz and Theme.Blizz.dialogBg)
            or "Interface\\DialogFrame\\UI-DialogBox-Background"
        if fill.SetTexture then pcall(fill.SetTexture, fill, path) end
        if fill.SetHorizTile then pcall(fill.SetHorizTile, fill, true) end
        if fill.SetVertTile then pcall(fill.SetVertTile, fill, true) end
    end
    f.gwWellFill = fill

    local border = CreateFrame("Frame", nil, f)
    border:SetAllPoints(f)
    if border.EnableMouse then pcall(border.EnableMouse, border, false) end
    if border.SetFrameLevel and f.GetFrameLevel then
        pcall(border.SetFrameLevel, border, (f:GetFrameLevel() or 1) + 20)
    end
    Lita.NineSlice(border, "panel_well", 8, 16, "OVERLAY", 0)
    f.gwWellBorder = border
    return f
end

function Lita.Well(parent)
    local f = CreateFrame("Frame", nil, parent)
    if f.EnableMouse then pcall(f.EnableMouse, f, false) end
    Lita.PaintWell(f)
    return f
end

-- Engraved dark-metal header plaque (three-slice). Gold titles sit
-- on the dark face; the ends fade gold-to-dark. Used by JewelCard.
function Lita.HeaderStrip(parent, height)
    height = height or 26
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(height)
    if f.EnableMouse then pcall(f.EnableMouse, f, false) end
    f.slices = threeSlice(f, "ARTWORK", 0, "panel_header", 0, 1, 48, 256, 20)
    return f
end

-- Fading gold divider: a short raised metal rule whose ends fall
-- off to transparent, used inside a panel instead of a hairline or
-- a boxed subsection.
function Lita.GoldDivider(parent, height)
    height = height or 6
    local t = tex(parent, "ARTWORK", 1, "gold_divider")
    if t.SetHeight then t:SetHeight(height) end
    return t
end

function Lita.Inset(parent, _glossAlpha)
    -- _glossAlpha is ignored: a glossy fill on top of the gold trim
    -- was one of the things that made the inner borders look muddy.
    local f = CreateFrame("Frame", nil, parent)
    if f.EnableMouse then pcall(f.EnableMouse, f, false) end
    Lita.PaintInset(f)
    return f
end

-- Gold-rimmed LITA panel button (black / blue / purple / crimson).
-- White label. Disabled look is dim gold, never grey.
function Lita.Button(parent, text, w, h, onClick, color, glyph)
    color = (color == "blue" or color == "purple" or color == "crimson") and color or "black"
    h = h or 24
    w = w or 100
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local file = "btn_" .. color
    local capW = math.max(8, math.floor(h / 2 + 0.5))
    b.normal = threeSlice(b, "BACKGROUND", 0, file, 0, 48 / 128, 24, 256, capW)
    b.pushed = threeSlice(b, "BACKGROUND", 1, file, 64 / 128, 112 / 128, 24, 256, capW)
    showParts(b.pushed, false)
    b.off = threeSlice(b, "BACKGROUND", 2, "btn_black", 0, 48 / 128, 24, 256, capW)
    local i
    for i = 1, #b.off do
        if b.off[i].SetVertexColor then pcall(b.off[i].SetVertexColor, b.off[i], 0.62, 0.52, 0.34) end
    end
    showParts(b.off, false)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    safeTex(hl, M("btn_glow_" .. color))
    if hl.SetBlendMode then pcall(hl.SetBlendMode, hl, "ADD") end
    hl:SetAllPoints()
    b.hl = hl
    -- 0.1.0-alpha.33: the 3D face is the middle half of each 48px art
    -- band (the rest is soft #000000 shadow). Bleed the slices out by
    -- half the height above and below so the face fills the control
    -- and the 12pt label sits on the plate instead of spilling over a
    -- half-height sliver. The shadow falls outside, like native art.
    local bleed = math.floor(h / 2 + 0.5)
    local function bleedParts(parts)
        if not parts then return end
        local Lp, Rp = parts[1], parts[3]
        if Lp and Lp.SetPoint then
            Lp:SetPoint("TOPLEFT", b, "TOPLEFT", 0, bleed)
            Lp:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, -bleed)
        end
        if Rp and Rp.SetPoint then
            Rp:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, bleed)
            Rp:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, -bleed)
        end
    end
    bleedParts(b.normal); bleedParts(b.pushed); bleedParts(b.off)
    if hl.SetPoint then
        hl:SetPoint("TOPLEFT", b, "TOPLEFT", 0, bleed)
        hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, -bleed)
    end
    -- Native-sized gold label (12pt), thin #000000 outline, no
    -- native-shadow emboss. Optically centred on the 3D face (FACE_Y)
    -- and shifted (1, -1) when pressed. The control grows to fit the
    -- label inside the 3D cap and never shrinks below the caller's width.
    local FACE_Y = 1
    local fs = Theme.CreateFontString(b, "OVERLAY", "button")
    Theme.SetText(fs, text or "", "button")
    Theme.SetTextColor(fs, Theme.Color.gold)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetMaxLines then pcall(fs.SetMaxLines, fs, 1) end
    if fs.SetJustifyV then pcall(fs.SetJustifyV, fs, "MIDDLE") end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    b.label = fs
    local fx, fy = 0, FACE_Y
    fs:SetPoint("CENTER", b, "CENTER", fx, fy)
    b._capW = capW
    b._minW = w
    if glyph then
        local gsz = math.floor(h * 0.46 + 0.5)
        local g = b:CreateTexture(nil, "OVERLAY")
        safeTex(g, M("glyphs"))
        if g.SetTexCoord then
            if glyph == "left" then pcall(g.SetTexCoord, g, 0, 0.25, 0, 1)
            else pcall(g.SetTexCoord, g, 0.25, 0.5, 0, 1) end
        end
        g:SetSize(gsz, gsz)
        b.glyph = g
        if glyph == "left" then
            g:SetPoint("RIGHT", fs, "LEFT", -4, 0)
            fx = (gsz + 4) / 2
        else
            g:SetPoint("LEFT", fs, "RIGHT", 4, 0)
            fx = -(gsz + 4) / 2
        end
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", b, "CENTER", fx, fy)
    end
    local function textWidthFallback()
        local s = (fs.GetText and fs:GetText()) or (text or "")
        if GW and GW.Compat and GW.Compat.SafeLen then
            return (GW.Compat.SafeLen(s) or 0) * 6.5
        end
        if type(s) ~= "string" then return 0 end
        return #s * 6.5
    end
    local function fittedWidth()
        local sw = (fs.GetStringWidth and fs:GetStringWidth()) or 0
        if not sw or sw < 1 then
            sw = textWidthFallback()
        end
        local extra = 0
        if b.glyph then
            extra = (b.glyph.GetWidth and b.glyph:GetWidth() or 0) + 4
        end
        return math.max(b._minW or 56, math.floor(sw + 2 * capW + 12 + extra + 0.5))
    end
    function b:FitLabel(minW)
        if minW then self._minW = minW end
        local want = fittedWidth()
        self:SetWidth(want)
        return want
    end
    function b:SetText(t)
        Theme.SetText(fs, t or "", "button")
        self:FitLabel()
    end
    function b:GetText()
        return fs.GetText and fs:GetText() or ""
    end
    function b:SetLabel(t) self:SetText(t) end
    -- Grow to fit the label inside the bevel; never shrink a button
    -- the caller deliberately made wider (_minW is the original w).
    b:SetWidth(fittedWidth())
    if b.SetMotionScriptsWhileDisabled then pcall(b.SetMotionScriptsWhileDisabled, b, true) end
    local function press(on)
        showParts(b.normal, not on)
        showParts(b.pushed, on)
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", b, "CENTER", fx + (on and 1 or 0), fy - (on and 1 or 0))
    end
    b:SetScript("OnMouseDown", function(self) if not self._disabled then press(true) end end)
    b:SetScript("OnMouseUp", function(self) if not self._disabled then press(false) end end)
    b:SetScript("OnHide", function(self) press(false) end)
    local function dim(on)
        b._disabled = on and true or false
        showParts(b.normal, not on)
        showParts(b.pushed, false)
        showParts(b.off, on)
        if hl.SetAlpha then hl:SetAlpha(on and 0 or 1) end
        if on then
            Theme.SetTextColor(fs, Theme.Color.dimGold)
            if b.Disable then b:Disable() end
        else
            Theme.SetTextColor(fs, Theme.Color.gold)
            if b.Enable then b:Enable() end
        end
        if b.glyph and b.glyph.SetAlpha then b.glyph:SetAlpha(on and 0.45 or 1) end
    end
    function b:SetEnabledLook(on)
        dim(not on)
        -- Keep the mouse so a tooltip still appears when disabled.
        if self.EnableMouse then self:EnableMouse(true) end
        if self.Enable then self:Enable() end
        self._disabled = not on
    end
    b:SetScript("OnEnter", function(self)
        local msg = self._gwTip or self.tip
        if type(msg) == "function" then
            -- QG-style tip(GameTooltip) is not used here; we have C.SetTooltip.
        end
        if GW.Components and GW.Components.SetTooltip then
            -- already hooked if C.SetTooltip was called
        end
    end)
    b:SetScript("OnClick", function(self)
        if self._disabled then return end
        if onClick then
            local ok, err = pcall(onClick, self)
            if not ok and GW.NoteError then GW.NoteError("button", err) end
        end
    end)
    return b
end

function Lita.Close(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 28, size or 28)
    local function st(setter, getter, file, l, r, t, bt, add)
        if not b[setter] then return end
        pcall(b[setter], b, M(file))
        local x = b[getter] and b[getter](b)
        if x and x.SetTexCoord then pcall(x.SetTexCoord, x, l, r, t, bt) end
        if add and x and x.SetBlendMode then pcall(x.SetBlendMode, x, "ADD") end
    end
    -- Never pass nil to SetHighlightTexture.
    st("SetNormalTexture", "GetNormalTexture", "close", 0, 0.5, 0, 1)
    st("SetPushedTexture", "GetPushedTexture", "close", 0.5, 1, 0, 1)
    st("SetHighlightTexture", "GetHighlightTexture", "glow_round", 0, 1, 0, 1, true)
    b:SetScript("OnClick", function()
        if onClick then pcall(onClick) end
    end)
    return b
end

function Lita.Help(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 28, size or 28)
    local function st(setter, getter, file, l, r, t, bt, add)
        if not b[setter] then return end
        pcall(b[setter], b, M(file))
        local x = b[getter] and b[getter](b)
        if x and x.SetTexCoord then pcall(x.SetTexCoord, x, l, r, t, bt) end
        if add and x and x.SetBlendMode then pcall(x.SetBlendMode, x, "ADD") end
    end
    st("SetNormalTexture", "GetNormalTexture", "help", 0, 0.5, 0, 1)
    st("SetPushedTexture", "GetPushedTexture", "help", 0.5, 1, 0, 1)
    st("SetHighlightTexture", "GetHighlightTexture", "glow_round", 0, 1, 0, 1, true)
    if onClick then
        b:SetScript("OnClick", function()
            pcall(onClick)
        end)
    end
    return b
end

function Lita.PaintInput(frame)
    if not frame then return end
    local h = (frame.GetHeight and frame:GetHeight()) or 24
    threeSlice(frame, "BACKGROUND", 0, "input", 0, 40 / 64, 20, 256, math.max(10, h / 2))
    return frame
end

function Lita.Check(parent, size)
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetSize(size or 22, size or 22)
    local function st(setter, getter, l, r, t, bt, add)
        if not c[setter] then return end
        pcall(c[setter], c, M("check"))
        local x = c[getter] and c[getter](c)
        if x and x.SetTexCoord then pcall(x.SetTexCoord, x, l, r, t, bt) end
        if add and x and x.SetBlendMode then pcall(x.SetBlendMode, x, "ADD") end
    end
    st("SetNormalTexture", "GetNormalTexture", 0, 0.25, 0, 1)
    st("SetPushedTexture", "GetPushedTexture", 0.25, 0.5, 0, 1)
    st("SetCheckedTexture", "GetCheckedTexture", 0.5, 0.75, 0, 1)
    st("SetHighlightTexture", "GetHighlightTexture", 0.75, 1, 0, 1, true)
    return c
end

-- Section header in the Blizzard panel language: dark fill, a thin
-- gold underline, GameFont gold title. No purple band. Selected is
-- a slightly brighter gold, disabled is dim gold (never grey).
function Lita.SectionBar(parent, title, width, height)
    height = height or 30
    local f = CreateFrame("Button", nil, parent)
    if width then f:SetWidth(width) end
    f:SetHeight(height)
    local band = f:CreateTexture(nil, "BACKGROUND")
    if Theme.SetColorTexture then
        Theme.SetColorTexture(band, Theme.Color.black, 1)
    end
    band:SetAllPoints()
    f.band = band
    local rule = Lita.GoldDivider(f, 5)
    rule:SetPoint("BOTTOMLEFT", 6, 1)
    rule:SetPoint("BOTTOMRIGHT", -6, 1)
    f.rule = rule
    local fs = Theme.CreateFontString(f, "OVERLAY", "section")
    Theme.SetText(fs, title or "", "section")
    Theme.SetTextColor(fs, Theme.Color.gold)
    fs:SetPoint("LEFT", 10, 1)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    f.label = fs
    function f:SetTitle(t)
        Theme.SetText(self.label, t or "", "section")
    end
    function f:SetSelected(on)
        self._selected = on and true or false
        if on then
            Theme.SetTextColor(self.label, Theme.Color.goldBright or Theme.Color.gold)
        else
            Theme.SetTextColor(self.label, Theme.Color.gold)
        end
    end
    function f:SetDisabledLook(on)
        self._disabled = on and true or false
        if on then
            Theme.SetTextColor(self.label, Theme.Color.dimGold)
        else
            self:SetSelected(self._selected)
        end
    end
    return f
end

-- Reskin a UIPanelScrollFrameTemplate bar, or build a gold LITA bar if
-- the template did not provide one. Always leaves a visible scrollbar
-- track when the content is taller than the viewport.
function Lita.ScrollBar(sf, parent)
    if not sf then return end
    local name = sf.GetName and sf:GetName()
    local bar = sf.ScrollBar or (name and _G[name .. "ScrollBar"])
    if bar then
        -- Leave the native UI-ScrollBar art alone. It already looks
        -- like a Blizzard panel. We only make sure it is visible.
        if bar.Show then pcall(bar.Show, bar) end
        return bar
    end
    -- Fallback: a visible gold slider of our own, parented beside the scroll frame.
    local host = parent or (sf.GetParent and sf:GetParent()) or sf
    local slider = CreateFrame("Slider", nil, host)
    slider:SetWidth(16)
    slider:SetOrientation("VERTICAL")
    slider:SetMinMaxValues(0, 1)
    slider:SetValueStep(20)
    slider:SetValue(0)
    -- Position inside the host, clear of a 12px gold inset if the
    -- host has one. Callers may re-point this.
    if slider.SetPoint and host then
        slider:SetPoint("TOPRIGHT", host, "TOPRIGHT", -8, -14)
        slider:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -8, 14)
    end
    local track = slider:CreateTexture(nil, "BACKGROUND")
    safeTex(track, M("sb_track"))
    track:SetAllPoints()
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    safeTex(thumb, M("sb_thumb"))
    if slider.SetThumbTexture then pcall(slider.SetThumbTexture, slider, thumb) end
    slider:SetScript("OnValueChanged", function(self, v)
        if sf.SetVerticalScroll then pcall(sf.SetVerticalScroll, sf, v) end
    end)
    return slider, true
end

function Lita.InputSkin(eb, padX, padY)
    if not eb then return end
    local holder = CreateFrame("Frame", nil, eb)
    holder:SetPoint("TOPLEFT", -(padX or 6), padY or 5)
    holder:SetPoint("BOTTOMRIGHT", padX or 4, -(padY or 5))
    if holder.SetFrameLevel and eb.GetFrameLevel then
        pcall(holder.SetFrameLevel, holder, math.max(0, (eb:GetFrameLevel() or 1) - 1))
    end
    local h = (eb.GetHeight and eb:GetHeight()) or 22
    h = h + 2 * (padY or 5)
    threeSlice(holder, "BACKGROUND", 0, "input", 0, 40 / 64, 20, 256, h / 2)
    if eb.SetTextColor then pcall(eb.SetTextColor, eb, 1, 1, 1) end
    return holder
end

-- The client class sheets (kept for reference; their crests sit in a ringed disc).
Lita.CLASS_ICON_FILE = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
Lita.CLASS_ICON_FILE_ALT = "Interface\\TargetingFrame\\UI-Classes-Circles"
Lita.CLASS_ICON_TCOORDS = {
    WARRIOR     = { 0,          0.25,       0,    0.25 },
    MAGE        = { 0.25,       0.49609375, 0,    0.25 },
    ROGUE       = { 0.49609375, 0.7421875,  0,    0.25 },
    DRUID       = { 0.7421875,  0.98828125, 0,    0.25 },
    HUNTER      = { 0,          0.25,       0.25, 0.50 },
    SHAMAN      = { 0.25,       0.49609375, 0.25, 0.50 },
    PRIEST      = { 0.49609375, 0.7421875,  0.25, 0.50 },
    WARLOCK     = { 0.7421875,  0.98828125, 0.25, 0.50 },
    PALADIN     = { 0,          0.25,       0.50, 0.75 },
    DEATHKNIGHT = { 0.25,       0.49609375, 0.50, 0.75 },
    DEATHKNIGHT = { 0.25,       0.49609375, 0.50, 0.75 },
    MONK        = { 0.49609375, 0.7421875,  0.50, 0.75 },
    DEMONHUNTER = { 0.7421875,  0.98828125, 0.50, 0.75 },
    EVOKER      = { 0,          0.25,       0.75, 1.00 },
}

-- 0.1.0-alpha.37: Guild Gate's own frameless class glyphs. The client's
-- class sheet (and the circle sheet) paint every crest inside a disc
-- with a metal rim: a ring around the icon. Icons must be frameless, so
-- each class now has its own painted glyph (Media/Icons/class_*.tga):
-- a bold silhouette, a #000000 outline and a soft shadow, transparent
-- corners, no disc, no rim. Classes without a glyph show nothing.
Lita.CLASS_GLYPH = {
    WARRIOR = "class_warrior", MAGE = "class_mage", ROGUE = "class_rogue",
    DRUID = "class_druid", HUNTER = "class_hunter", SHAMAN = "class_shaman",
    PRIEST = "class_priest", WARLOCK = "class_warlock", PALADIN = "class_paladin",
}
Lita.ROLE_GLYPH = { tank = "role_tank", healer = "role_healer", damage = "role_damage" }

local function glyphFrame(parent, size)
    size = size or 18
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    f.tex = t
    function f:SetGlyph(name)
        if not name then
            self._glyph = nil
            self.tex:Hide()
            return
        end
        if self._glyph ~= name then
            self._glyph = name
            if self.tex.SetTexture then pcall(self.tex.SetTexture, self.tex, GW.MEDIA .. "Icons\\" .. name) end
            if self.tex.SetTexCoord then pcall(self.tex.SetTexCoord, self.tex, 0, 1, 0, 1) end
        end
        self.tex:Show()
    end
    return f
end

function Lita.ClassIcon(parent, size)
    local f = glyphFrame(parent, size)
    function f:SetClass(className, classFile)
        local key = classFile or className
        if GW.Compat and GW.Compat.IsSecret and GW.Compat.IsSecret(key) then key = nil end
        key = string.upper(tostring(key or ""))
        self:SetGlyph(Lita.CLASS_GLYPH[key])
    end
    return f
end

function Lita.RoleIcon(parent, size)
    local f = glyphFrame(parent, size)
    function f:SetRole(role)
        self:SetGlyph(Lita.ROLE_GLYPH[role or ""])
    end
    return f
end

