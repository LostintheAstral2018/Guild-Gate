-- Guild Gate — visual tokens and Forever-safe font helpers.
-- Classic-era Blizzard panel chrome (DialogBox, UIPanel buttons, GameFont)
-- with subtle LITA accents: black #000000, metallic gold and silver,
-- deep midnight blue, crimson and purple tints. Never grey, ivory or cream.
-- Disabled controls use dim metallic silver or dim gold, never grey.
-- Fonts are the game's GameFontNormal / GameFontHighlight / GameFontNormalLarge.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = {}
GW.Theme = Theme

-- Tokens. Values are 0–1 RGB (and optional alpha).
Theme.Color = {
    black         = { 0, 0, 0 },                 -- #000000
    white         = { 1, 1, 1 },                 -- #FFFFFF  body text
    gold          = { 0.831, 0.686, 0.216 },     -- #D4AF37  metallic gold
    goldBright    = { 0.96,  0.86,  0.48  },     -- sheen highlight
    goldDeep      = { 0.52,  0.40,  0.10  },     -- sheen shade
    -- Metallic silver is for ornament (inset rails, metallic rims) only.
    -- It is never used as body text — that is always white.
    silver        = { 0.82,  0.84,  0.86  },
    silverBright  = { 0.93,  0.94,  0.96  },
    sapphire      = { 0.098, 0.153, 0.518 },     -- Midnight Royal Blue
    crimson       = { 0.467, 0.047, 0.106 },     -- Dark Crimson
    crimsonBright = { 0.94,  0.32,  0.34  },     -- readable crimson for "Problem" words
    amethyst      = { 0.333, 0.110, 0.490 },     -- Dark Royal Purple
    amethystBright= { 155/255, 80/255, 220/255 }, -- glow, active pill
    -- Deep jewel panel fills. Clearly purple, never gold-washed,
    -- never olive or khaki (those read as grey/brown and are forbidden).
    plumVoid      = { 10/255,  4/255,  18/255 },
    plumPanel     = { 22/255,  8/255,  36/255 },
    plumHeader    = { 52/255, 20/255,  88/255 },
    plumHover     = { 72/255, 28/255, 118/255 },
    dimGold       = { 0.55,  0.45,  0.18  },     -- disabled, never grey
    -- Dim metallic silver for disabled tabs. Cool metal, not a grey fill.
    dimSilver     = { 0.70,  0.73,  0.84  },
    -- Online status. Green is a status colour, never a grey.
    online        = { 46/255, 196/255, 92/255 },
    onlineBright  = { 90/255, 230/255, 130/255 },
}

Theme.Hex = {
    gold  = "|cffD4AF37",
    white = "|cffFFFFFF",
    reset = "|r",
}

Theme.Size = {
    -- Fixed larger window. Not resizable; leftover scale settings are
    -- ignored. At runtime Theme.FittedSize clamps this to UIParent.
    frameWidth  = 1100,
    frameHeight = 640,
    navWidth    = 168,
    decoScale   = 0.5,
    crestSize   = 110,
    rowHeight   = 28,
    pad         = 16,
    tabHeight   = 38,
    portrait    = 120,
}

-- Bundled LITA faces. Ligatures are off on the Text file (GSUB removed).
Theme.FontFile = {
    text    = GW.MEDIA .. "Fonts\\LITA-Astral-Text.ttf",
    titling = GW.MEDIA .. "Fonts\\LITA-Astral-Titling.otf",
}

-- Titling is missing: #$%*+<=>@[\]^_`{|}~ and most non-ASCII.
local TITLING_OK = {}
do
    local s = " !\"&'(),-./0123456789:;?ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
    local i
    for i = 1, #s do
        TITLING_OK[s:sub(i, i)] = true
    end
    -- space already included
end

function Theme.TitlingCanDraw(text)
    if type(text) ~= "string" then return false end
    local i
    for i = 1, #text do
        local ch = text:sub(i, i)
        local b = string.byte(ch)
        -- UTF-8 multi-byte: conservative fallback (titling has almost no Latin-1).
        if b and b > 127 then return false end
        if ch ~= "\n" and ch ~= "\r" and ch ~= "\t" and not TITLING_OK[ch] then
            return false
        end
    end
    return true
end

Theme.Style = {
    -- Sizes follow Questing Gate's quest-log / plaque faces, readable
    -- at default UI scale. "small" and "help" use Highlight (12), not
    -- HighlightSmall (10), so body text is never tiny.
    plaque   = { size = 22, file = "titling", inherit = "GameFontNormalLarge", forceSize = true },
    title    = { size = 18, file = "titling", inherit = "GameFontNormalLarge", forceSize = true },
    -- Button, pill, tab and header-plaque labels: native-sized 12pt
    -- (pills 10pt) gold face with a thin #000000 OUTLINE — no blurry
    -- double-emboss from a copied GameFontNormal shadow. forceSize
    -- keeps the token size, not the native face size, which crowded
    -- the 3D bevel.
    section  = { size = 12, file = "titling", inherit = "GameFontNormalLarge", forceSize = true, flags = "OUTLINE" },
    nav      = { size = 12, file = "text",    inherit = "GameFontNormal",      forceSize = true, flags = "OUTLINE" },
    body     = { size = 13, file = "text",    inherit = "GameFontHighlight",   forceSize = true },
    label    = { size = 13, file = "text",    inherit = "GameFontNormal",      forceSize = true },
    small    = { size = 12, file = "text",    inherit = "GameFontHighlight" },
    button   = { size = 12, file = "text",    inherit = "GameFontNormal",      forceSize = true, flags = "OUTLINE" },
    pill     = { size = 10, file = "text",    inherit = "GameFontNormalSmall", forceSize = true, flags = "OUTLINE" },
    -- 0.1.0-alpha.38: the selected pill's #000000 label on the gold face.
    -- No outline (a black outline on black text smears it).
    pillOn   = { size = 10, file = "text",    inherit = "GameFontNormalSmall", forceSize = true, noOutline = true },
    help     = { size = 12, file = "text",    inherit = "GameFontHighlight" },
}

local STOCK_FALLBACKS = {
    "Fonts\\FRIZQT__.TTF",
    "Fonts\\ARIALN.TTF",
    "Fonts\\FRIZQT___CYR.TTF",
}

function Theme.Unpack(color, a)
    if type(color) ~= "table" then return 1, 1, 1, a or 1 end
    return color[1] or 1, color[2] or 1, color[3] or 1, a or color[4] or 1
end

function Theme.AsText(v)
    -- Secret Blizzard strings cannot be compared or concatenated.
    -- Skip them (empty) rather than throwing; SetText is reached via pcall
    -- only with a plain string.
    if GW and GW.Compat and GW.Compat.IsSecret and GW.Compat.IsSecret(v) then
        return ""
    end
    if v == nil then return "" end
    if type(v) == "string" then return v end
    if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
    if type(v) == "table" then
        -- Flatten so Forever's SetText never receives a table.
        local parts, i = {}, 1
        local n = #v
        if n > 0 then
            for i = 1, n do
                parts[i] = Theme.AsText(v[i])
            end
            return table.concat(parts, "\n")
        end
        return ""
    end
    return tostring(v)
end

function Theme.FontHasFace(obj)
    if not obj or not obj.GetFont then return false end
    local ok, file, size = pcall(obj.GetFont, obj)
    if not ok then return false end
    return type(file) == "string" and file ~= "" and type(size) == "number" and size > 0
