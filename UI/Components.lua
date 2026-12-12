-- Guild Gate — reusable widgets. All text goes through Theme.SetText.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = {}
GW.Components = C
local L = GW.L

local function setShown(f, shown)
    if not f then return end
    if f.SetShown then
        pcall(f.SetShown, f, shown and true or false)
        return
    end
    if shown then
        if f.Show then pcall(f.Show, f) end
    else
        if f.Hide then pcall(f.Hide, f) end
    end
end

C.SetShown = setShown

function C.Label(parent, text, style, color)
    local fs = Theme.CreateFontString(parent, "OVERLAY", style or "body")
    Theme.SetText(fs, text or "", style or "body")
    Theme.SetTextColor(fs, color or Theme.Color.white)
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    return fs
end

-- Standard red/gold Blizzard panel button (UIPanelButtonTemplate).
-- Gold GameFontNormal text. Falls back to the same client button
-- textures if the XML template is not on this client. kind "crimson"
-- is still a panel button (the native art is already the red panel
-- look); we only change the label colour for danger.
function C.Button(parent, text, width, height, onClick, kind)
    -- Prefer our raised 3D LITA buttons (weathered bronze, pressed well).
    local color = "black"
    if kind == "crimson" or kind == "danger" then
        color = "crimson"
    elseif kind == "blue" then
        color = "blue"
    elseif kind == "purple" then
        color = "purple"
    end
    if GW.Lita and GW.Lita.Button then
        return GW.Lita.Button(parent, text, width or 120, height or 24, onClick, color)
    end
    local b, tmpl = Theme.CreateTemplate("Button", parent, "UIPanelButtonTemplate")
    b:SetSize(width or 120, height or 24)
    if not tmpl and Theme.ApplyPanelButtonTextures then
        Theme.ApplyPanelButtonTextures(b)
    end
    local fs = b.Text or (b.GetFontString and b:GetFontString())
    if not fs then
        fs = Theme.CreateFontString(b, "OVERLAY", "button")
        fs:SetPoint("CENTER", 0, 1)
        if b.SetFontString then pcall(b.SetFontString, b, fs) end
    end
    b.label = fs
    Theme.SetText(fs, text or "", "button")
    local labelColor = Theme.Color.gold
    if kind == "crimson" or kind == "danger" then
        labelColor = Theme.Color.goldBright or Theme.Color.gold
    end
    Theme.SetTextColor(fs, labelColor)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetJustifyH then fs:SetJustifyH("CENTER") end
    function b:SetText(t)
        Theme.SetText(self.label, t or "", "button")
    end
    function b:GetText()
        return (self.label and self.label.GetText and self.label:GetText()) or ""
    end
    function b:SetLabel(t) self:SetText(t) end
    function b:SetEnabledLook(on)
        -- Always stay mouse-enabled so a tooltip still appears.
        -- Disabled look is dim gold text, never grey, and the native
        -- Disabled texture if the template provided one.
        self._disabled = not on
        if on then
            if self.Enable then pcall(self.Enable, self) end
            Theme.SetTextColor(self.label, labelColor)
        else
            if self.Disable then pcall(self.Disable, self) end
            if self.Enable then pcall(self.Enable, self) end
            Theme.SetTextColor(self.label, Theme.Color.dimGold)
        end
        if self.EnableMouse then self:EnableMouse(true) end
    end
    if b.SetMotionScriptsWhileDisabled then
        pcall(b.SetMotionScriptsWhileDisabled, b, true)
    end
    b:SetScript("OnClick", function(self)
        if self._disabled then return end
        if onClick then
            local ok, err = pcall(onClick, self)
            if not ok and GW.NoteError then GW.NoteError("button", err) end
        end
    end)
    return b
end

function C.CloseButton(parent, onClick)
    -- Our sculpted bronze close disc. Native UIPanelCloseButton is the
    -- fallback if LITA is missing.
    if GW.Lita and GW.Lita.Close then
        if GW.ChromeInfo then GW.ChromeInfo.closeSource = "Lita.Close" end
        return GW.Lita.Close(parent, 32, onClick)
    end
    local b, tmpl = Theme.CreateTemplate("Button", parent, "UIPanelCloseButton")
    if not tmpl then
        -- Some clients name it MinimizeButton.
        local b2, t2 = Theme.CreateTemplate("Button", parent, "UIPanelCloseButtonNoScripts")
        if t2 then b, tmpl = b2, t2 end
    end
    b:SetSize(28, 28)
    if not tmpl then
        local up = Theme.Blizz and (Theme.Blizz.closeUp or Theme.Blizz.closeAlt)
        if b.SetNormalTexture and up then pcall(b.SetNormalTexture, b, up) end
        if b.SetPushedTexture and Theme.Blizz and Theme.Blizz.closeDown then
            pcall(b.SetPushedTexture, b, Theme.Blizz.closeDown)
        end
        if b.SetHighlightTexture and Theme.Blizz and Theme.Blizz.closeHi then
            -- Never pass nil. Forever errors on SetHighlightTexture(nil).
            pcall(b.SetHighlightTexture, b, Theme.Blizz.closeHi)
        end
    end
    b:SetScript("OnClick", function()
        if onClick then pcall(onClick) end
    end)
    C.SetTooltip(b, (GW.L and GW.L.CLOSE) or "Close")
    return b
end

function C.Check(parent, label, onChange)
    -- Native checkbox (UICheckButtonTemplate) with gold GameFontNormal label.
    -- 0.1.0-alpha.33: the gold LITA check (same art as the frame), and
    -- the whole row is the click target with the native quest-title
    -- glow on hover. The stock UICheckButtonTemplate is the fallback.
    local wrap = CreateFrame("Button", nil, parent)
    wrap:SetSize(420, 24)
    local box, tmpl
    if GW.Lita and GW.Lita.Check then
        box = GW.Lita.Check(wrap, 22)
        tmpl = true
    else
        box, tmpl = Theme.CreateTemplate("CheckButton", wrap, "UICheckButtonTemplate")
        box:SetSize(24, 24)
    end
    box:SetPoint("LEFT", 0, 0)
    local rowHl = wrap:CreateTexture(nil, "HIGHLIGHT")
    rowHl:SetPoint("TOPLEFT", -4, 2)
    rowHl:SetPoint("BOTTOMRIGHT", 4, -2)
    Theme.NativeHighlight(rowHl, 0.45)
    wrap.hl = rowHl
    if not tmpl then
        if box.SetNormalTexture then pcall(box.SetNormalTexture, box, Theme.Blizz.checkUp) end
        if box.SetPushedTexture then pcall(box.SetPushedTexture, box, Theme.Blizz.checkDown) end
        if box.SetCheckedTexture then pcall(box.SetCheckedTexture, box, Theme.Blizz.checkOn) end
        if box.SetHighlightTexture then pcall(box.SetHighlightTexture, box, Theme.Blizz.checkHi) end
    end
    local fs = C.Label(wrap, label or "", "label", Theme.Color.gold)
    fs:SetPoint("LEFT", box, "RIGHT", 4, 0)
    wrap.label = fs
    local function apply(on)
        box._on = on and true or false
        if box.SetChecked then pcall(box.SetChecked, box, box._on) end
    end
    apply(false)
    box:SetScript("OnClick", function(self)
        local on = true
        if self.GetChecked then
            local ok, v = pcall(self.GetChecked, self)
            if ok then on = v and true or false end
        else
            on = not self._on
            apply(on)
        end
        self._on = on and true or false
        if onChange then pcall(onChange, self._on) end
    end)
    wrap:SetScript("OnClick", function()
        local scr = box.GetScript and box:GetScript("OnClick")
        if box.GetChecked and box.SetChecked then
            local ok, v = pcall(box.GetChecked, box)
            pcall(box.SetChecked, box, not (ok and v))
        else
            box._on = not box._on
        end
        if scr then scr(box) end
    end)
    function wrap:SetChecked(on)
        apply(on)
    end
    function wrap:GetChecked()
        if box.GetChecked then
            local ok, v = pcall(box.GetChecked, box)
            if ok then return v and true or false end
        end
        return box._on
    end
    wrap.box = box
    return wrap
end