end

local function gameFontPath()
    if GameFontNormal and GameFontNormal.GetFont then
        local ok, file = pcall(GameFontNormal.GetFont, GameFontNormal)
        if ok and type(file) == "string" and file ~= "" then return file end
    end
    if type(STANDARD_TEXT_FONT) == "string" and STANDARD_TEXT_FONT ~= "" then
        return STANDARD_TEXT_FONT
    end
    return STOCK_FALLBACKS[1]
end

function Theme.SafeSetFont(obj, file, size, flags)
    if not obj or not obj.SetFont then return false end
    size = tonumber(size) or 12
    local function attempt(path, sz, fl)
        if type(path) ~= "string" or path == "" then return false end
        local ok
        if type(fl) == "string" then
            -- "" is passed on (it clears an outline, alpha.38 pillOn).
            ok = pcall(obj.SetFont, obj, path, sz, fl)
        else
            ok = pcall(obj.SetFont, obj, path, sz)
        end
        return ok and Theme.FontHasFace(obj)
    end
    if attempt(file, size, flags) then return true end
    -- Fractional sizes have failed on Forever; try a rounded size.
    if attempt(file, math.floor(size + 0.5), flags) then return true end
    if attempt(gameFontPath(), size, flags) then return true end
    if attempt(gameFontPath(), math.floor(size + 0.5), flags) then return true end
    local i
    for i = 1, #STOCK_FALLBACKS do
        if attempt(STOCK_FALLBACKS[i], math.floor(size + 0.5), flags) then return true end
    end
    if GameFontNormal and obj.SetFontObject then
        pcall(obj.SetFontObject, obj, GameFontNormal)
        return Theme.FontHasFace(obj)
    end
    return Theme.FontHasFace(obj)
end

function Theme.EnsureFont(fs, styleName)
    if Theme.FontHasFace(fs) then return true end
    local style = Theme.Style[styleName or "body"] or Theme.Style.body
    local inherit = _G[style.inherit]
    if inherit and fs and fs.SetFontObject then
        pcall(fs.SetFontObject, fs, inherit)
    end
    if Theme.FontHasFace(fs) then return true end
    return Theme.SafeSetFont(fs, gameFontPath(), style.size, style.flags)
end

-- Personal text size. Window scale is gone; this only changes type.
-- Default 1.00 is the size Scott already approved. Steps of 0.05 from
-- 0.80 to 1.30. Stored on the account SavedVariables.
Theme.TEXT_SCALE_MIN = 0.80
Theme.TEXT_SCALE_MAX = 1.30
Theme.TEXT_SCALE_STEP = 0.05

function Theme.ClampTextScale(v)
    v = tonumber(v) or 1
    local step = Theme.TEXT_SCALE_STEP or 0.05
    local mn = Theme.TEXT_SCALE_MIN or 0.80
    local mx = Theme.TEXT_SCALE_MAX or 1.30
    if v < mn then v = mn end
    if v > mx then v = mx end
    if step > 0 then
        v = math.floor((v / step) + 0.5) * step
        -- Avoid 0.799999 artefacts; two decimals is the stored grain.
        v = math.floor((v * 100) + 0.5) / 100
        if v < mn then v = mn end
        if v > mx then v = mx end
    end
    return v
end

function Theme.GetTextScale()
    local s = 1
    if GW.Storage and GW.Storage.Get then
        s = tonumber(GW.Storage.Get("textScale", 1)) or 1
    end
    return Theme.ClampTextScale(s)
end

function Theme.SetTextScale(v)
    v = Theme.ClampTextScale(v)
    if GW.Storage and GW.Storage.Set then
        GW.Storage.Set("textScale", v)
    end
    if GW.Shell and GW.Shell.ApplyTextScale then
        GW.Shell.ApplyTextScale()
    elseif Theme._restyleRoot then
        Theme.RestyleFrame(Theme._restyleRoot)
    end
    return v
end

function Theme.ApplyStyle(fs, styleName, textForGlyphs)
    -- Game fonts only (GameFontNormal gold, GameFontHighlight white,
    -- GameFontNormalLarge for titles). Custom LITA faces are not applied.
    -- The personal text scale is applied from a remembered base size so
    -- repeated ApplyStyle calls never compound, and so a return to 1.00
    -- actually restores the default size.
    if not fs then return false end
    if styleName then
        fs._gwStyle = styleName
    end
    local style = Theme.Style[fs._gwStyle or styleName or "body"] or Theme.Style.body
    local inherit = _G[style.inherit]
    if inherit and fs.SetFontObject then
        pcall(fs.SetFontObject, fs, inherit)
    end
    if not Theme.FontHasFace(fs) then
        Theme.EnsureFont(fs, fs._gwStyle or styleName)
    end
    local want = tonumber(style.size)
    -- Capture the unscaled base once. forceSize styles always use the
    -- token size; others use the face's native size after SetFontObject.
    if style.forceSize and want then
        fs._gwBaseSize = want
    elseif not fs._gwBaseSize then
        local size
        if fs.GetFont then
            local ok, file, sz, flags = pcall(fs.GetFont, fs)
            if ok then
                size = tonumber(sz)
                if type(file) == "string" and file ~= "" then
                    fs._gwBaseFile = file
                end
                fs._gwBaseFlags = flags
            end
        end
        fs._gwBaseSize = size or want or 12
    end
    local scale = Theme.GetTextScale()
    local file, flags
    if fs.GetFont then
        local ok, f, _, fl = pcall(fs.GetFont, fs)
        if ok then file, flags = f, fl end
    end
    file = fs._gwBaseFile or file
    -- Outlined button / pill / tab / plaque labels keep our own
    -- OUTLINE flag. Copying the native GameFontNormal flags made
    -- the text blurry (native shadow plus ours) and, with the
    -- native size, too large for the 3D bevel.
    if style.noOutline then
        flags = ""
    elseif style.flags and style.flags ~= "" then
        flags = style.flags
        fs._gwBaseFlags = style.flags
    else
        flags = fs._gwBaseFlags or flags
    end
    if type(file) == "string" and file ~= "" and fs._gwBaseSize then
        -- 0.1.0-alpha.33: whole-pixel sizes. A text scale of 0.95 used
        -- to ask for 12.35pt, which the client renders soft.
        Theme.SafeSetFont(fs, file, Theme.WholePixel(fs._gwBaseSize * scale), flags)
    end
    -- Every style gets the same crisp black edge: one #000000 shadow
    -- at (1, -1). Outlined styles keep their thin OUTLINE as well.
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    return Theme.FontHasFace(fs)
end

function Theme.WholePixel(size)
    size = tonumber(size) or 12
    local n = math.floor(size + 0.5)
    if n < 8 then n = 8 end
    return n
end

local function restyleOne(region)
    if not region then return end
    local ot
    if region.GetObjectType then
        local ok, k = pcall(region.GetObjectType, region)
        if ok then ot = k end
    end
    if ot == "FontString" or (region.SetText and region.GetFont and region.SetFont and not region.SetTextColor) then
        Theme.ApplyStyle(region, region._gwStyle)
        return
    end
    -- FontString has SetTextColor; the check above is conservative.
    if ot == "FontString" or (region.GetFont and region.SetFont and region.SetText and region.SetTextColor) then
        Theme.ApplyStyle(region, region._gwStyle)
        return
    end
    if ot == "EditBox" or (region.SetFont and region.GetText and region.SetMultiLine) then
        local scale = Theme.GetTextScale()
        local base = region._gwBaseSize
        if not base then
            local want = Theme.Style.body and Theme.Style.body.size or 13
            local size
            if region.GetFont then
                local ok, file, sz, flags = pcall(region.GetFont, region)
                if ok then
                    size = tonumber(sz)
                    if type(file) == "string" then region._gwBaseFile = file end
                    region._gwBaseFlags = flags
                end
            end
            -- If the box was already scaled, prefer the style token.
            base = want or size or 13
            region._gwBaseSize = base
        end
        local file, flags = region._gwBaseFile, region._gwBaseFlags
        if region.GetFont then
            local ok, f, _, fl = pcall(region.GetFont, region)
            if ok then
                file = file or f
                flags = flags or fl
            end
        end
        if type(file) == "string" and file ~= "" then
            Theme.SafeSetFont(region, file, base * scale, flags)
        end
    end
end

function Theme.RestyleFrame(frame, depth)
    depth = depth or 0
    if not frame or depth > 28 then return end
    if frame.GetRegions then
        local ok, regions = pcall(function()
            return { frame:GetRegions() }
        end)
        if ok and type(regions) == "table" then
            local i
            for i = 1, #regions do
                restyleOne(regions[i])
            end
        end
    end
    -- Named handles used by our widgets (C.EditBox, buttons, cards).
    if frame.edit then restyleOne(frame.edit) end
    if frame.label then restyleOne(frame.label) end
    if frame.title then restyleOne(frame.title) end
    if frame.GetChildren then
        local ok, children = pcall(function()
            return { frame:GetChildren() }
        end)
        if ok and type(children) == "table" then
            local i
            for i = 1, #children do
                restyleOne(children[i])
                Theme.RestyleFrame(children[i], depth + 1)
            end
        end
    end
    -- Font changes can alter wrapped text height without a resize or edit.
    -- Remeasure after all descendant fonts have their final size.
    if type(frame._fitEdit) == "function" then pcall(frame._fitEdit) end
end

function Theme.CreateFontString(parent, layer, styleName)
    if not parent or not parent.CreateFontString then return nil end
    layer = layer or "OVERLAY"
    local style = Theme.Style[styleName or "body"] or Theme.Style.body
    local inherit = style.inherit or "GameFontNormal"
    -- Always inherit a stock Blizzard face so Forever never hands back
    -- a faceless FontString. Custom faces are applied afterwards.
    local fs
    local ok, result = pcall(parent.CreateFontString, parent, nil, layer, inherit)
    if ok then fs = result end
    if not fs then
        ok, result = pcall(parent.CreateFontString, parent, nil, layer, "GameFontNormal")
        if ok then fs = result end
    end
    if not fs then return nil end
    fs._gwStyle = styleName or "body"
    Theme.ApplyStyle(fs, styleName)
    -- Default colour follows the inherited game font: gold for Normal,
    -- white for Highlight. Callers may override with Theme.SetTextColor.
    local style = Theme.Style[styleName or "body"] or Theme.Style.body
    local inherit = style.inherit or ""
    if inherit:find("Highlight") then
        Theme.SetTextColor(fs, Theme.Color.white)
    else
        Theme.SetTextColor(fs, Theme.Color.gold)
    end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    return fs
end

function Theme.SetText(fs, text, styleName)
    if not fs or not fs.SetText then return false end
    local s = Theme.AsText(text)
    if styleName then
        Theme.ApplyStyle(fs, styleName, s)
    end
    if not Theme.EnsureFont(fs, styleName) then
        -- Refuse to SetText on a faceless string — that errors on Forever.
        return false
    end
    -- Skip a no-op SetText. Roster-driven Refresh used to rewrite the
    -- same plaque, status and row labels several times a second.
    if fs.GetText then
        local okg, cur = pcall(fs.GetText, fs)
        if okg and cur == s then
            return true
        end
    end
    local ok = pcall(fs.SetText, fs, s)
    return ok and true or false
end

function Theme.SetTextColor(fs, color, a)
    if not fs or not fs.SetTextColor then return false end
    local r, g, b, al = Theme.Unpack(color, a)
    return pcall(fs.SetTextColor, fs, r, g, b, al) and true or false
end

-- SetHighlightTexture(nil) errors on Forever. Never pass nil.
function Theme.SetHighlightTexture(btn, path)
    if not btn or not btn.SetHighlightTexture then return false end
    if path == nil then
        -- A 1-pixel gold glow from our media, not a clear.
        path = GW.MEDIA .. "fade"
    end
    return pcall(btn.SetHighlightTexture, btn, path) and true or false
end

function Theme.SetColorTexture(tex, color, a)
    if not tex then return false end
    local r, g, b, al = Theme.Unpack(color, a)
    if tex.SetColorTexture then
        return pcall(tex.SetColorTexture, tex, r, g, b, al) and true or false
    end
    if tex.SetTexture and tex.SetVertexColor then
        pcall(tex.SetTexture, tex, "Interface\\Buttons\\WHITE8X8")
        return pcall(tex.SetVertexColor, tex, r, g, b, al) and true or false
    end
    return false
end

function Theme.Media(file)
    return GW.MEDIA .. file
end

-- 0.1.0-alpha.33: Blizzard-native row highlight. The game's own soft
-- quest-title glow (the bar the stock quest log draws behind a
-- selected title), tinted gold and added on top — not a flat colour
-- wash. Used for selected rows (between two gilt rules) and hover.
Theme.NATIVE_HL = "Interface\\QuestFrame\\UI-QuestTitleHighlight"
function Theme.NativeHighlight(t, alpha)
    if not t then return t end
    local ok = false
    if t.SetTexture then ok = pcall(t.SetTexture, t, Theme.NATIVE_HL) end
    if ok then
        if t.SetTexCoord then pcall(t.SetTexCoord, t, 0, 1, 0, 1) end
        if t.SetBlendMode then pcall(t.SetBlendMode, t, "ADD") end
        if t.SetVertexColor then pcall(t.SetVertexColor, t, 1, 0.82, 0.32, alpha or 0.70) end
    else
        Theme.SetColorTexture(t, Theme.Color.gold, (alpha or 0.7) * 0.18)
    end
    t._gwNativeHL = true
    return t
end

-- Raised gilt rule (the bevelled gold_divider art with soft end
-- fades). Selected rows sit between two of these; the active tab
-- and the active filter pill carry one underneath.
function Theme.GiltRule(parent, height, layer, sub)
    if not parent or not parent.CreateTexture then return nil end
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, GW.ClampSublevel(sub or 2))
    if t.SetTexture then pcall(t.SetTexture, t, Theme.Media("gold_divider")) end
    if t.SetHeight then t:SetHeight(height or 4) end
    return t
end

function Theme.Icon(name)
    -- HD 3D icons in Media/Icons: 128×128 uncompressed 32-bit TGAs,
    -- frameless painted glyphs (punched subject, 2px #000000 outline,
    -- soft #000000 drop shadow, subtle gold glow, fully transparent
    -- corners). Icons never sit in a well, box or frame.
    return GW.MEDIA .. "Icons\\" .. name