function C.Slider(parent, label, minV, maxV, step, onChange)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(320, 40)
    local fs = C.Label(wrap, label or "", "label", Theme.Color.gold)
    fs:SetPoint("TOPLEFT", 0, 0)
    wrap.label = fs
    local val = C.Label(wrap, "", "label", Theme.Color.white)
    val:SetPoint("TOPRIGHT", 0, 0)
    if val.SetJustifyH then val:SetJustifyH("RIGHT") end
    -- A simple homemade slider: gold track, jewel thumb. Avoids relying
    -- on OptionsSliderTemplate existing.
    -- 0.1.0-alpha.33: a raised gilt track and the frame's own faceted
    -- amethyst jewel as the thumb, instead of a flat blue square in a
    -- flat gold square.
    local track = wrap:CreateTexture(nil, "BACKGROUND")
    if track.SetTexture then pcall(track.SetTexture, track, Theme.Media("gold_divider")) end
    track:SetHeight(6)
    track:SetPoint("BOTTOMLEFT", 0, 9)
    track:SetPoint("BOTTOMRIGHT", 0, 9)
    local sheen = track
    local thumb = CreateFrame("Button", nil, wrap)
    thumb:SetSize(18, 22)
    local tj = thumb:CreateTexture(nil, "ARTWORK")
    if tj.SetTexture then pcall(tj.SetTexture, tj, Theme.Media("gem_bottom")) end
    if tj.SetTexCoord then pcall(tj.SetTexCoord, tj, 50 / 256, 82 / 256, 23 / 128, 63 / 128) end
    tj:SetAllPoints()
    local tr = thumb:CreateTexture(nil, "HIGHLIGHT")
    if tr.SetTexture then pcall(tr.SetTexture, tr, Theme.Icon("glow_soft")) end
    if tr.SetBlendMode then pcall(tr.SetBlendMode, tr, "ADD") end
    tr:SetPoint("TOPLEFT", -6, 6)
    tr:SetPoint("BOTTOMRIGHT", 6, -6)
    wrap._min, wrap._max, wrap._step = minV or 0, maxV or 1, step or 0.05
    wrap._value = minV or 0
    local function posFromValue(v)
        local t = wrap._max - wrap._min
        if t <= 0 then return 0 end
        return (v - wrap._min) / t
    end
    local function place(v, silent)
        wrap._value = v
        -- Show a percent for text-scale sliders (0.80–1.30); otherwise two decimals.
        local label
        if wrap._max <= 2 and wrap._min >= 0.5 then
            label = string.format("%d%%", math.floor(v * 100 + 0.5))
        else
            label = string.format("%.2f", v)
        end
        Theme.SetText(val, label, "label")
        local p = posFromValue(v)
        local tw = (track.GetWidth and track:GetWidth()) or (wrap.GetWidth and wrap:GetWidth()) or 320
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", track, "LEFT", p * tw, 0)
    end
    local function cursorX()
        if not GetCursorPosition then return nil end
        -- -- hotfix: secret-safe: a secret or failed cursor read means "unknown".
        local okc, cx = pcall(GetCursorPosition)
        cx = okc and GW.Compat.Num(cx) or nil
        if not cx then return nil end
        local scale = 1
        -- Prefer the track's own effective scale (equals UIParent when
        -- the window scale is pinned at 1).
        if track.GetEffectiveScale then
            scale = track:GetEffectiveScale() or 1
        elseif UIParent and UIParent.GetEffectiveScale then
            scale = UIParent:GetEffectiveScale() or 1
        end
        if not scale or scale == 0 then scale = 1 end
        return cx / scale
    end
    local function setFromX(x)
        if not x then return end
        local left = (track.GetLeft and track:GetLeft()) or (wrap.GetLeft and wrap:GetLeft())
        local w = (track.GetWidth and track:GetWidth()) or (wrap.GetWidth and wrap:GetWidth()) or 320
        if not left or not w or w <= 0 then return end
        local p = (x - left) / w
        if p < 0 then p = 0 end
        if p > 1 then p = 1 end
        local v = wrap._min + p * (wrap._max - wrap._min)
        if wrap._step and wrap._step > 0 then
            v = math.floor((v / wrap._step) + 0.5) * wrap._step
            v = math.floor((v * 1000) + 0.5) / 1000
        end
        if v < wrap._min then v = wrap._min end
        if v > wrap._max then v = wrap._max end
        if v == wrap._value then
            place(v)
            return
        end
        place(v)
        if onChange then pcall(onChange, v) end
    end
    -- A clickable hit frame over the track (textures do not receive
    -- mouse events on every client). Do not SetSize the track after
    -- stretching it with BOTTOMLEFT+BOTTOMRIGHT — that breaks GetWidth.
    local hit = CreateFrame("Button", nil, wrap)
    hit:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 10)
    hit:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 0, -10)
    if hit.EnableMouse then hit:EnableMouse(true) end
    if hit.RegisterForClicks then pcall(hit.RegisterForClicks, hit, "LeftButtonUp", "LeftButtonDown") end
    local function fromCursor()
        setFromX(cursorX())
    end
    hit:SetScript("OnMouseDown", fromCursor)
    wrap:EnableMouse(true)
    wrap:SetScript("OnMouseDown", fromCursor)
    thumb:RegisterForDrag("LeftButton")
    if thumb.EnableMouse then thumb:EnableMouse(true) end
    thumb:SetScript("OnDragStart", function(self)
        GW.Compat.GuardedOnUpdate(self, fromCursor, "noHide")
    end)
    thumb:SetScript("OnMouseDown", fromCursor)
    thumb:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        fromCursor()
    end)
    if wrap.EnableMouseWheel then wrap:EnableMouseWheel(true) end
    wrap:SetScript("OnMouseWheel", function(_, delta)
        local step = wrap._step or 0.05
        local v = (wrap._value or wrap._min) + (delta > 0 and step or -step)
        if v < wrap._min then v = wrap._min end
        if v > wrap._max then v = wrap._max end
        if wrap._step and wrap._step > 0 then
            v = math.floor((v / wrap._step) + 0.5) * wrap._step
            v = math.floor((v * 1000) + 0.5) / 1000
        end
        if v ~= wrap._value then
            place(v)
            if onChange then pcall(onChange, v) end
        end
    end)
    function wrap:SetValue(v)
        v = tonumber(v) or wrap._min
        if wrap._step and wrap._step > 0 then
            v = math.floor((v / wrap._step) + 0.5) * wrap._step
        end
        if v < wrap._min then v = wrap._min end
        if v > wrap._max then v = wrap._max end
        place(v)
    end
    function wrap:GetValue()
        return wrap._value
    end
    place(wrap._value)
    wrap.thumb, wrap.track, wrap.valLabel, wrap.hit = thumb, track, val, hit
    return wrap
end