end

-- Painted atmosphere for the right side of the Home header banner.
-- This is never the guild symbol; the banner's left emblem is the
-- player's live guild tabard (rosette fallback). The left third of
-- the painting fades so the name and tabard stay readable.
function Theme.HeaderArt()
    return Theme.Media("header_twilight_castle")
end

-- Activity-card thumbnails, picked by activity type. Canonical kinds
-- are openworld (windmill), dungeon (arch), and social (campfire).
-- Unknown types fall back to openworld. These are frame art, not data.
Theme.ActivityThumbFile = {
    openworld = "thumb_openworld",
    dungeon   = "thumb_dungeon",
    social    = "thumb_social",
}

local ACTIVITY_ALIAS = {
    openworld = "openworld", world = "openworld", outing = "openworld",
    explore = "openworld", travel = "openworld", welcome = "openworld",
    quest = "openworld",
    welcomeouting = "openworld", welcome_outing = "openworld",
    ["welcome outing"] = "openworld",
    exploretogether = "openworld", explore_together = "openworld",
    ["explore together"] = "openworld",
    finishtogether = "openworld", finish_together = "openworld",
    ["finish together"] = "openworld", finish = "openworld",
    events = "openworld", event = "openworld",
    runs = "dungeon",
    dungeon = "dungeon", run = "dungeon", learning = "dungeon",
    learningrun = "dungeon", learning_run = "dungeon",
    ["learning run"] = "dungeon", instance = "dungeon",
    raid = "dungeon", delve = "dungeon",
    social = "social", gathering = "social", camp = "social",
    hosting = "social", sharedhosting = "social",
    shared_hosting = "social", ["shared hosting"] = "social",
    meeting = "social", hangout = "social", project = "social",
    guildproject = "social", guild_project = "social",
    ["guild project"] = "social",
}

function Theme.ActivityKind(typeOrTemplate)
    if type(typeOrTemplate) ~= "string" or typeOrTemplate == "" then
        return "openworld"
    end
    local s = string.lower(typeOrTemplate)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    local underscored = string.gsub(string.gsub(s, "%s+", "_"), "%-+", "_")
    local squeezed = string.gsub(s, "[%s%-%_]+", "")
    local kind = ACTIVITY_ALIAS[s] or ACTIVITY_ALIAS[underscored] or ACTIVITY_ALIAS[squeezed]
    if kind then return kind end
    if string.find(s, "dungeon", 1, true) or string.find(s, "raid", 1, true)
        or string.find(s, "learning", 1, true) or string.find(s, "instance", 1, true) then
        return "dungeon"
    end
    if string.find(s, "social", 1, true) or string.find(s, "host", 1, true)
        or string.find(s, "camp", 1, true) or string.find(s, "gather", 1, true) then
        return "social"
    end
    return "openworld"
end

function Theme.ActivityThumb(typeOrTemplate)
    local kind = Theme.ActivityKind(typeOrTemplate)
    local file = Theme.ActivityThumbFile[kind] or Theme.ActivityThumbFile.openworld
    return Theme.Media(file)
end

local function piece(f, layer, sub, file, w, h, texW, texH)
    local t = f:CreateTexture(nil, layer, nil, GW.ClampSublevel(sub))
    if t.SetTexture then pcall(t.SetTexture, t, Theme.Media(file)) end
    if t.SetTexCoord and texW and texH and texW > 0 and texH > 0 then
        pcall(t.SetTexCoord, t, 0, w / texW, 0, h / texH)
    end
    return t
end


-- A gold-framed guild emblem: background, border and emblem layered
-- the way the game's own guild frame does. If tabard data is missing,
-- the bundled LITA 9-loop rosette (copied from Questing Gate's title
-- crest) is shown instead. kind: "crest", "hanging", "header".
function Theme.CreateGuildEmblem(parent, opts)
    opts = opts or {}
    local kind = opts.kind or "crest"
    local size = tonumber(opts.size) or 88
    local width = tonumber(opts.width) or size
    local height = tonumber(opts.height) or size
    if kind == "hanging" then
        width = tonumber(opts.width) or math.floor(size * 0.72 + 0.5)
        height = tonumber(opts.height) or size
    elseif kind == "header" then
        width = tonumber(opts.width) or (size + 8)
        height = tonumber(opts.height) or size
    end

    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width, height)
    f:EnableMouse(true)
    f._kind = kind
    f._size = size

    -- Black plate behind everything so the gold rim reads as a frame.
    f.plate = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-2))
    Theme.SetColorTexture(f.plate, Theme.Color.black, 1)
    f.plate:SetAllPoints()

    f.bg = f:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(0))
    f.bg:SetPoint("TOPLEFT", 3, -3)
    f.bg:SetPoint("BOTTOMRIGHT", -3, 3)

    f.border = f:CreateTexture(nil, "BORDER", nil, GW.ClampSublevel(0))
    f.border:SetPoint("TOPLEFT", 2, -2)
    f.border:SetPoint("BOTTOMRIGHT", -2, 2)

    f.emblem = f:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(1))
    -- Leave a little inset so the emblem sits inside the border.
    local inset = (kind == "crest") and 8 or 5
    f.emblem:SetPoint("TOPLEFT", inset, -inset)
    f.emblem:SetPoint("BOTTOMRIGHT", -inset, inset)

    f.fallback = f:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(2))
    if f.fallback.SetTexture then
        -- Prefer the clearly named rosette copy; crest.tga is the same file.
        local ok = pcall(f.fallback.SetTexture, f.fallback, Theme.Media("rosette"))
        if not ok then
            pcall(f.fallback.SetTexture, f.fallback, Theme.Media("crest"))
        end
    end
    f.fallback:SetAllPoints()

    -- Portrait sits in the hole already cut into the TopLeft art; do not
    -- add a custom rim. Other kinds keep a quiet black plate only.
    if kind ~= "portrait" then
        Theme.ApplyMetallicChrome(f, height)
    else
        -- Hide the extra plate so the native circular frame is what you see.
        if f.plate and f.plate.Hide then f.plate:Hide() end
    end

    local function setShown(tex, on)
        if not tex then return end
        if on then
            if tex.Show then pcall(tex.Show, tex) end
        else
            if tex.Hide then pcall(tex.Hide, tex) end
        end
    end

    function f:ShowFallback()
        setShown(self.bg, false)
        setShown(self.border, false)
        setShown(self.emblem, false)
        setShown(self.fallback, true)
        self._mode = "fallback"
        self._source = "rosette"
        return false
    end

    function f:Apply()
        -- Always start from a clean fallback; a successful apply hides it.
        if self.fallback and self.fallback.SetTexture then
            local ok = pcall(self.fallback.SetTexture, self.fallback, Theme.Media("rosette"))
            if not ok then
                pcall(self.fallback.SetTexture, self.fallback, Theme.Media("crest"))
            end
        end
        setShown(self.bg, true)
        setShown(self.border, true)
        setShown(self.emblem, true)
        if not GW.Compat or not GW.Compat.ApplyGuildTabard then
            return self:ShowFallback()
        end
        local ok, source = GW.Compat.ApplyGuildTabard(self.emblem, self.bg, self.border, { kind = self._kind })
        if ok then
            setShown(self.fallback, false)
            setShown(self.bg, true)
            setShown(self.border, true)
            setShown(self.emblem, true)
            self._mode = "tabard"
            self._source = source
            return true, source
        end
        return self:ShowFallback()
    end

    -- Default to the rosette until Apply is called with live data.
    f:ShowFallback()
    return f