-- Tab navigation is scoped to these edit boxes. No game key bindings
-- change, and fields hidden by the current editor state are skipped.
function C.ButtonRows(buttons,width,gap)
    local rows,current,used={},{},0
    gap=gap or 10
    for _,button in ipairs(buttons) do
        if button:IsShown() then
            local w=button:GetWidth()
            if #current>0 and used+gap+w>width then rows[#rows+1]=current;current={};used=0 end
            if #current>0 then used=used+gap end
            current[#current+1]=button;used=used+w
        end
    end
    if #current>0 then rows[#rows+1]=current end
    return rows
end

function C.EditBoxTabs(fields)
    for i, field in ipairs(fields) do
        local edit = field:GetEditBox()
        edit:SetScript("OnTabPressed", function()
            local step = IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
            for offset = 1, #fields do
                local nextField = fields[(i - 1 + offset * step) % #fields + 1]
                local input = nextField:GetEditBox()
                if nextField ~= field and nextField:IsVisible()
                    and (not input.IsEnabled or input:IsEnabled()) then
                    field:ClearFocus()
                    nextField:SetFocus()
                    return
                end
            end
            field:ClearFocus()
        end)
    end
end

function C.EditBox(parent, width, height, maxLetters)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(width or 280, height or 24)
    if GW.Lita and GW.Lita.PaintInput then
        GW.Lita.PaintInput(wrap)
    else
        local inset = wrap:CreateTexture(nil, "BACKGROUND")
        if inset.SetTexture then pcall(inset.SetTexture, inset, Theme.Media("input")) end
        inset:SetAllPoints()
    end
    -- Pure black behind the gold input rim.
    local fill = wrap:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-1))
    Theme.SetColorTexture(fill, Theme.Color.black, 1)
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)
    -- Clip multi-line text so it cannot paint outside the gold rim.
    if wrap.SetClipsChildren then pcall(wrap.SetClipsChildren, wrap, true) end
    local eb = CreateFrame("EditBox", nil, wrap)
    eb:SetPoint("TOPLEFT", 8, -3)
    eb:SetPoint("BOTTOMRIGHT", -8, 3)
    eb:SetAutoFocus(false)
    if eb.SetClipsChildren then pcall(eb.SetClipsChildren, eb, true) end
    if eb.SetJustifyV then pcall(eb.SetJustifyV, eb, "TOP") end
    if eb.SetJustifyH then pcall(eb.SetJustifyH, eb, "LEFT") end
    if eb.SetMaxLetters and maxLetters then pcall(eb.SetMaxLetters, eb, maxLetters) end
    -- Font first, then any SetText.
    if eb.SetFontObject and GameFontHighlight then
        pcall(eb.SetFontObject, eb, GameFontHighlight)
    end
    Theme.SafeSetFont(eb, Theme.FontFile.text, Theme.Style.body.size)
    if eb.SetTextColor then
        local r, g, b = Theme.Unpack(Theme.Color.white)
        pcall(eb.SetTextColor, eb, r, g, b)
    end
    eb:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    function wrap:SetText(t)
        if not Theme.FontHasFace(eb) then Theme.EnsureFont(eb, "body") end
        if eb.SetText then pcall(eb.SetText, eb, Theme.AsText(t)) end
    end
    function wrap:GetText()
        if eb.GetText then
            local ok, t = pcall(eb.GetText, eb)
            if ok then return t or "" end
        end
        return ""
    end
    function wrap:GetEditBox() return eb end
    function wrap:SetFocus() if eb.SetFocus then eb:SetFocus() end end
    function wrap:ClearFocus() if eb.ClearFocus then eb:ClearFocus() end end
    function wrap:HasFocus()
        if eb.HasFocus then
            local ok, v = pcall(eb.HasFocus, eb)
            if ok then return v and true or false end
        end
        return false
    end
    function wrap:SetMultiLine(on)
        if eb.SetMultiLine then pcall(eb.SetMultiLine, eb, on and true or false) end
        if not on or wrap._scroll then return end
        -- Scrollable multi-line: the text stays inside the gold rim
        -- instead of spilling past the box.
        local scroll = CreateFrame("ScrollFrame", nil, wrap)
        scroll:SetPoint("TOPLEFT", 8, -4)
        scroll:SetPoint("BOTTOMRIGHT", -18, 4)
        if scroll.SetClipsChildren then pcall(scroll.SetClipsChildren, scroll, true) end
        if eb.ClearAllPoints then eb:ClearAllPoints() end
        if eb.SetParent then pcall(eb.SetParent, eb, scroll) end
        local function fit()
            local sw = (scroll.GetWidth and scroll:GetWidth()) or ((wrap.GetWidth and wrap:GetWidth()) or 200) - 28
            if sw < 40 then sw = 40 end
            if eb.SetWidth then pcall(eb.SetWidth, eb, sw) end
            local text = ""
            if eb.GetText then
                local ok, tx = pcall(eb.GetText, eb)
                if ok then text = tx or "" end
            end
            local lines = 1
            local i
            for i = 1, #text do
                local ch = text:sub(i, i)
                if ch == "\n" or text:sub(i, i + 1) == "|n" then
                    lines = lines + 1
                end
            end
            local scale = 1
            if Theme.GetTextScale then scale = Theme.GetTextScale() end
            local lh = math.max(14, math.floor(16 * scale + 0.5))
            local sh = (scroll.GetHeight and scroll:GetHeight()) or 40
            -- Measure wrapped text with the same font and available width.
            -- Counting newlines alone makes a long paragraph unscrollable.
            if not wrap._measure then
                wrap._measure = Theme.CreateFontString(wrap, "ARTWORK", "body")
                if wrap._measure.Hide then wrap._measure:Hide() end
            end
            local measure = wrap._measure
            if measure.SetWidth then measure:SetWidth(sw) end
            if measure.SetWordWrap then measure:SetWordWrap(true) end
            if eb.GetFont and measure.SetFont then
                local ok, font, size, flags = pcall(eb.GetFont, eb)
                if ok and font then pcall(measure.SetFont, measure, font, size, flags) end
            end
            if measure.SetText then measure:SetText(text) end
            local rendered = 0
            if measure.GetStringHeight then
                local ok, value = pcall(measure.GetStringHeight, measure)
                if ok and type(value) == "number" then rendered = value end
            end
            local h = math.max(sh, lines * lh + 8, rendered + 8)
            if eb.SetHeight then pcall(eb.SetHeight, eb, h) end
            local maxOff = math.max(0, h - sh)
            local cur = (scroll.GetVerticalScroll and scroll:GetVerticalScroll()) or 0
            cur = math.max(0, math.min(maxOff, cur))
            if wrap._bar then
                wrap._bar:SetMinMaxValues(0, maxOff)
                wrap._bar:SetValue(cur)
            end
            if scroll.SetVerticalScroll then pcall(scroll.SetVerticalScroll, scroll, cur) end
        end
        if scroll.SetScrollChild then pcall(scroll.SetScrollChild, scroll, eb) end
        wrap._scroll = scroll
        wrap._fitEdit = fit
        local bar = CreateFrame("Slider", nil, wrap)
        bar:SetWidth(12)
        bar:SetPoint("TOPRIGHT", wrap, "TOPRIGHT", -3, -4)
        bar:SetPoint("BOTTOMRIGHT", wrap, "BOTTOMRIGHT", -3, 4)
        if bar.SetOrientation then bar:SetOrientation("VERTICAL") end
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        local btrack = bar:CreateTexture(nil, "BACKGROUND")
        if Theme.SetColorTexture then Theme.SetColorTexture(btrack, Theme.Color.goldDeep, 0.8) end
        btrack:SetAllPoints()
        local bthumb = bar:CreateTexture(nil, "ARTWORK")
        if Theme.SetColorTexture then Theme.SetColorTexture(bthumb, Theme.Color.gold, 1) end
        if bar.SetThumbTexture then pcall(bar.SetThumbTexture, bar, bthumb) end
        bar:SetScript("OnValueChanged", function(self, v)
            if scroll.SetVerticalScroll then pcall(scroll.SetVerticalScroll, scroll, v or 0) end
        end)
        wrap._bar = bar
        if scroll.EnableMouseWheel then scroll:EnableMouseWheel(true) end
        if eb.EnableMouseWheel then eb:EnableMouseWheel(true) end
        local function wheel(_, delta)
            local cur = (scroll.GetVerticalScroll and scroll:GetVerticalScroll()) or 0
            local ch = (eb.GetHeight and eb:GetHeight()) or 40
            local vh = (scroll.GetHeight and scroll:GetHeight()) or 40
            local maxOff = math.max(0, ch - vh)
            local v = cur - (delta * 18)
            if v < 0 then v = 0 end
            if v > maxOff then v = maxOff end
            if scroll.SetVerticalScroll then pcall(scroll.SetVerticalScroll, scroll, v) end
            if bar.SetValue then bar:SetValue(v) end
        end
        scroll:SetScript("OnMouseWheel", wheel)
        eb:SetScript("OnMouseWheel", wheel)
        scroll:SetScript("OnSizeChanged", fit)
        local prevTC = wrap.SetText
        function wrap:SetText(tx)
            if prevTC then prevTC(self, tx) end
            if wrap._fitEdit then wrap._fitEdit() end
        end
        -- Grow when the player types.
        if eb.GetScript and eb.SetScript then
            local prev = eb:GetScript("OnTextChanged")
            eb:SetScript("OnTextChanged", function(self, ...)
                if prev then pcall(prev, self, ...) end
                if wrap._fitEdit then wrap._fitEdit() end
            end)
        end
        if wrap._fitEdit then wrap._fitEdit() end
    end
    function wrap:SetScript(ev, fn)
        eb:SetScript(ev, fn)
    end
    wrap.edit = eb
    -- Editors share a parent, so creation order supplies a predictable
    -- default Tab/Shift+Tab path. Explicit editor groups may override it.
    parent._ggEditFields = parent._ggEditFields or {}
    parent._ggEditFields[#parent._ggEditFields + 1] = wrap
    C.EditBoxTabs(parent._ggEditFields)
    local focus = CreateFrame("Frame", nil, wrap)
    focus:SetAllPoints()
    if focus.EnableMouse then focus:EnableMouse(false) end
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local edge = focus:CreateTexture(nil, "OVERLAY")
        Theme.SetColorTexture(edge, Theme.Color.goldBright, 1)
        if side == "TOP" or side == "BOTTOM" then
            edge:SetPoint(side .. "LEFT"); edge:SetPoint(side .. "RIGHT"); edge:SetHeight(2)
        else
            edge:SetPoint("TOP" .. side); edge:SetPoint("BOTTOM" .. side); edge:SetWidth(2)
        end
    end
    focus:Hide()
    wrap.focusRing = focus
    if eb.HookScript then
        eb:HookScript("OnEditFocusGained", function()
            focus:Show()
            -- Scroll an ancestor viewport without moving the game camera.
            local parentFrame = wrap.GetParent and wrap:GetParent()
            for _ = 1, 10 do
                if not parentFrame then break end
                if parentFrame.GetScrollChild and parentFrame.GetVerticalScroll
                    and parentFrame.SetVerticalScroll and parentFrame.GetHeight then
                    local top, bottom = wrap:GetTop(), wrap:GetBottom()
                    local viewTop, viewBottom = parentFrame:GetTop(), parentFrame:GetBottom()
                    if top and bottom and viewTop and viewBottom then
                        local current = parentFrame:GetVerticalScroll() or 0
                        local value = current
                        if top > viewTop - 8 then value = current - (top - viewTop) - 8
                        elseif bottom < viewBottom + 8 then value = current + viewBottom - bottom + 8 end
                        local range = parentFrame.GetVerticalScrollRange and parentFrame:GetVerticalScrollRange()
                        value = math.max(0, range and math.min(value, range) or value)
                        parentFrame:SetVerticalScroll(value)
                    end
                    break
                end
                parentFrame = parentFrame.GetParent and parentFrame:GetParent()
            end
        end)
        eb:HookScript("OnEditFocusLost", function() focus:Hide() end)
        eb:HookScript("OnHide", function(self) self:ClearFocus(); focus:Hide() end)
    end
    return wrap
end

function C.NavButton(parent, label, comingSoon, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(Theme.Size.navWidth - 24, 28)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    Theme.SetColorTexture(bg, Theme.Color.sapphire, 0)
    bg:SetAllPoints()
    b.bg = bg
    local bar = b:CreateTexture(nil, "ARTWORK")
    Theme.SetColorTexture(bar, Theme.Color.gold, 1)
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", 0, 0)
    setShown(bar, false)
    b.bar = bar
    local fs = Theme.CreateFontString(b, "OVERLAY", "nav")
    Theme.SetText(fs, label, "nav")
    Theme.SetTextColor(fs, Theme.Color.gold)
    fs:SetPoint("LEFT", 12, 1)
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    b.label = fs
    if comingSoon then
        local tag = Theme.CreateFontString(b, "OVERLAY", "small")
        Theme.SetText(tag, L.COMING_SOON, "small")
        Theme.SetTextColor(tag, Theme.Color.gold)
        tag:SetPoint("RIGHT", -8, 0)
        b.tag = tag
    end
    -- 0.1.0-alpha.33: native quest-title glow on hover and when
    -- selected, and a raised gilt rule under the active tab — no
    -- flat sapphire wash.
    Theme.NativeHighlight(b.bg, 0.80)
    setShown(b.bg, false)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    Theme.NativeHighlight(hl, 0.55)
    b.hl = hl
    local rule = Theme.GiltRule(b, 4, "ARTWORK", 2)
    rule:SetPoint("BOTTOMLEFT", 6, 1)
    rule:SetPoint("BOTTOMRIGHT", -6, 1)
    setShown(rule, false)
    b.rule = rule
    setShown(bar, false)
    b:SetScript("OnClick", function(self)
        if onClick then pcall(onClick, self) end
    end)
    function b:SetSelected(on)
        self._selected = on and true or false
        setShown(self.bar, false)
        setShown(self.bg, on)
        setShown(self.rule, on)
        Theme.SetTextColor(self.label, on and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.gold)
    end
    return b
end

-- Virtualized row list. render(rowFrame, data, index) fills a pooled row.
function C.VirtualList(parent, width, height, rowHeight, render, onSelect, unframed)
    rowHeight = rowHeight or Theme.Size.rowHeight
    local topInset = unframed and 2 or 10
    local verticalPadding = unframed and 2 * topInset or 8
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    -- A recessed tray (PaintWell), not a second gold lip: the rows
    -- or activity cards inside are the rich panels. Stacking two
    -- gold frames is what made this look like boxes in boxes.
    if not unframed then
        if GW.Lita and GW.Lita.PaintWell then
            GW.Lita.PaintWell(frame)
        elseif GW.Lita and GW.Lita.Inset then
            local inset = GW.Lita.Inset(frame, 0.45)
            inset:SetAllPoints(frame)
        else
            Theme.ApplyInset(frame)
        end
    end

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    -- 8px well rim; leave a 2px breath so rows never sit on the edge.
    scroll:SetPoint("TOPLEFT", unframed and 0 or 10, -topInset)
    scroll:SetPoint("BOTTOMRIGHT", -22, topInset)

    -- A tall virtual content whose height we set; we do not create one
    -- child per row. Rows are pooled and repositioned.
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width - 28, height)
    scroll:SetScrollChild(content)

    local slider = CreateFrame("Slider", nil, frame)
    slider:SetWidth(14)
    -- Sit inside the well rim, not on the edge.
    slider:SetPoint("TOPRIGHT", -6, -topInset)
    slider:SetPoint("BOTTOMRIGHT", -6, topInset)
    slider:SetOrientation("VERTICAL")
    slider:SetMinMaxValues(0, 1)
    slider:SetValueStep(rowHeight)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    if track.SetTexture then pcall(track.SetTexture, track, Theme.Media("sb_track")) end
    track:SetAllPoints()
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    if thumb.SetTexture then pcall(thumb.SetTexture, thumb, Theme.Media("sb_thumb")) end
    if slider.SetThumbTexture then pcall(slider.SetThumbTexture, slider, thumb) end
    slider:SetValue(0)

    local pool, data = {}, {}
    local selectedIndex = nil
    local visible = math.max(1, math.floor((height - 8) / rowHeight) + 2)

    local function makeRow(i)
        local row = CreateFrame("Button", nil, content)
        row:SetSize(width - 32, rowHeight)
        -- 0.1.0-alpha.33: no flat sapphire wash. A selected row is the
        -- game's quest-title glow (gold) between two raised gilt rules;
        -- hover is the same glow, softer, on the HIGHLIGHT layer.
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        row.bg = bg
        Theme.NativeHighlight(bg, 0.80)
        setShown(bg, false)
        row.selTop = Theme.GiltRule(row, 4, "ARTWORK", 1)
        row.selTop:SetPoint("TOPLEFT", 4, 2)
        row.selTop:SetPoint("TOPRIGHT", -4, 2)
        row.selBot = Theme.GiltRule(row, 4, "ARTWORK", 1)
        row.selBot:SetPoint("BOTTOMLEFT", 4, -2)
        row.selBot:SetPoint("BOTTOMRIGHT", -4, -2)
        setShown(row.selTop, false)
        setShown(row.selBot, false)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        Theme.NativeHighlight(hl, 0.55)
        row.hl = hl
        function row:SetRowSelected(on)
            setShown(self.bg, on)
            setShown(self.selTop, on)
            setShown(self.selBot, on)
        end
        row:SetScript("OnClick", function(self)
            selectedIndex = self._index
            if onSelect then pcall(onSelect, self._data, self._index) end
            frame:Refresh()
        end)
        return row
    end

    local i
    for i = 1, visible do
        pool[i] = makeRow(i)
    end

    local function offset()
        return slider:GetValue() or 0
    end

    function frame:Refresh()
        local n = #data
        local viewport = height - verticalPadding
        local maxOff = math.max(0, n * rowHeight - viewport)
        slider:SetMinMaxValues(0, maxOff)
        setShown(slider, maxOff > 0)
        content:SetHeight(math.max(viewport, n * rowHeight))
        local off = offset()
        local first = math.floor(off / rowHeight) + 1
        local r
        for r = 1, #pool do
            local idx = first + r - 1
            local row = pool[r]
            if idx >= 1 and idx <= n then
                row._index = idx
                row._data = data[idx]
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 2, -((idx - 1) * rowHeight))
                setShown(row, true)
                row:SetRowSelected(idx == selectedIndex)
                if render then
                    local ok, err = pcall(render, row, data[idx], idx, idx == selectedIndex)
                    if not ok and GW.NoteError then GW.NoteError("row", err) end
                end
            else
                row._index, row._data = nil, nil
                setShown(row, false)
            end
        end
    end

    function frame:SetData(list)
        data = list or {}
        -- Keep selection if it still exists.
        if selectedIndex and selectedIndex > #data then selectedIndex = nil end
        self:Refresh()
    end

    function frame:GetSelected()
        if selectedIndex then return data[selectedIndex], selectedIndex end
        return nil
    end

    function frame:SetSelected(index)
        selectedIndex = index
        self:Refresh()
        if selectedIndex and data[selectedIndex] and onSelect then
            pcall(onSelect, data[selectedIndex], selectedIndex)
        end
    end

    function frame:ClearSelection()
        selectedIndex = nil
        self:Refresh()
    end

    slider:SetScript("OnValueChanged", function()
        -- ScrollFrame vertical scroll follows the slider.
        if scroll.SetVerticalScroll then
            pcall(scroll.SetVerticalScroll, scroll, slider:GetValue() or 0)
        end
        frame:Refresh()
    end)
    if frame.EnableMouseWheel then frame:EnableMouseWheel(true) end
    frame:SetScript("OnMouseWheel", function(_, delta)
        local v = (slider:GetValue() or 0) - delta * rowHeight * 3
        slider:SetValue(v)
    end)
    function frame:GetRowWidth()
        return (width or 100) - 32
    end

    function frame:EachRow(fn)
        if not fn then return end
        local r
        for r = 1, #pool do
            fn(pool[r], r)
        end
    end

    function frame:SetRowHeight(h)
        h = tonumber(h)
        if not h or h < 12 then return end
        if h == rowHeight then return end
        rowHeight = h
        if slider.SetValueStep then slider:SetValueStep(rowHeight) end
        local vis = math.max(1, math.floor(((height or 80) - 8) / rowHeight) + 2)
        while #pool < vis do
            pool[#pool + 1] = makeRow(#pool + 1)
        end
        local r
        for r = 1, #pool do
            if pool[r].SetHeight then pool[r]:SetHeight(rowHeight) end
        end
        visible = vis
        self:Refresh()
    end

    function frame:SetInnerSize(w, h)
        w = tonumber(w) or width
        h = tonumber(h) or height
        width, height = w, h
        if self.SetSize then self:SetSize(w, h) end
        if content.SetSize then content:SetSize(math.max(40, w - 28), h) end
        local vis = math.max(1, math.floor((h - 8) / rowHeight) + 2)
        while #pool < vis do
            pool[#pool + 1] = makeRow(#pool + 1)
        end
        visible = vis
        local r
        for r = 1, #pool do
            if pool[r].SetSize then pool[r]:SetSize(math.max(40, w - 32), rowHeight) end
        end
        self:Refresh()
    end

    frame.slider = slider
    frame.scroll = scroll
    return frame
end

-- A designed empty state: gold section title, a thin gold rule, and
-- a wrapped white body, centred. Replaces a lone floating label that
-- read as a broken page.
function C.EmptyState(parent, title, body, framed)
    -- 0.1.0-alpha.33: framed = a recessed native well behind the
    -- message, with the title block centred in it, so an empty page
    -- reads as a tray waiting to be filled rather than a bare black
    -- web page with a line of text at the top.
    local well
    if framed and GW.Lita and GW.Lita.Well then
        well = GW.Lita.Well(parent)
    end
    local f = CreateFrame("Frame", nil, parent)
    if well then
        well:SetAllPoints(f)
        if f.SetFrameLevel and well.GetFrameLevel then
            pcall(f.SetFrameLevel, f, (well:GetFrameLevel() or 1) + 3)
        end
        f.well = well
        f:SetScript("OnShow", function() if well.Show then well:Show() end end)
        f:SetScript("OnHide", function() if well.Hide then well:Hide() end end)
        local glow = f:CreateTexture(nil, "BACKGROUND")
        if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Icon("glow_soft")) end
        if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
        glow:SetSize(360, 120)
        glow:SetPoint("CENTER", f, "CENTER", 0, 10)
        if glow.SetAlpha then glow:SetAlpha(0.35) end
        f.glow = glow
    end
    local ttl = C.Label(f, title or "", "section", Theme.Color.gold)
    if well then
        ttl:SetPoint("BOTTOM", f, "CENTER", 0, 22)
    else
        ttl:SetPoint("TOP", 0, 0)
    end
    if ttl.SetJustifyH then ttl:SetJustifyH("CENTER") end
    if ttl.SetWordWrap then ttl:SetWordWrap(false) end
    f.title = ttl
    local rule
    if GW.Lita and GW.Lita.GoldDivider then
        rule = GW.Lita.GoldDivider(f, 6)
    else
        rule = f:CreateTexture(nil, "ARTWORK")
        if Theme.SetColorTexture then
            Theme.SetColorTexture(rule, Theme.Color.gold, 0.9)
        end
        rule:SetHeight(6)
    end
    rule:SetPoint("TOP", ttl, "BOTTOM", 0, -6)
    rule:SetWidth(200)
    f.rule = rule
    local msg = C.Label(f, body or "", "body", Theme.Color.white)
    msg:SetPoint("TOP", rule, "BOTTOM", 0, -10)
    msg:SetPoint("LEFT", f, "LEFT", 24, 0)
    msg:SetPoint("RIGHT", f, "RIGHT", -24, 0)
    if msg.SetWordWrap then msg:SetWordWrap(true) end
    if msg.SetJustifyH then msg:SetJustifyH("CENTER") end
    if msg.SetJustifyV then msg:SetJustifyV("TOP") end
    f.body = msg
    function f:SetMessage(titleText, bodyText)
        if self.title then
            Theme.SetText(self.title, titleText or "", "section")
            Theme.SetTextColor(self.title, Theme.Color.gold)
        end
        if self.body then
            Theme.SetText(self.body, bodyText or "", "body")
            Theme.SetTextColor(self.body, Theme.Color.white)
        end
    end
    return f
end

function C.ComingSoon(parent, body)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetAllPoints()
    local title
    if GW.Lita and GW.Lita.SectionBar then
        title = GW.Lita.SectionBar(wrap, L.COMING_SOON or "Coming soon", 836, 30)
    else
        title = C.Label(wrap, L.COMING_SOON, "section", Theme.Color.gold)
    end
    title:SetPoint("TOPLEFT", 4, -4)
    title:SetPoint("TOPRIGHT", -4, -4)
    title:SetHeight(30)
    local well = C.Inset(wrap)
    well:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    well:SetPoint("BOTTOMRIGHT", wrap, "BOTTOMRIGHT", -4, 4)
    local text = C.Label(well, body or L.COMING_SOON_BODY, "body", Theme.Color.white)
    text:SetPoint("TOPLEFT", 24, -24)
    text:SetPoint("TOPRIGHT", -24, -24)
    if text.SetJustifyH then text:SetJustifyH("LEFT") end
    if text.SetWordWrap then text:SetWordWrap(true) end
    if text.SetNonSpaceWrap then pcall(text.SetNonSpaceWrap, text, true) end
    if text.SetHeight then text:SetHeight(80) end
    wrap._body = text
    wrap._title = title
    return wrap
end


-- LITA-styled tooltip that behaves like GameTooltip: owner, show on
-- enter, hide on leave. Black fill, gold rim, white text — never grey.
local tipFrame
local function ensureTip()
    if tipFrame then return tipFrame end
    if not CreateFrame then return nil end
    local f = CreateFrame("Frame", "GuildWaystationTooltip", UIParent)
    f:SetFrameStrata("TOOLTIP")
    if f.SetFrameLevel then pcall(f.SetFrameLevel, f, 120) end
    f:SetWidth(280)
    f:SetHeight(52)
    -- Our gold inset, #000000 and dark stone — not a plum plate, not
    -- a parchment GameTooltip, and not MetallicChrome (those fought
    -- the trim and left the text short of room).
    if Theme.ApplyInset then Theme.ApplyInset(f) end
    f.text = Theme.CreateFontString(f, "OVERLAY", "help")
    Theme.SetText(f.text, "", "help")
    Theme.SetTextColor(f.text, Theme.Color.white)
    f.text:SetPoint("TOPLEFT", 14, -14)
    f.text:SetPoint("BOTTOMRIGHT", -14, 14)
    if f.text.SetJustifyH then f.text:SetJustifyH("LEFT") end
    if f.text.SetJustifyV then f.text:SetJustifyV("TOP") end
    if f.text.SetWordWrap then f.text:SetWordWrap(true) end
    f:Hide()
    tipFrame = f
    return f
end

local function tipHeight(tip, msg)
    -- Measure the wrapped string; fall back to a conservative wrap
    -- so a long tip is never clipped and a short one is never a
    -- tall empty box.
    local pad = 28
    local inner = 280 - pad
    if tip.text.SetWidth then pcall(tip.text.SetWidth, tip.text, inner) end
    local th
    if tip.text.GetStringHeight then
        local ok, h = pcall(tip.text.GetStringHeight, tip.text)
        if ok and type(h) == "number" and h > 0 then th = h end
    end
    if not th then
        local cols = 42
        local lines = 1
        if type(msg) == "string" and #msg > 0 then
            lines = math.floor((#msg + cols - 1) / cols)
            if lines < 1 then lines = 1 end
            if lines > 6 then lines = 6 end
        end
        th = lines * 14
    end
    local h = math.floor(th + pad + 0.5)
    if h < 48 then h = 48 end
    if h > 140 then h = 140 end
    return h
end

function C.SetTooltip(frame, text)
    if not frame or not frame.SetScript then return end
    frame._gwTip = text
    frame:SetScript("OnEnter", function(self)
        local msg = self._gwTip
        if type(msg) ~= "string" or msg == "" then return end
        local tip = ensureTip()
        if not tip then return end
        Theme.SetText(tip.text, msg, "help")
        Theme.SetTextColor(tip.text, Theme.Color.white)
        tip:SetHeight(tipHeight(tip, msg))
        tip:ClearAllPoints()
        tip:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, 8)
        -- If the tip would run off the top of the parent window,
        -- drop it under the widget instead.
        tip:Show()
        if tip.Raise then pcall(tip.Raise, tip) end
    end)
    frame:SetScript("OnLeave", function()
        if tipFrame and tipFrame.Hide then tipFrame:Hide() end
    end)
end

-- Gold-framed dropdown. Options is a list of { id =, label = }.
function C.Dropdown(parent, width, getOptions, onSelect)
    width = width or 130
    local btn = C.Button(parent, "", width, 24, function(self)
        if self._open then
            self:Close()
        else
            self:Open()
        end
    end)
    btn._id = nil
    btn._open = false

    local menu = CreateFrame("Frame", nil, parent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetWidth(width)
    menu:Hide()
    Theme.PanelFill(menu)
    Theme.ApplyMetallicChrome(menu, 80)
    btn.menu = menu
    local rows = {}

    local function close()
        btn._open = false
        if menu.Hide then menu:Hide() end
    end
    btn.Close = close

    function btn:SetSelected(id, label)
        self._id = id
        self:SetLabel(label or tostring(id or ""))
    end

    function btn:GetSelected()
        return self._id
    end

    function btn:Open()
        local opts = {}
        if type(getOptions) == "function" then
            local ok, v = pcall(getOptions)
            if ok and type(v) == "table" then opts = v end
        elseif type(getOptions) == "table" then
            opts = getOptions
        end
        -- Addon-owned menu only. Never open a native game dropdown.
        local i
        for i = 1, #rows do
            if rows[i].Hide then rows[i]:Hide() end
        end
        local y, h = -4, 22
        for i = 1, #opts do
            local opt = opts[i]
            local row = rows[i]
            if not row then
                row = C.Button(menu, "", width - 8, h, function(r)
                    btn:SetSelected(r._optId, r._optLabel)
                    close()
                    if onSelect then pcall(onSelect, r._optId, r._optLabel) end
                end)
                rows[i] = row
            end
            row._optId, row._optLabel = opt.id, opt.label or tostring(opt.id)
            row:SetLabel(row._optLabel)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 4, y)
            if row.Show then row:Show() end
            y = y - (h + 2)
        end
        menu:SetHeight(math.max(28, 8 + #opts * (h + 2)))
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
        menu:Show()
        if menu.Raise then pcall(menu.Raise, menu) end
        btn._open = true
    end

    return btn
end

-- A StaticPopup-style confirm: modal, two buttons, Escape cancels.
-- LITA chrome (black, metallic gold, white text) so it belongs with
-- the rest of the addon rather than a grey Blizzard dialog.
local confirm
local function ensureConfirm()
    if confirm then return confirm end
    if not CreateFrame then return nil end
    local f = CreateFrame("Frame", "GuildWaystationConfirm", UIParent)
    -- Above Guild Gate's own overlays (roster, detail, editor).
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetFrameLevel then f:SetFrameLevel(150) end
    if f.SetToplevel then f:SetToplevel(true) end
    f:SetSize(420, 180)
    f:SetPoint("CENTER")
    Theme.PanelFill(f)
    Theme.ApplyMetallicChrome(f, 180)
    if Theme.Decorate then
        -- A light gold rail is enough; no crest, so the question stays clear.
    end
    f.title = C.Label(f, "", "section", Theme.Color.gold)
    f.title:SetPoint("TOPLEFT", 20, -18)
    f.title:SetPoint("TOPRIGHT", -20, -18)
    if f.title.SetJustifyH then f.title:SetJustifyH("CENTER") end
    f.body = C.Label(f, "", "body", Theme.Color.white)
    f.body:SetPoint("TOPLEFT", 24, -52)
    f.body:SetPoint("TOPRIGHT", -24, -52)
    if f.body.SetWordWrap then f.body:SetWordWrap(true) end
    if f.body.SetJustifyH then f.body:SetJustifyH("CENTER") end
    f.yes = C.Button(f, L.CONFIRM_YES or "Yes", 130, 28, function()
        local cb = f._onAccept
        f:Hide()
        if cb then pcall(cb) end
    end)
    f.yes:SetPoint("BOTTOMLEFT", 40, 20)
    f.no = C.Button(f, L.CONFIRM_NO or "No", 130, 28, function()
        local cb = f._onCancel
        f:Hide()
        if cb then pcall(cb) end
    end)
    f.no:SetPoint("BOTTOMRIGHT", -40, 20)
    f.alternative = C.Button(f, "", 130, 28, function()
        local cb = f._onAlternative
        f:Hide()
        if cb then pcall(cb) end
    end, "crimson")
    f.alternative:SetPoint("BOTTOM", 0, 20)
    f.alternative:Hide()
    if f.SetScript then
        f:SetScript("OnKeyDown", function(self, key)
            if key == "ESCAPE" then
                self:Hide()
                if self._onCancel then pcall(self._onCancel) end
            end
        end)
        if f.SetPropagateKeyboardInput then
            -- only consume ESCAPE
        end
    end
    f:Hide()
    confirm = f
    return f
end

function C.Confirm(title, body, acceptLabel, cancelLabel, onAccept, onCancel, alternative)
    local f = ensureConfirm()
    if not f then
        -- If we cannot build a dialog, do not run the action.
        return false
    end
    f.yes:SetLabel(acceptLabel or L.CONFIRM_YES or "Yes")
    f.no:SetLabel(cancelLabel or L.CONFIRM_NO or "No")
    f._onAccept = onAccept
    f._onCancel = onCancel
    f._onAlternative = alternative and alternative.action
    if alternative then f.alternative:SetLabel(alternative.label) end
    C.SetShown(f.alternative, alternative ~= nil)
    local buttonsWidth=f.yes:GetWidth()+f.no:GetWidth()+(alternative and f.alternative:GetWidth()+10 or 0)+90
    local width = math.max(alternative and 580 or 500, buttonsWidth)
    f:SetWidth(width)
    f.body:SetWidth(width - 48)
    Theme.SetText(f.title, title or "", "section")
    Theme.SetText(f.body, body or "", "body")
    f.alternative:ClearAllPoints()
    f.alternative:SetPoint("LEFT",f.yes,"RIGHT",10,0)
    local bodyHeight = f.body.GetStringHeight and f.body:GetStringHeight() or 60
    f:SetHeight(math.max(180, bodyHeight + 120))
    if f.SetScale and UIParent and UIParent.GetWidth and UIParent.GetHeight then
        f:SetScale(math.min(1, (UIParent:GetWidth()-20)/width, (UIParent:GetHeight()-20)/f:GetHeight()))
    end
    f:Show()
    if f.Raise then pcall(f.Raise, f) end
    return true
end


-- Activity card. The thumbnail is chosen from the activity's type
-- (openworld, dungeon, social) via Theme.ActivityThumb. Callers pass
-- real activity data; this component never invents a title or a type.
function C.ActivityCard(parent, width, height)
    -- Horizontal picture card: painted thumb on the left, gold title,
    -- type and time lines, purple Sign Up + count on the right.
    width = tonumber(width) or 662
    height = tonumber(height) or 100
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width, height)
    if Theme.ApplyInset then Theme.ApplyInset(f) end

    local thumbW = 128
    -- Picture well, not a second gold inset — one rich card, one
    -- recessed slot for the painting.
    local art
    if GW.Lita and GW.Lita.Well then
        art = GW.Lita.Well(f)
    else
        art = C.Inset(f)
    end
    art:SetPoint("TOPLEFT", 16, -16)
    art:SetPoint("BOTTOMLEFT", 16, 16)
    art:SetWidth(thumbW)
    local thumb = art:CreateTexture(nil, "ARTWORK")
    thumb:SetPoint("TOPLEFT", 3, -3)
    thumb:SetPoint("BOTTOMRIGHT", -3, 3)
    f.thumb = thumb
    f.art = art

    local title = C.Label(f, "", "section", Theme.Color.gold)
    title:SetPoint("TOPLEFT", art, "TOPRIGHT", 14, -4)
    title:SetPoint("TOPRIGHT", f, "TOPRIGHT", -130, -18)
    if title.SetWordWrap then title:SetWordWrap(false) end
    if title.SetHeight then title:SetHeight(20) end
    f.title = title

    -- Hover the title for the activity's note (spoilers masked).
    local titleHit = CreateFrame("Frame", nil, f)
    titleHit:SetPoint("TOPLEFT", title, "TOPLEFT", 0, 0)
    titleHit:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT", 0, -20)
    if titleHit.EnableMouse then titleHit:EnableMouse(true) end
    titleHit:SetScript("OnEnter", function(self)
        local t = f._tipText
        if not t or t == "" or not GameTooltip then return end
        if GameTooltip.SetOwner then pcall(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_TOP") end
        pcall(GameTooltip.SetText, GameTooltip, t, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    titleHit:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    f.titleHit = titleHit

    local meta = C.Label(f, "", "help", Theme.Color.gold)
    meta:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    meta:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", 0, -4)
    if meta.SetWordWrap then meta:SetWordWrap(false) end
    if meta.SetHeight then meta:SetHeight(16) end
    f.meta = meta

    local whenFS = C.Label(f, "", "body", Theme.Color.white)
    whenFS:SetPoint("TOPLEFT", meta, "BOTTOMLEFT", 0, -2)
    whenFS:SetPoint("TOPRIGHT", meta, "BOTTOMRIGHT", 0, -2)
    if whenFS.SetWordWrap then whenFS:SetWordWrap(false) end
    if whenFS.SetHeight then whenFS:SetHeight(16) end
    f.when = whenFS
    f.blurb = whenFS -- alias for older callers

    local signupsFS = C.Label(f, "", "help", Theme.Color.white)
    signupsFS:SetPoint("TOPLEFT", whenFS, "BOTTOMLEFT", 0, -2)
    signupsFS:SetPoint("TOPRIGHT", whenFS, "BOTTOMRIGHT", 0, -2)
    if signupsFS.SetWordWrap then signupsFS:SetWordWrap(true) end
    if signupsFS.SetHeight then signupsFS:SetHeight(28) end
    f.signups = signupsFS

    local signup = C.SignUpButton(f, function()
        if f._onSignUp then pcall(f._onSignUp, f._act) end
    end)
    signup:SetSize(96, 26)
    signup:SetPoint("RIGHT", f, "RIGHT", -16, 8)
    f.signup = signup

    local roleBtn = C.Button(f, (GW.L and GW.L.ROLE) or "Role", 56, 20, function()
        if f._onRole then pcall(f._onRole, f._act) end
    end)
    roleBtn:SetPoint("RIGHT", signup, "LEFT", -8, 0)
    f.roleBtn = roleBtn

    local count = C.Label(f, "", "help", Theme.Color.gold)
    count:SetPoint("TOP", signup, "BOTTOM", 0, -4)
    if count.SetJustifyH then count:SetJustifyH("CENTER") end
    if count.SetWidth then count:SetWidth(96) end
    f.count = count
    C.SetShown(signup, false)
    C.SetShown(count, false)
    C.SetShown(roleBtn, false)

    function f:SetActivity(act)
        act = act or {}
        self._act = act
        local path = Theme.ActivityThumb and Theme.ActivityThumb(act.type or act.kind or act.template)
        if self.thumb and self.thumb.SetTexture and path then
            pcall(self.thumb.SetTexture, self.thumb, path)
        end
        local name = act.title or act.name or ""
        if type(name) ~= "string" then name = "" end
        local shown = (GW.Story and GW.Story.Show) and GW.Story.Show(name) or name
        Theme.SetText(self.title, shown, "section")
        -- The activity's note (description) is on hover, spoilers masked.
        self._tipText = nil
        local desc = act.description
        if type(desc) == "string" and desc ~= "" and GW.Story and GW.Story.Show then
            self._tipText = GW.Story.Show(desc)
        end
        Theme.SetTextColor(self.title, Theme.Color.gold)
        local kind = act.kindLabel or act.kind or act.type or ""
        if type(kind) ~= "string" then kind = "" end
        Theme.SetText(self.meta, kind, "help")
        Theme.SetTextColor(self.meta, Theme.Color.gold)
        local when = act.whenLocal or act.when or act.time or ""
        if type(when) ~= "string" then when = "" end
        local where = act.where or ""
        if type(where) == "string" and where ~= "" then
            if when ~= "" then
                when = when .. "  ·  " .. where
            else
                when = where
            end
        end
        Theme.SetText(self.when, when, "body")
        local L = GW.L or {}
        local list = ""
        if GW.Data and GW.Data.Activities and GW.Data.Activities.FormatSignupList then
            list = GW.Data.Activities.FormatSignupList(act, 6) or ""
        end
        if self.signups then
            if list ~= "" then
                Theme.SetText(self.signups, (L.ACT_SIGNED or "Signed up:") .. " " .. list, "help")
            else
                Theme.SetText(self.signups, "", "help")
            end
        end
        local n = act.signed
        if n == nil and GW.Data and GW.Data.Activities and GW.Data.Activities.SignedCount then
            n = GW.Data.Activities.SignedCount(act)
        end
        local maxn = tonumber(act.capacity) or 0
        local hasCount = false
        local going, waiting = n, 0
        if act.id and GW.Data and GW.Data.Activities and GW.Data.Activities.Seats then
            local seats = GW.Data.Activities.Seats(act)
            going, waiting = #seats.going, #seats.waitlist
        end
        if n ~= nil then
            if maxn > 0 then
                Theme.SetText(self.count, tostring(going) .. "/" .. tostring(maxn)
                    .. (waiting > 0 and (" +" .. waiting) or ""), "help")
                hasCount = true
            elseif n > 0 then
                Theme.SetText(self.count, string.format(L.ACT_SIGNED_N or "%d signed", n), "help")
                hasCount = true
            else
                Theme.SetText(self.count, "", "help")
            end
        else
            Theme.SetText(self.count, "", "help")
        end
        local has = name ~= ""
        C.SetShown(self.signup, has)
        C.SetShown(self.count, has and hasCount)
        C.SetShown(self.thumb, true)
        C.SetShown(self, has)
        local cancelled = act.state == "cancelled"
        local signed = act.signedByMe
        if self.roleBtn then
            local showRole = has and signed and not cancelled and not act.completedAt
                and (not act.approvalRequired or GW.Data.Activities.SamePlayer(act.author, GW.Compat.GetPlayerName()))
            C.SetShown(self.roleBtn, showRole)
            if showRole and self.roleBtn.SetLabel then
                local r = ""
                if GW.Data and GW.Data.Activities and GW.Data.Activities.GetRole then
                    r = GW.Data.Activities.GetRole(act) or ""
                end
                if r ~= "" and GW.Data.Activities.RoleLabel then
                    self.roleBtn:SetLabel(GW.Data.Activities.RoleLabel(r))
                else
                    self.roleBtn:SetLabel(L.ROLE or "Role")
                end
            end
        end
        if has and self.signup and self.signup.SetLabel then
            if cancelled then
                self.signup:SetLabel(L.ACT_CANCELLED_SHORT or "Cancelled")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(false) end
            elseif act.completedAt then
                self.signup:SetLabel(L.ACT_COMPLETED_SHORT or "Completed")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(false) end
            elseif act.approvalRequired then
                local label = L.ACT_DETAILS or "Details"
                if act.myApproval == "pending" then label = L.ACT_REQUEST_PENDING or "Request pending" end
                if act.myApproval == "withdrawing" then label = L.ACT_WITHDRAWAL_PENDING or "Withdrawal queued" end
                self.signup:SetLabel(label)
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(true) end
            elseif signed and act.author and GW.Data.Activities.SamePlayer(act.author, GW.Compat.GetPlayerName()) then
                -- The organizer stays on the list (they cancel instead).
                self.signup:SetLabel(L.SIGNUP_CHANGE_SHORT or "Change")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(true) end
            elseif signed then
                self.signup:SetLabel(L.WITHDRAW or "Withdraw")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(true) end
            elseif act.state == "full" then
                -- 0.1.0-alpha.36: full means a waitlist, not a closed door.
                self.signup:SetLabel(L.SIGNUP_WAIT_SHORT or "Waitlist")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(true) end
            else
                self.signup:SetLabel(L.SIGN_UP or "Sign Up")
                if self.signup.SetEnabledLook then self.signup:SetEnabledLook(true) end
            end
        end
    end

    function f:SetOnSignUp(fn)
        self._onSignUp = fn
    end

    function f:SetOnRole(fn)
        self._onRole = fn
    end

    return f
end

function C.SignUpButton(parent, onClick)
    -- Purple jewel button with a gold bevel and white "Sign Up".
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(132, 34)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    Theme.SetColorTexture(bg, Theme.Color.amethyst, 1)
    bg:SetAllPoints()
    b.bg = bg
    -- Soft inner highlight, jewel not khaki.
    local sheen = b:CreateTexture(nil, "ARTWORK")
    Theme.SetColorTexture(sheen, Theme.Color.amethystBright, 0.28)
    sheen:SetPoint("TOPLEFT", 3, -3)
    sheen:SetPoint("TOPRIGHT", -3, -3)
    sheen:SetHeight(12)
    Theme.GoldBevel(b)
    local FACE_Y = 1
    local fs = Theme.CreateFontString(b, "OVERLAY", "button")
    Theme.SetText(fs, (GW.L and GW.L.SIGN_UP) or "Sign Up", "button")
    Theme.SetTextColor(fs, Theme.Color.gold)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetMaxLines then pcall(fs.SetMaxLines, fs, 1) end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    fs:SetPoint("CENTER", b, "CENTER", 0, FACE_Y)
    b.label = fs
    b._disabled = false
    local function signFitted()
        local sw = (fs.GetStringWidth and fs:GetStringWidth()) or 0
        if not sw or sw < 1 then
            local s = (fs.GetText and fs:GetText()) or "Sign Up"
            sw = (type(s) == "string" and #s or 0) * 6.5
        end
        return math.max(b._minW or 80, math.floor(sw + 24 + 12 + 0.5))
    end
    b._minW = (b.GetWidth and b:GetWidth()) or 132
    function b:FitLabel()
        local want = signFitted()
        self:SetWidth(want)
        return want
    end
    b:SetWidth(signFitted())
    function b:SetLabel(t)
        Theme.SetText(self.label, t or "", "button")
        Theme.SetTextColor(self.label, Theme.Color.gold)
        self:FitLabel()
    end
    function b:SetEnabledLook(on)
        self._disabled = not on
        if on then
            Theme.SetColorTexture(bg, Theme.Color.amethyst, 1)
            Theme.SetTextColor(self.label, Theme.Color.gold)
        else
            Theme.SetColorTexture(bg, Theme.Color.plumPanel or Theme.Color.amethyst, 1)
            Theme.SetTextColor(self.label, Theme.Color.dimGold)
        end
        if self.EnableMouse then self:EnableMouse(on and true or false) end
    end
    b:SetScript("OnClick", function(self)
        if self._disabled then return end
        if onClick then pcall(onClick) end
    end)
    b:SetScript("OnEnter", function(self)
        if self._disabled then return end
        Theme.SetColorTexture(bg, Theme.Color.amethystBright, 1)
    end)
    b:SetScript("OnLeave", function(self)
        if self._disabled then
            Theme.SetColorTexture(bg, Theme.Color.plumPanel or Theme.Color.amethyst, 1)
        else
            Theme.SetColorTexture(bg, Theme.Color.amethyst, 1)
        end
    end)
    return b
end

function C.IconButton(parent, iconName, tooltip, onClick, size)
    -- Frameless HD glyph. No well, no bevel, no box — Scott's rule
    -- that icons never sit in frames. The glyph fills the hit target;
    -- a (1, -1) pressed offset and a soft gold ADD hover are the only
    -- chrome.
    size = size or 36
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    local FACE_Y = 1
    local ico = b:CreateTexture(nil, "ARTWORK")
    ico:SetSize(size, size)
    ico:SetPoint("CENTER", 0, FACE_Y)
    if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon(iconName)) end
    b.icon = ico
    local hi = b:CreateTexture(nil, "HIGHLIGHT")
    if hi.SetTexture then pcall(hi.SetTexture, hi, Theme.Icon("glow_soft")) end
    if hi.SetBlendMode then pcall(hi.SetBlendMode, hi, "ADD") end
    if hi.SetAllPoints then hi:SetAllPoints() end
    b.hl = hi
    if tooltip then C.SetTooltip(b, tooltip) end
    if onClick then
        b:SetScript("OnClick", function() pcall(onClick) end)
    end
    local function press(on)
        ico:ClearAllPoints()
        ico:SetPoint("CENTER", on and 1 or 0, FACE_Y - (on and 1 or 0))
    end
    b:SetScript("OnMouseDown", function() press(true) end)
    b:SetScript("OnMouseUp", function() press(false) end)
    b:SetScript("OnHide", function() press(false) end)
    return b
end

function C.IconNavButton(parent, id, label, iconName, comingSoon, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(164, 36)
    b._id = id

    local fill = b:CreateTexture(nil, "BACKGROUND")
    fill:SetTexture(Theme.Media("btn_purple"))
    fill:SetTexCoord(0.09, 0.91, 0.08, 0.44)
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)
    local trim = GW.Lita and GW.Lita.NineSlice
        and GW.Lita.NineSlice(b, "sanctum_panel_trim", 10, 24, "BORDER", 1) or {}
    local rule = b:CreateTexture(nil, "BACKGROUND")
    Theme.SetColorTexture(rule, Theme.Color.gold, 0.26)
    rule:SetPoint("BOTTOMLEFT", 12, 0)
    rule:SetPoint("BOTTOMRIGHT", -12, 0)
    rule:SetHeight(1)

    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    Theme.SetColorTexture(hover, Theme.Color.amethystBright, 0.20)
    hover:SetPoint("TOPLEFT", 4, -3)
    hover:SetPoint("BOTTOMRIGHT", -4, 3)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 24)
    icon:SetPoint("LEFT", 12, 0)
    if icon.SetTexture then pcall(icon.SetTexture, icon, Theme.Icon(iconName)) end
    b.icon = icon

    local fs = C.Label(b, label, "sanctumNav", comingSoon and Theme.Color.dimSilver or Theme.Color.white)
    fs:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -8, 0)
    fs:SetWordWrap(false)
    if fs.SetMaxLines then fs:SetMaxLines(1) end
    b.label = fs

    function b:SetSelected(on)
        self._selected = on and true or false
        C.SetShown(fill, self._selected)
        for _, piece in ipairs(trim) do C.SetShown(piece, self._selected) end
        C.SetShown(rule, not self._selected)
        Theme.SetTextColor(fs, comingSoon and Theme.Color.dimSilver or Theme.Color.white)
    end

    local function press(on)
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", on and 13 or 12, on and -1 or 0)
    end
    b:SetScript("OnMouseDown", function() press(true) end)
    b:SetScript("OnMouseUp", function() press(false) end)
    b:SetScript("OnHide", function() press(false) end)
    b:SetScript("OnClick", function()
        if onClick then pcall(onClick) end
    end)
    b:SetSelected(false)
    return b
end

function C.JewelCard(parent, title, iconName)
    -- Recessed game panel (Lita.PaintInset): raised gold lip, corner
    -- pieces, leather well. A titled card also gets an engraved
    -- metal header plaque; an untitled card (the Home banner) does
    -- not, so the banner art is not boxed under a second bar.
    local f = CreateFrame("Frame", nil, parent)
    if Theme.ApplyInset then Theme.ApplyInset(f) end
    local hasTitle = title and title ~= ""
    local edge = 20
    if f._gwInsetCw then
        edge = math.max(18, (f._gwInsetCw or 16) - 4)
    end
    local hdr
    if GW.Lita and GW.Lita.HeaderStrip then
        hdr = GW.Lita.HeaderStrip(f, 26)
        hdr:SetPoint("TOPLEFT", edge, -12)
        hdr:SetPoint("TOPRIGHT", -edge, -12)
        f.hdrStrip = hdr
        if not hasTitle then
            if hdr.Hide then hdr:Hide() end
        end
    end
    -- A child Frame (HeaderStrip) always paints over its parent's
    -- textures and FontStrings, regardless of DRAWLAYER. In alpha.28
    -- the title and icon lived on the card, so the opaque plaque hid
    -- them; Scott's in-game shot showed only a faint ghost of the
    -- words. Parent both to the strip so they sit on the plaque.
    local ico
    if iconName then
        local icoParent = (hdr and hasTitle) and hdr or f
        ico = icoParent:CreateTexture(nil, "OVERLAY", nil, GW.ClampSublevel(1))
        ico:SetSize(20, 20)
        if hdr and hasTitle then
            ico:SetPoint("LEFT", hdr, "LEFT", 8, 1)
        else
            ico:SetPoint("TOPLEFT", edge, -12)
        end
        if ico.SetTexture then pcall(ico.SetTexture, ico, Theme.Icon(iconName)) end
        f.icon = ico
        if not hasTitle and ico.Hide then ico:Hide() end
    end
    local fsParent = (hdr and hasTitle) and hdr or f
    local fs = Theme.CreateFontString(fsParent, "OVERLAY", "section")
    Theme.SetText(fs, title or "", "section")
    Theme.SetTextColor(fs, Theme.Color.gold)
    if hdr then
        if ico then
            fs:SetPoint("LEFT", ico, "RIGHT", 6, 0)
        else
            fs:SetPoint("LEFT", hdr, "LEFT", 12, 0)
        end
        fs:SetPoint("RIGHT", hdr, "RIGHT", -12, 0)
        -- Optically centred on the plaque face (1px up).
        fs:SetPoint("TOP", hdr, "TOP", 0, 1)
        fs:SetPoint("BOTTOM", hdr, "BOTTOM", 0, 1)
    elseif ico then
        fs:SetPoint("LEFT", ico, "RIGHT", 6, 0)
        fs:SetPoint("TOP", f, "TOP", 0, -14)
        fs:SetPoint("TOPRIGHT", -16, -14)
    else
        fs:SetPoint("TOPLEFT", 16, -14)
        fs:SetPoint("TOPRIGHT", -16, -14)
    end
    if fs.SetHeight then fs:SetHeight(18) end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if not hasTitle and fs.SetAlpha then fs:SetAlpha(0) end
    f.title = fs
    f.hdr = fs -- alias
    f.body = CreateFrame("Frame", nil, f)
    if hasTitle then
        f.body:SetPoint("TOPLEFT", edge, -42)
    else
        f.body:SetPoint("TOPLEFT", edge, -16)
    end
    f.body:SetPoint("BOTTOMRIGHT", -edge, edge - 4)
    function f:SetTitle(text)
        Theme.SetText(self.title, text or "", "section")
        Theme.SetTextColor(self.title, Theme.Color.gold)
        local on = text and text ~= ""
        if self.hdrStrip then
            if self.hdrStrip.SetShown then
                pcall(self.hdrStrip.SetShown, self.hdrStrip, on and true or false)
            elseif on and self.hdrStrip.Show then
                self.hdrStrip:Show()
            elseif (not on) and self.hdrStrip.Hide then
                self.hdrStrip:Hide()
            end
        end
        if self.title then
            if self.title.SetAlpha then self.title:SetAlpha(on and 1 or 0) end
        end
    end
    return f
end

function C.FilterPill(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent)
    -- 10pt native-small gold, thin #000000 outline, optically
    -- centred (FACE_Y). Width = text + 2*cap + 2*pad, never
    -- narrower than 48, and grows when SetText is called.
    local FACE_Y = 1
    local fs = Theme.CreateFontString(b, "OVERLAY", "pill")
    Theme.SetText(fs, label or "", "pill")
    Theme.SetTextColor(fs, Theme.Color.gold)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetMaxLines then pcall(fs.SetMaxLines, fs, 1) end
    if fs.SetJustifyV then pcall(fs.SetJustifyV, fs, "MIDDLE") end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
    local capW, PAD = 13, 4
    local function pillWidth()
        local sw = (fs.GetStringWidth and fs:GetStringWidth()) or 0
        if not sw or sw < 1 then
            local s = (fs.GetText and fs:GetText()) or (label or "")
            if GW and GW.Compat and GW.Compat.SafeLen then
                sw = (GW.Compat.SafeLen(s) or 0) * 5.5
            elseif type(s) == "string" then
                sw = #s * 5.5
            else
                sw = 0
            end
        end
        return math.max(48, math.floor(sw + 2 * capW + 2 * PAD + 0.5))
    end
    local w = pillWidth()
    b:SetSize(w, 26)
    fs:SetPoint("CENTER", b, "CENTER", 0, FACE_Y)
    b.label = fs
    b._capW = capW
    b._fittedW = w
    function b:SetText(s)
        Theme.SetText(fs, s or "", self._selected and "pillOn" or "pill")
        local nw = pillWidth()
        self._fittedW = nw
        if self.SetWidth then self:SetWidth(nw) end
    end
    function b:SetLabel(s) self:SetText(s) end
    function b:FittedWidth()
        return self._fittedW or pillWidth()
    end
    if GW.Lita and GW.Lita.NineSlice then
        -- Three-slice pill (256×64: top unselected, bottom selected).
        -- We reuse Lita.Button's threeSlice via a tiny local helper:
        -- Paint both states and toggle visibility.
    end
    local function pillSlice(v1, v2, sub)
        -- Mirrors Lita's threeSlice (cap 24 of 256, display cap ~13).
        local function tex(l, r)
            local x = b:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(sub or 0))
            if x.SetTexture then pcall(x.SetTexture, x, Theme.Media("pill")) end
            if x.SetTexCoord then pcall(x.SetTexCoord, x, l, r, v1, v2) end
            return x
        end
        local cap, texW, capW = 24, 256, math.floor(26 / 2)
        local L = tex(0, cap / texW)
        local Mid = tex(cap / texW, 1 - cap / texW)
        local R = tex(1 - cap / texW, 1)
        L:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 7); L:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, -8); L:SetWidth(capW)
        R:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 7); R:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, -8); R:SetWidth(capW)
        Mid:SetPoint("TOPLEFT", L, "TOPRIGHT"); Mid:SetPoint("BOTTOMRIGHT", R, "BOTTOMLEFT")
        return { L, Mid, R }
    end
    local function showParts(parts, on)
        local i
        for i = 1, #(parts or {}) do
            if parts[i].SetShown then pcall(parts[i].SetShown, parts[i], on and true or false)
            elseif on and parts[i].Show then parts[i]:Show()
            elseif (not on) and parts[i].Hide then parts[i]:Hide() end
        end
    end
    b._pillOff = pillSlice(0, 0.5, 0)
    b._pillOn = pillSlice(0.5, 1, 1)
    showParts(b._pillOn, false)
    -- A gold underline marks the selected pill; hover brightens the
    -- label. Unselected and selected were previously almost identical.
    -- 0.1.0-alpha.33: the raised gilt divider art, not a flat 2px bar.
    local rule = Theme.GiltRule(b, 4, "ARTWORK", 2)
    rule:SetPoint("BOTTOMLEFT", 4, 2)
    rule:SetPoint("BOTTOMRIGHT", -4, 2)
    rule:Hide()
    b.rule = rule

    local function restyle(self)
        local on = self._selected and true or false
        local hov = self._hover and true or false
        if self._pillOff then showParts(self._pillOff, not on) end
        if self._pillOn then showParts(self._pillOn, on) end
        -- 0.1.0-alpha.38: selected is a pressed, bevelled metallic-gold
        -- face with a bright gold edge and a #000000 label; unselected is
        -- a #000000 pill with a dim bronze rim and a gold label. The gilt
        -- underline is no longer needed (the face says it all).
        if self.label then
            Theme.ApplyStyle(self.label, on and "pillOn" or "pill")
            if on then
                Theme.SetTextColor(self.label, Theme.Color.black)
                if self.label.SetShadowColor then pcall(self.label.SetShadowColor, self.label, 1, 0.85, 0.45, 0.35) end
                if self.label.SetShadowOffset then pcall(self.label.SetShadowOffset, self.label, 0, -1) end
            else
                Theme.SetTextColor(self.label, hov and Theme.Color.goldBright or Theme.Color.gold)
                if self.label.SetShadowColor then pcall(self.label.SetShadowColor, self.label, 0, 0, 0, 1) end
                if self.label.SetShadowOffset then pcall(self.label.SetShadowOffset, self.label, 1, -1) end
            end
        end
        if self.rule then self.rule:Hide() end
    end
    function b:IsSelected() return self._selected and true or false end

    function b:SetSelected(on)
        self._selected = on and true or false
        restyle(self)
    end

    b:SetScript("OnEnter", function(self)
        self._hover = true
        restyle(self)
    end)
    b:SetScript("OnLeave", function(self)
        self._hover = false
        restyle(self)
    end)
    b:SetScript("OnClick", function()
        if onClick then pcall(onClick) end
    end)
    b:SetSelected(false)
    return b
end

function C.Pager(parent, onChange)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(28)
    f._page, f._pages = 1, 1

    local prev = C.IconButton(f, "pager_prev", (GW.L and GW.L.PAGER_PREV) or "Previous", function()
        if f._page > 1 then
            f._page = f._page - 1
            f:Refresh()
            if onChange then pcall(onChange, f._page, f._pages) end
        end
    end, 24)
    prev:SetPoint("CENTER", f, "CENTER", -70, 0)
    f.prev = prev

    local label = Theme.CreateFontString(f, "OVERLAY", "section")
    Theme.SetText(label, "1 of 1", "section")
    Theme.SetTextColor(label, Theme.Color.gold)
    label:SetPoint("CENTER", 0, 1)
    f.label = label

    local nxt = C.IconButton(f, "pager_next", (GW.L and GW.L.PAGER_NEXT) or "Next", function()
        if f._page < f._pages then
            f._page = f._page + 1
            f:Refresh()
            if onChange then pcall(onChange, f._page, f._pages) end
        end
    end, 24)
    nxt:SetPoint("CENTER", f, "CENTER", 70, 0)
    f.next = nxt

    function f:Refresh()
        local page, pages = self._page, math.max(1, self._pages or 1)
        if page < 1 then page = 1 end
        if page > pages then page = pages end
        self._page, self._pages = page, pages
        local fmt = (GW.L and GW.L.PAGER_FMT) or "%d of %d"
        Theme.SetText(self.label, string.format(fmt, page, pages), "section")
    end

    function f:SetPage(page, pages)
        if pages then self._pages = math.max(1, tonumber(pages) or 1) end
        if page then self._page = tonumber(page) or 1 end
        self:Refresh()
    end

    function f:GetPage()
        return self._page, self._pages
    end

    f:Refresh()
    return f