end

-- Stock Blizzard texture paths (classic-era / Forever). Used wherever
-- the game already ships the art, so the window belongs in the client.
Theme.Blizz = {
    dialogBg      = "Interface\\DialogFrame\\UI-DialogBox-Background",
    dialogBorder  = "Interface\\DialogFrame\\UI-DialogBox-Border",
    dialogHeader  = "Interface\\DialogFrame\\UI-DialogBox-Header",
    tooltipBg     = "Interface\\Tooltips\\UI-Tooltip-Background",
    tooltipBorder = "Interface\\Tooltips\\UI-Tooltip-Border",
    btnUp         = "Interface\\Buttons\\UI-Panel-Button-Up",
    btnDown       = "Interface\\Buttons\\UI-Panel-Button-Down",
    btnHi         = "Interface\\Buttons\\UI-Panel-Button-Highlight",
    btnDis        = "Interface\\Buttons\\UI-Panel-Button-Disabled",
    closeUp       = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up",
    closeDown     = "Interface\\Buttons\\UI-Panel-MinimizeButton-Down",
    closeHi       = "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight",
    closeAlt      = "Interface\\Buttons\\UI-Panel-CloseButton-Up",
    tabActive     = "Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab",
    tabInactive   = "Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab",
    scrollUp      = "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up",
    scrollDown    = "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up",
    checkUp       = "Interface\\Buttons\\UI-CheckBox-Up",
    checkDown     = "Interface\\Buttons\\UI-CheckBox-Down",
    checkOn       = "Interface\\Buttons\\UI-CheckBox-Check",
    checkHi       = "Interface\\Buttons\\UI-CheckBox-Highlight",
    slot          = "Interface\\Buttons\\UI-Quickslot2",
    portraitRing  = "Interface\\Minimap\\MiniMap-TrackingBorder",
    rock          = "Interface\\FrameGeneral\\UI-Background-Rock",
    dropHi        = "Interface\\Buttons\\UI-Common-MouseHilight",
    input         = "Interface\\ChatFrame\\UI-ChatInputBorder-Left",
    -- Stock Guild / Friends 4-piece art, native 256x256 and 128x256. Never stretch.
    -- The in-game guild tab uses ClassTrainer tops + GuildFrame bottoms (FriendsFrame.lua).
    guildTopLeft    = "Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopLeft",
    guildTopRight   = "Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopRight",
    guildBotLeft    = "Interface\\FriendsFrame\\GuildFrame-BotLeft",
    guildBotRight   = "Interface\\FriendsFrame\\GuildFrame-BotRight",
    charTopLeft     = "Interface\\PaperDollInfoFrame\\UI-Character-General-TopLeft",
    charTopRight    = "Interface\\PaperDollInfoFrame\\UI-Character-General-TopRight",
    charBotLeft     = "Interface\\PaperDollInfoFrame\\UI-Character-General-BottomLeft",
    charBotRight    = "Interface\\PaperDollInfoFrame\\UI-Character-General-BottomRight",
    friendsBotLeft  = "Interface\\FriendsFrame\\UI-FriendsFrame-BotLeft",
    friendsBotRight = "Interface\\FriendsFrame\\UI-FriendsFrame-BotRight",
    questHighlight  = "Interface\\QuestFrame\\UI-QuestTitleHighlight",
    tabHighlight    = "Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight",

}

-- Real game icons (Interface\\Icons), used in standard square slots.
Theme.GameIcon = {
    home       = "Interface\\Icons\\INV_Misc_Rune_01",
    members    = "Interface\\Icons\\INV_Misc_GroupNeedMore",
    activities = "Interface\\Icons\\INV_Misc_Map_01",
    requests   = "Interface\\Icons\\INV_Letter_15",
    chronicle  = "Interface\\Icons\\INV_Misc_Book_09",
    officer    = "Interface\\Icons\\INV_Shield_06",
    settings   = "Interface\\Icons\\Trade_Engineering",
    bank       = "Interface\\Icons\\INV_Misc_Coin_02",
    calendar   = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    invite     = "Interface\\Icons\\Spell_Holy_PrayerOfHealing",
    chat       = "Interface\\Icons\\INV_Letter_10",
    original   = "Interface\\Icons\\INV_Misc_Book_11",
    motd       = "Interface\\Icons\\INV_Misc_Note_01",
    signup     = "Interface\\Icons\\INV_Misc_GroupNeedMore",
}

local _serial = 0
function Theme.NewName(prefix)
    _serial = _serial + 1
    return "GWYS_" .. (prefix or "W") .. _serial
end

function Theme.CreateTemplate(frameType, parent, template, name)
    -- Forever-safe: try the native XML template, fall back to a bare frame.
    name = name or Theme.NewName(frameType or "F")
    if template then
        local ok, f = pcall(CreateFrame, frameType, name, parent, template)
        if ok and f then return f, template end
    end
    local ok, f = pcall(CreateFrame, frameType, name, parent)
    if ok and f then return f, nil end
    return CreateFrame(frameType, nil, parent), nil
end


-- Templates that exist on modern-classic / Forever-style clients
-- (Interface 16001 is a modern-client-based classic). Tried in order
-- at CreateFrame time; a missing template errors, which we pcall.
Theme.FRAME_TEMPLATES = {
    "ButtonFrameTemplate",
    "PortraitFrameTemplate",
    "PortraitFrameTemplateNoCloseButton",
    "BasicFrameTemplateWithInset",
    "BasicFrameTemplate",
}

function Theme.EnsureSize(f, w, h)
    if not f then return end
    w = w or Theme.Size.frameWidth
    h = h or Theme.Size.frameHeight
    if f.SetSize then pcall(f.SetSize, f, w, h) end
    if f.SetWidth then pcall(f.SetWidth, f, w) end
    if f.SetHeight then pcall(f.SetHeight, f, h) end
end

-- Design size is 1100x640. If UIParent is smaller (a 1024x576-scaled
-- screen, for example), shrink the pixel size — never SetScale.
function Theme.FittedSize()
    local w = Theme.Size.frameWidth
    local h = Theme.Size.frameHeight
    local margin = 40
    local pw, ph
    if UIParent then
        if UIParent.GetWidth then pw = UIParent:GetWidth() end
        if UIParent.GetHeight then ph = UIParent:GetHeight() end
    end
    if type(pw) == "number" and pw > 80 then
        if w > pw - margin then w = math.max(700, pw - margin) end
    end
    if type(ph) == "number" and ph > 80 then
        if h > ph - margin then h = math.max(420, ph - margin) end
    end
    return math.floor(w + 0.5), math.floor(h + 0.5)
end