end

function C.ClassIcon(parent, size)
    if GW.Lita and GW.Lita.ClassIcon then
        return GW.Lita.ClassIcon(parent, size)
    end
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size or 18, size or 18)
    function f:SetClass() end
    return f
end

-- 0.1.0-alpha.37: frameless role glyph (shield, cross, sword).
function C.RoleIcon(parent, size)
    if GW.Lita and GW.Lita.RoleIcon then
        return GW.Lita.RoleIcon(parent, size)
    end
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size or 14, size or 14)
    function f:SetRole() end
    return f
end

function C.Portrait(parent, size)
    -- 0.1.0-alpha.33: the game's own class crest, frameless, on a soft
    -- class-tinted glow. The old medallion was four flat colour squares
    -- with a letter in the middle (a boxed web "avatar"); it is gone.
    -- The monogram is kept only as a fallback when the class is unknown.
    size = size or 80
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    local glow = f:CreateTexture(nil, "BACKGROUND")
    if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Media("glow_round")) end
    glow:SetPoint("TOPLEFT", -8, 8)
    glow:SetPoint("BOTTOMRIGHT", 8, -8)
    if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
    if glow.SetAlpha then glow:SetAlpha(0.55) end
    f.glow = glow

    local crest
    if GW.Lita and GW.Lita.ClassIcon then
        crest = GW.Lita.ClassIcon(f, size - 6)
        crest:SetPoint("CENTER", f, "CENTER", 0, 0)
    end
    f.crest = crest
    -- Kept for older callers; never painted as a flat square.
    f.field = f:CreateTexture(nil, "ARTWORK")
    f.field:Hide()

    local fs = Theme.CreateFontString(f, "OVERLAY", "title")
    Theme.SetText(fs, "", "title")
    Theme.SetTextColor(fs, Theme.Color.gold)
    fs:SetPoint("CENTER", 0, 0)
    f.letter = fs

    function f:SetMember(mem)
        mem = mem or {}
        local cls = mem.class or ""
        local file = mem.classFile
        local r, g, b = 0.55, 0.45, 0.85
        if GW.Compat and GW.Compat.ClassColor then
            r, g, b = GW.Compat.ClassColor(file or cls)
        end
        if self.glow.SetVertexColor then pcall(self.glow.SetVertexColor, self.glow, r, g, b, 1) end
        local shown = false
        if self.crest and self.crest.SetClass then
            self.crest:SetClass(cls, file)
            shown = self.crest.tex and self.crest.tex.IsShown and self.crest.tex:IsShown() and true or false
        end
        local letter = ""
        if not shown then
            letter = "?"
            if type(cls) == "string" and cls ~= "" and not (GW.Compat and GW.Compat.IsSecret and GW.Compat.IsSecret(cls)) then
                letter = string.sub(cls, 1, 1)
            end
        end
        Theme.SetText(self.letter, letter, "title")
        Theme.SetTextColor(self.letter, { r, g, b })
    end

    return f