function Theme.PaintFallbackBorder(f)
    -- Last-resort visible gold edge if SetBackdrop and DialogBox art
    -- both fail. Not rivets, not a custom plaque — a 2px metallic rim
    -- so the frame can never be invisible.
    if not f or not f.CreateTexture then return end
    if f.gwEdge then return end
    local function edge(pointA, relA, pointB, relB, w, h)
        local t = f:CreateTexture(nil, "BORDER")
        Theme.SetColorTexture(t, Theme.Color.gold, 1)
        t:SetPoint(pointA, f, relA, 0, 0)
        t:SetPoint(pointB, f, relB, 0, 0)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
        return t
    end
    f.gwEdge = {
        edge("TOPLEFT", "TOPLEFT", "TOPRIGHT", "TOPRIGHT", nil, 2),
        edge("BOTTOMLEFT", "BOTTOMLEFT", "BOTTOMRIGHT", "BOTTOMRIGHT", nil, 2),
        edge("TOPLEFT", "TOPLEFT", "BOTTOMLEFT", "BOTTOMLEFT", 2, nil),
        edge("TOPRIGHT", "TOPRIGHT", "BOTTOMRIGHT", "BOTTOMRIGHT", 2, nil),
    }
end

function Theme.EnsureVisibleChrome(f, used)
    -- NEVER an invisible frame. A dark fill always covers the panel.
    -- DialogBox art is applied when we did not inherit a real template
    -- (those paths were proven to load on Forever in 0.1.0-alpha.4).
    if not f or not f.CreateTexture then return end
    if not f.gwFill then
        f.gwFill = f:CreateTexture(nil, "BACKGROUND")
        f.gwFill:SetAllPoints(f)
    end
    local painted = false
    if f.gwFill.SetTexture then
        painted = pcall(f.gwFill.SetTexture, f.gwFill, Theme.Blizz.dialogBg)
    end
    if not painted then
        Theme.SetColorTexture(f.gwFill, Theme.Color.black, 0.95)
    else
        if f.gwFill.SetVertexColor then
            -- Subtle dark tint, the only LITA wash allowed on the fill.
            pcall(f.gwFill.SetVertexColor, f.gwFill, 0.10, 0.08, 0.07, 1)
        end
        if f.gwFill.SetHorizTile then pcall(f.gwFill.SetHorizTile, f.gwFill, true) end
        if f.gwFill.SetVertTile then pcall(f.gwFill.SetVertTile, f.gwFill, true) end
    end
    local inherited = used and used ~= "DialogBoxFallback" and used ~= ""
    local chrome
    if not inherited then
        local ok = Theme.ApplyDialogBackdrop(f)
        if ok then
            chrome = "DialogBoxFallback"
        else
            Theme.PaintFallbackBorder(f)
            chrome = "gold-rim"
        end
    else
        -- If the template created a frame but has no NineSlice / inset
        -- of its own, still give it a DialogBox border so chrome is
        -- visible. We only skip this when the template clearly brought art.
        if not f.NineSlice and not f.Inset and not f.TopTileStreaks then
            local ok = Theme.ApplyDialogBackdrop(f)
            if ok then
                chrome = used .. "+DialogBox-overlay (no NineSlice/Inset)"
            else
                Theme.PaintFallbackBorder(f)
                chrome = used .. "+gold-rim (no NineSlice/Inset)"
            end
        else
            chrome = used .. " (native NineSlice/Inset)"
        end
    end
    f._gwChrome = chrome
    return chrome
end

function Theme.RecordChrome(frame, used, attempts)
    local info = {
        template       = used or "?",
        chrome         = (frame and frame._gwChrome) or "?",
        attempts       = attempts or "",
        nineSlice      = (frame and frame.NineSlice) and true or false,
        inset          = (frame and frame.Inset) and true or false,
        topTileStreaks = (frame and frame.TopTileStreaks) and true or false,
        closeSource    = "pending",
    }
    if frame then
        frame._gwTemplate = used
        frame._gwChromeInfo = info
    end
    GW.ChromeInfo = info
    return info
end

function Theme.ChromeSummary()
    local i = GW.ChromeInfo or {}
    return "Chrome: template=" .. tostring(i.template or "?")
        .. "  paint=" .. tostring(i.chrome or "?")
        .. "  close=" .. tostring(i.closeSource or "?")
        .. "  NineSlice=" .. tostring(i.nineSlice)
        .. " Inset=" .. tostring(i.inset)
        .. "  tries: " .. tostring(i.attempts or "?")
end