end

function C.AcceptButton(parent, onClick)
    local b = C.IconButton(parent, "btn_check", (GW.L and GW.L.TIP_ACCEPT) or "Accept", onClick, 22)
    return b
end

function C.DenyButton(parent, onClick)
    local b = C.IconButton(parent, "btn_deny", (GW.L and GW.L.TIP_DECLINE) or "Decline", onClick, 22)
    return b
end

function C.Inset(parent)
    local f = CreateFrame("Frame", nil, parent)
    Theme.ApplyInset(f)
    return f
end

function C.IconSlot(parent, iconPath, size, tooltip)
    local f = CreateFrame("Frame", nil, parent)
    Theme.ApplyIconSlot(f, iconPath, size or 36)
    if tooltip then C.SetTooltip(f, tooltip) end
    function f:SetIcon(path)
        if self.icon and self.icon.SetTexture and path then
            pcall(self.icon.SetTexture, self.icon, path)
        end
    end
    return f
end

-- CharacterFrame-style bottom tab. Disabled tabs use dim metallic-silver
-- text (never grey) and do not carry a "soon" badge.
function C.PanelTab(parent, label, disabled, onClick)
    local b
    if GW.Lita and GW.Lita.SectionBar then
        b = GW.Lita.SectionBar(parent, label or "", nil, 32)
    else
        b = CreateFrame("Button", nil, parent)
        b:SetHeight(32)
        local fs = Theme.CreateFontString(b, "OVERLAY", "nav")
        Theme.SetText(fs, label or "", "nav")
        b.label = fs
        function b:SetSelected() end
        function b:SetDisabledLook(on) self._disabled = on end
    end
    b._disabled = disabled and true or false
    if b.SetDisabledLook then b:SetDisabledLook(b._disabled) end
    b:SetScript("OnClick", function(self)
        if self._disabled then return end
        if onClick then pcall(onClick) end
    end)
    return b
end