function Theme.CreateMainFrame(name, parent)
    local used, frame
    local attempts, i = {}, nil
    for i = 1, #Theme.FRAME_TEMPLATES do
        local tmpl = Theme.FRAME_TEMPLATES[i]
        local ok, f = pcall(CreateFrame, "Frame", name, parent, tmpl)
        if ok and f then
            attempts[#attempts + 1] = tmpl .. "=ok"
            frame, used = f, tmpl
            local j
            for j = i + 1, #Theme.FRAME_TEMPLATES do
                attempts[#attempts + 1] = Theme.FRAME_TEMPLATES[j] .. "=not-tried"
            end
            break
        else
            local err = tostring(f or "nil")
            if #err > 80 then err = string.sub(err, 1, 80) end
            -- Collapse newlines so the /gw diag line stays one line.
            err = err:gsub("[%c]", " ")
            attempts[#attempts + 1] = tmpl .. "=FAIL(" .. err .. ")"
        end
    end
    if not frame then
        -- Some clients want BackdropTemplate on a bare frame so
        -- SetBackdrop works. Try that, then a plain Frame.
        local ok, f = pcall(CreateFrame, "Frame", name, parent, "BackdropTemplate")
        if ok and f then
            frame, used = f, "DialogBoxFallback"
            attempts[#attempts + 1] = "BackdropTemplate=ok (DialogBoxFallback)"
        else
            frame = CreateFrame("Frame", name, parent)
            used = "DialogBoxFallback"
            attempts[#attempts + 1] = "plain Frame (DialogBoxFallback)"
        end
    end
    Theme.EnsureSize(frame, Theme.Size.frameWidth, Theme.Size.frameHeight)
    Theme.EnsureVisibleChrome(frame, used)
    Theme.RecordChrome(frame, used, table.concat(attempts, "; "))
    return frame, used
end

function Theme.FindCloseButton(f)
    if not f then return nil end
    if f.CloseButton then return f.CloseButton end
    if f.Close then return f.Close end
    local n = f.GetName and f:GetName()
    if n and _G[n .. "CloseButton"] then return _G[n .. "CloseButton"] end
    return nil
end

function Theme.FindTitleRegion(f)
    if not f then return nil end
    if f.TitleText then return f.TitleText end
    if f.TitleContainer and f.TitleContainer.TitleText then
        return f.TitleContainer.TitleText
    end
    local n = f.GetName and f:GetName()
    if n and _G[n .. "TitleText"] then return _G[n .. "TitleText"] end
    return nil
end

function Theme.SetFrameTitle(f, text)
    text = text or (GW and GW.NAME) or "Guild Gate"
    if f and f.SetTitle then pcall(f.SetTitle, f, text) end
    local fs = Theme.FindTitleRegion(f)
    if fs then
        Theme.EnsureFont(fs, "label")
        Theme.SetText(fs, text, "label")
        Theme.SetTextColor(fs, Theme.Color.gold)
    end
    if f and f.gwDeco and f.gwDeco.title then
        Theme.SetText(f.gwDeco.title, text, "label")
        Theme.SetTextColor(f.gwDeco.title, Theme.Color.gold)
    end
end


function Theme.TryBackdrop(frame, info, color, border)
    if not frame or not frame.SetBackdrop then return false end
    local ok = pcall(frame.SetBackdrop, frame, info)
    if not ok then return false end
    if color and frame.SetBackdropColor then
        local r, g, b, a = Theme.Unpack(color)
        pcall(frame.SetBackdropColor, frame, r, g, b, a)
    end
    if border and frame.SetBackdropBorderColor then
        local r, g, b, a = Theme.Unpack(border)
        pcall(frame.SetBackdropBorderColor, frame, r, g, b, a)
    end
    return true
end

function Theme.ApplyDialogBackdrop(frame, edge)
    -- Tiled DialogBox, black fill, gold-tinted border. `edge` defaults
    -- to 32 (a stock dialog). The main window passes 24 so the 24-px
    -- layout inset sits just inside the gold lip.
    edge = tonumber(edge) or 32
    if edge < 12 then edge = 12 end
    if edge > 32 then edge = 32 end
    local inset = math.max(6, math.floor(edge * 0.4 + 0.5))
    local info = {
        bgFile   = Theme.Blizz.dialogBg,
        edgeFile = Theme.Blizz.dialogBorder,
        tile     = true,
        tileSize = 32,
        edgeSize = edge,
        insets   = { left = inset, right = inset, top = inset, bottom = inset },
    }
    local ok = Theme.TryBackdrop(frame, info, Theme.Color.black, Theme.Color.gold)
    if not ok then
        -- Fallback: a black plate and a gold bevel, still a game-panel look.
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        Theme.SetColorTexture(bg, Theme.Color.black, 1)
        bg:SetAllPoints()
        if Theme.GoldBevel then Theme.GoldBevel(frame) end
    end
    return ok
end

function Theme.ApplyInset(frame)
    -- One inner border: our gold recessed "inset" nine-slice (own art; QG still has the older sheet as
    -- Questing Gate's L-window insets), #000000 + dark-stone fill.
    -- Never GoldBevel and never a stock Tooltip-Border — those two
    -- looks fought each other and, when stacked, doubled the line.
    if not frame then return false end
    if GW and GW.Lita and GW.Lita.PaintInset then
        GW.Lita.PaintInset(frame)
        return true
    end
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel and GW.ClampSublevel(-7) or -7)
    Theme.SetColorTexture(bg, Theme.Color.black, 1)
    bg:SetPoint("TOPLEFT", 3, -3)
    bg:SetPoint("BOTTOMRIGHT", -3, 3)
    frame.gwInsetBg = bg
    frame._gwInset = true
    return false
end

function Theme.ApplyIconSlot(frame, iconPath, size)
    -- Square game-icon in the default Quickslot2 border.
    size = tonumber(size) or 36
    frame:SetSize(size, size)
    if not frame.icon then
        frame.icon = frame:CreateTexture(nil, "ARTWORK")
        frame.icon:SetPoint("TOPLEFT", 2, -2)
        frame.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    if iconPath and frame.icon.SetTexture then
        pcall(frame.icon.SetTexture, frame.icon, iconPath)
    end
    if not frame.slot then
        frame.slot = frame:CreateTexture(nil, "OVERLAY")
        if frame.slot.SetTexture then
            pcall(frame.slot.SetTexture, frame.slot, Theme.Blizz.slot)
        end
        -- Quickslot2 is larger than the icon; inset so the border sits on the edge.
        frame.slot:SetPoint("TOPLEFT", -10, 10)
        frame.slot:SetPoint("BOTTOMRIGHT", 10, -10)
    end
    return frame
end

function Theme.ApplyPanelButtonTextures(btn)
    -- Manual UIPanelButton look when the XML template is missing.
    if not btn then return end
    if btn.SetNormalTexture then pcall(btn.SetNormalTexture, btn, Theme.Blizz.btnUp) end
    if btn.SetPushedTexture then pcall(btn.SetPushedTexture, btn, Theme.Blizz.btnDown) end
    if btn.SetHighlightTexture then
        -- Never pass nil. Forever errors on SetHighlightTexture(nil).
        pcall(btn.SetHighlightTexture, btn, Theme.Blizz.btnHi)
    end
    if btn.SetDisabledTexture then pcall(btn.SetDisabledTexture, btn, Theme.Blizz.btnDis) end
    local n = btn.GetNormalTexture and btn:GetNormalTexture()
    -- UIPanelTemplates.xml: left=0 right=0.625 top=0 bottom=0.6875
    if n and n.SetTexCoord then pcall(n.SetTexCoord, n, 0, 0.625, 0, 0.6875) end
end

-- Main-window chrome. Prefer a real Forever / modern-classic template
-- (ButtonFrameTemplate, PortraitFrameTemplate, …) already applied by
-- Theme.CreateMainFrame. If those are missing, CreateMainFrame has
-- already applied a DialogBox border and a dark fill — the same art
-- that was visible on Forever in 0.1.0-alpha.4. We do NOT rely on
-- 1.12 FriendsFrame four-piece paths; those failed to load on Forever
-- and left a tiny dark rectangle.
-- Portrait: the guild tabard (rosette fallback) in the portrait slot.
-- Title: GameFontNormal. Close is handled by Shell (use the template's
-- close if it has one, otherwise one UIPanelCloseButton).
function Theme.Decorate(f, opts)
    -- Exact Questing Gate beta.19 outer frame (gold filigree rails,
    -- jewel corners, bottom gem, gold plaque, top-center crest).
    -- Requires GW.Lita, loaded immediately after this file.
    opts = opts or {}
    if not opts.scale then opts.scale = Theme.Size.decoScale end
    if not opts.crestSize then opts.crestSize = Theme.Size.crestSize end
    if opts.title == nil then opts.title = (GW and GW.NAME) or "Guild Gate" end
    local d
    if GW.Lita and GW.Lita.Decorate then
        d = GW.Lita.Decorate(f, opts)
    else
        d = { title = Theme.CreateFontString(f, "OVERLAY", "plaque") }
        f.gwDeco = d
        Theme.EnsureSize(f, Theme.Size.frameWidth, Theme.Size.frameHeight)
    end
    Theme.EnsureSize(f, Theme.Size.frameWidth, Theme.Size.frameHeight)
    if d and d.ApplyEmblem then d:ApplyEmblem() end
    return d
end

function Theme.RefreshEmblems(deco)
    if type(deco) ~= "table" then return end
    if deco.ApplyEmblem then deco:ApplyEmblem() end
    if deco.crest and deco.crest.Apply then deco.crest:Apply() end
    if deco.portrait and deco.portrait.Apply then deco.portrait:Apply() end
    if deco.hanging and deco.hanging.Apply then deco.hanging:Apply() end
    if deco.headerEmblem and deco.headerEmblem.Apply then deco.headerEmblem:Apply() end
end



-- Metallic gold / silver chrome for buttons: gold outer rim, gold-bright
-- inner rim, silver hairline, a top sheen and a bottom shade — the same
-- language as the frame rails, not a flat yellow outline.
function Theme.ApplyMetallicChrome(frame, height)
    if not frame or not frame.CreateTexture then return end
    height = tonumber(height) or (frame.GetHeight and frame:GetHeight()) or 24
    local function rim(color, a, inset, thickness, layer, sub, edge)
        local tex = frame:CreateTexture(nil, layer or "BORDER", nil, GW.ClampSublevel(sub or 0))
        Theme.SetColorTexture(tex, color, a)
        if edge == "top" then
            tex:SetPoint("TOPLEFT", inset, -inset)
            tex:SetPoint("TOPRIGHT", -inset, -inset)
            tex:SetHeight(thickness)
        elseif edge == "bottom" then
            tex:SetPoint("BOTTOMLEFT", inset, inset)
            tex:SetPoint("BOTTOMRIGHT", -inset, inset)
            tex:SetHeight(thickness)
        elseif edge == "left" then
            tex:SetPoint("TOPLEFT", inset, -inset)
            tex:SetPoint("BOTTOMLEFT", inset, inset)
            tex:SetWidth(thickness)
        else
            tex:SetPoint("TOPRIGHT", -inset, -inset)
            tex:SetPoint("BOTTOMRIGHT", -inset, inset)
            tex:SetWidth(thickness)
        end
        return tex
    end
    local edges = { "top", "bottom", "left", "right" }
    local i
    -- Deep gold outer, metallic gold on top of it, silver inset hairline.
    for i = 1, #edges do
        rim(Theme.Color.goldDeep, 1, 0, 1, "BORDER", 0, edges[i])
        rim(Theme.Color.gold, 1, 1, 1, "BORDER", 1, edges[i])
        rim(Theme.Color.silverBright, 0.40, 2, 1, "BORDER", 2, edges[i])
    end
    -- Polished top sheen (upper third), additive.
    local sheenH = math.max(3, math.floor((tonumber(height) or 24) * 0.38 + 0.5))
    local sheen = frame:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(2))
    Theme.SetColorTexture(sheen, Theme.Color.goldBright, 0.30)
    sheen:SetPoint("TOPLEFT", 3, -3)
    sheen:SetPoint("TOPRIGHT", -3, -3)
    sheen:SetHeight(sheenH)
    if sheen.SetBlendMode then pcall(sheen.SetBlendMode, sheen, "ADD") end
    local hair = frame:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(3))
    Theme.SetColorTexture(hair, Theme.Color.goldBright, 0.75)
    hair:SetPoint("TOPLEFT", 3, -3)
    hair:SetPoint("TOPRIGHT", -3, -3)
    hair:SetHeight(1)
    if hair.SetBlendMode then pcall(hair.SetBlendMode, hair, "ADD") end
    -- Bottom shade so the plate reads as metal, not a flat fill.
    local shade = frame:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(2))
    Theme.SetColorTexture(shade, Theme.Color.goldDeep, 0.55)
    shade:SetPoint("BOTTOMLEFT", 3, 3)
    shade:SetPoint("BOTTOMRIGHT", -3, 3)
    shade:SetHeight(2)
    -- Soft gloss, same asset as the frame, reduced-motion friendly (static).
    local gloss = frame:CreateTexture(nil, "OVERLAY", nil, GW.ClampSublevel(-1))
    if gloss.SetTexture then pcall(gloss.SetTexture, gloss, Theme.Media("gloss")) end
    gloss:SetPoint("TOPLEFT", 3, -3)
    gloss:SetPoint("BOTTOMRIGHT", -3, 3)
    if gloss.SetAlpha then gloss:SetAlpha(0.07) end
    if gloss.SetBlendMode then pcall(gloss.SetBlendMode, gloss, "ADD") end
    return true
end

function Theme.GoldLine(parent, w)
    local t = parent:CreateTexture(nil, "ARTWORK")
    Theme.SetColorTexture(t, Theme.Color.gold, 0.85)
    t:SetHeight(1)
    if w then t:SetWidth(w) end
    -- A brighter silver-sheen hairline on top of the gold.
    local s = parent:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(1))
    Theme.SetColorTexture(s, Theme.Color.silverBright, 0.35)
    s:SetHeight(1)
    s:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 1)
    s:SetPoint("TOPRIGHT", t, "TOPRIGHT", 0, 1)
    t.sheen = s
    return t
end

function Theme.GoldBevel(parent)
    -- Rich metallic rim only: deep gold, gold, bright gold, silver hairline.
    -- Never a gold wash over the interior (that reads as olive/khaki).
    -- Explicit four-edge bevel, three gold layers plus a silver hairline.
    local function rim(color, a, inset, sublayer)
        local top = parent:CreateTexture(nil, "BORDER", nil, GW.ClampSublevel(sublayer))
        Theme.SetColorTexture(top, color, a)
        top:SetPoint("TOPLEFT", inset, -inset)
        top:SetPoint("TOPRIGHT", -inset, -inset)
        top:SetHeight(1)
        local bot = parent:CreateTexture(nil, "BORDER", nil, GW.ClampSublevel(sublayer))
        Theme.SetColorTexture(bot, color, a)
        bot:SetPoint("BOTTOMLEFT", inset, inset)
        bot:SetPoint("BOTTOMRIGHT", -inset, inset)
        bot:SetHeight(1)
        local left = parent:CreateTexture(nil, "BORDER", nil, GW.ClampSublevel(sublayer))
        Theme.SetColorTexture(left, color, a)
        left:SetPoint("TOPLEFT", inset, -inset)
        left:SetPoint("BOTTOMLEFT", inset, inset)
        left:SetWidth(1)
        local right = parent:CreateTexture(nil, "BORDER", nil, GW.ClampSublevel(sublayer))
        Theme.SetColorTexture(right, color, a)
        right:SetPoint("TOPRIGHT", -inset, -inset)
        right:SetPoint("BOTTOMRIGHT", -inset, inset)
        right:SetWidth(1)
    end
    rim(Theme.Color.goldDeep,     1,    0, 0)
    rim(Theme.Color.gold,         1,    1, 1)
    rim(Theme.Color.goldBright,   0.90, 2, 2)
    rim(Theme.Color.silverBright, 0.40, 3, 3)
end

function Theme.PanelFill(parent, fill, sublevel)
    local t = parent:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(sublevel or 0))
    Theme.SetColorTexture(t, fill or Theme.Color.plumPanel, 1)
    t:SetAllPoints()
    Theme.GoldBevel(parent)
    return t
end

function Theme.JewelHeader(parent, title, iconName, height)
    -- Deep plum header bar with a gold hairline, an icon, and a gold title.
    -- The fill is plumHeader (clearly purple), never a gold or khaki wash.
    height = height or Theme.Size.cardHeader or 28
    local bar = parent:CreateTexture(nil, "ARTWORK")
    Theme.SetColorTexture(bar, Theme.Color.plumHeader, 1)
    bar:SetPoint("TOPLEFT", 3, -3)
    bar:SetPoint("TOPRIGHT", -3, -3)
    bar:SetHeight(height)
    local line = parent:CreateTexture(nil, "ARTWORK", nil, GW.ClampSublevel(1))
    Theme.SetColorTexture(line, Theme.Color.gold, 1)
    line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    line:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    line:SetHeight(1)
    local ico
    if iconName then
        ico = parent:CreateTexture(nil, "OVERLAY")
        ico:SetSize(16, 16)
        ico:SetPoint("TOPLEFT", 8, -8)
        if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon(iconName)) end
    end
    local fs = Theme.CreateFontString(parent, "OVERLAY", "section")
    Theme.SetText(fs, title or "", "section")
    Theme.SetTextColor(fs, Theme.Color.gold)
    if ico then
        fs:SetPoint("LEFT", ico, "RIGHT", 6, 0)
    else
        fs:SetPoint("TOPLEFT", 10, -8)
    end
    return { bar = bar, line = line, icon = ico, title = fs, height = height }
end
