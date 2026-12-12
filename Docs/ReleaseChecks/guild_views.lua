-- Exercise real Shell and Settings transitions without a WoW client.
local root = ...
local failures, checks = {}, 0
local function check(value, message)
    checks = checks + 1
    if not value then failures[#failures + 1] = message end
end

local function run(file, gw)
    assert(loadfile(root .. "/" .. file))("GuildWaystation", gw)
end

local frames = {}
local methods = {}
local function frame(kind, parent)
    local f = setmetatable({kind = kind, parent = parent, scripts = {}, hooks = {},
        shown = true, width = 800, height = kind == "ScrollFrame" and 420 or 640,
        value = 0, scroll = 0}, {__index = methods})
    frames[#frames + 1] = f
    return f
end
local function noop() end
for name in string.gmatch(
    "ClearAllPoints SetAllPoints SetPoint SetTexture SetColorTexture SetTexCoord SetAlpha SetBlendMode " ..
    "SetFrameLevel SetFrameStrata EnableMouse EnableMouseWheel SetToplevel SetClampedToScreen SetMovable " ..
    "RegisterForDrag SetClipsChildren SetOrientation SetValueStep SetThumbTexture SetJustifyH SetJustifyV " ..
    "SetWordWrap SetMaxLines SetScale SetFontObject SetTextColor Raise RegisterForClicks",
    "%S+") do methods[name] = noop end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:HookScript(event, fn)
    local list = self.hooks[event] or {}
    self.hooks[event] = list
    list[#list + 1] = fn
end
function methods:Fire(event, ...)
    if self.scripts[event] then self.scripts[event](self, ...) end
    for _, fn in ipairs(self.hooks[event] or {}) do fn(self, ...) end
end
function methods:SetShown(value)
    if self.shown == value then return end
    self.shown = value
    self:Fire(value and "OnShow" or "OnHide")
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:IsShown() return self.shown end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetParent() return self.parent end
function methods:GetFrameLevel() return 1 end
function methods:GetName() return self.name end
function methods:CreateTexture(_, layer, _, sublevel)
    local texture = frame("Texture", self)
    texture.layer, texture.sublevel = layer, sublevel or 0
    return texture
end
function methods:SetTexture(texture) self.texture = texture end
function methods:SetEnabledLook(enabled) self.enabled = enabled end
function methods:SetText(text) self.text = text end
function methods:SetLabel(text) self:SetText(text) end
function methods:SetChecked(value) self.checked = value end
function methods:SetSelected(value) self.selected = value end
function methods:SetMinMaxValues(lo, hi) self.lo, self.hi = lo, hi end
function methods:GetValue() return self.value end
function methods:SetValue(value)
    value = math.min(self.hi or value, math.max(self.lo or value, value))
    if value == self.value then return end
    self.value = value
    self:Fire("OnValueChanged", value)
end
function methods:SetScrollChild(child) self.scrollChild = child end
function methods:GetVerticalScroll() return self.scroll end
function methods:SetVerticalScroll(value) self.scroll = value end
function methods:GetVerticalScrollRange() return math.max(0, self.scrollChild:GetHeight() - self:GetHeight()) end

UIParent = frame("Frame")
local scrollbarMode
CreateFrame = function(kind, name, parent, template)
    if kind == "ScrollFrame" and template and scrollbarMode == "fallback" then
        error("Scroll template missing in test client")
    end
    local f = frame(kind, parent)
    f.name = name
    if kind == "ScrollFrame" and template and scrollbarMode then
        local bar = frame("NativeScrollbar", f)
        if scrollbarMode == "namedNative" then _G[name .. "ScrollBar"] = bar
        elseif scrollbarMode == "native" then f.ScrollBar = bar end
    end
    return f
end

local officer, inGuild = true, true
local saved = {}
local GW = {
    MEDIA = "", VERSION = "test", NAME = "Guild Gate",
    ClampSublevel = function(n) return n end,
    Storage = {
        Get = function(k, default) if saved[k] ~= nil then return saved[k] end return default end,
        Set = function(k, v) saved[k] = v end,
        SetLastTab = function(v) saved.lastTab = v end,
    },
    Compat = { IsInGuild = function() return inGuild end, InCombat = function() return false end },
    Permissions = { IsOfficer = function() return officer end, CanGuildInvite = function() return officer end },
    Data = { Guild = { Snapshot = function() return {inGuild = inGuild, guildName = inGuild and "Test Guild" or nil} end }},
    TABS = {{id = "home", label = "Home"}, {id = "officer", label = "Officer"}},
}
run("Locales/enUS.lua", GW)
run("UI/Theme.lua", GW)
run("UI/Lita.lua", GW)
local Theme = GW.Theme
-- Use frame doubles for the client rendering boundary. Real Sanctum
-- layout and scrollbar code manipulates and records its own textures.
Theme.CreateFontString = function(parent) return frame("FontString", parent) end
Theme.SetText = function(region, value) region:SetText(value) end
Theme.SetTextColor = noop
Theme.SetColorTexture = function(texture, _, alpha) texture.colorAlpha = alpha end
Theme.Decorate = function(f) f.gwDeco = {title = f:CreateTexture(), _border = f:CreateTexture()} end
Theme.CreateGuildEmblem = function(f) return frame("Emblem", f) end
Theme.RefreshEmblems = noop
GW.Lita.Help = function(f) return frame("Help", f) end
local function widget(f) return frame("Control", f) end
local function labeled(f, label)
    local f2 = widget(f)
    f2.label = frame("FontString", f2)
    f2:SetText(label)
    return f2
end
GW.Components = {
    SetShown = function(f, value) if f then f:SetShown(not not value) end end,
    Label = function(f, label) local fs = frame("FontString", f); fs:SetText(label); return fs end,
    Slider = widget, Button = labeled, Check = labeled, EditBox = widget,
    CloseButton = widget, IconNavButton = widget, ComingSoon = widget, SetTooltip = noop,
}
local function pageService()
    return {
        Create = function(f) local page = frame("Page", f); page.ui = {}; return page end,
        Refresh = function(view) view.refreshes = (view.refreshes or 0) + 1 end,
    }
end
GW.Home = pageService()
GW.Members = pageService()
GW.Officer = pageService()
run("UI/Settings.lua", GW)
local Settings = GW.Settings
GW.Settings = pageService()
run("UI/Shell.lua", GW)

local shell = GW.Shell
local shellFrame = assert(shell._CreateInner())
shellFrame:Show()
local originalBorder = shellFrame.gwDeco._border
shell.ShowTab("officer")
check(shellFrame.gwSanctumArt:IsShown() and not shellFrame.gwHomeSanctum[1]:IsShown(),
    "Officer uses the subpage art")
check(shellFrame.gwSharedGuildName:IsShown() and shellFrame.gwDeco.hanging:IsShown(),
    "The guild identity appears on an in-guild subpage")
officer = false
shell.Refresh()
check(shell.CurrentTab() == "home" and shell.GetPage("home"):IsShown() and not shell.GetPage("officer"):IsShown(),
    "Losing officer permission goes to Home")
check(shellFrame.gwHomeSanctum[1]:IsShown() and not shellFrame.gwSanctumArt:IsShown(),
    "Permission update restores Home artwork")
check(not shellFrame.gwDeco.hanging:IsShown() and not shellFrame.gwSharedGuildName:IsShown(),
    "Home identity replaces the subpage name and shield after losing permission")
check(shell.GetNavButton("home").selected and not shell.GetNavButton("officer"):IsShown(),
    "Home is selected and Officer no longer available")
check(shellFrame.gwDeco._border == originalBorder, "Changing pages keeps the original outer border")
inGuild = false
shell.ShowTab("members")
check(not shellFrame.gwSharedGuildName:IsShown(), "Guildless subpages show no old guild name")

local function sliderCount(parent)
    local n = 0
    for _, f in ipairs(frames) do
        if f.kind == "Slider" and f.parent == parent then n = n + 1 end
    end
    return n
end
for _, pairing in ipairs({
    {"fallback", false}, {"fallback", true}, {"native", true}, {"namedNative", true},
}) do
    scrollbarMode = pairing[1]
    local native = pairing[2]
    local settings = Settings.Create(frame("Frame"), native)
    local ui = settings.ui
    check(ui.native == native, "Settings preserves its host design")
    local n = sliderCount(settings)
    local fallback = scrollbarMode == "fallback"
    local name = scrollbarMode .. (native and " game settings" or " Guild Gate settings")
    check(n == (fallback and 1 or 0), name .. " has exactly one appropriate scrollbar")
    if fallback then
        local bar = ui.slider
        check(bar ~= nil and bar.hi == ui.scroll:GetVerticalScrollRange(), name .. " can reach the full content")
        settings:Fire("OnMouseWheel", -1)
        check(ui.scroll:GetVerticalScroll() == 32 and bar:GetValue() == 32, name .. " keeps the thumb in sync")
        bar:SetValue(bar.hi)
        check(ui.scroll:GetVerticalScroll() == bar.hi, name .. " reaches the last setting")
        ui.scroll:SetHeight(ui.content:GetHeight() - 120)
        ui.scroll:Fire("OnSizeChanged")
        check(ui.scroll:GetVerticalScroll() == 120 and bar:GetValue() == 120, name .. " clamps on resize")
    else
        check(ui.slider == nil, name .. " leaves the native scrollbar managed by the game")
    end
end

-- The picker is an addon window, so it should share the Sanctum
-- material language without painting over its own artwork.
GW.Data.Templates = { All = function() return {} end }
run("UI/TemplatePicker.lua", GW)
GW.TemplatePicker.Show(function() end)
local picker = GW.TemplatePicker.UI()
local fill, base, contour
for _, f in ipairs(frames) do
    if f.parent == picker and f.kind == "Texture" and f:IsShown() then
        if f.layer == "BACKGROUND" and f.texture == "sanctum_panel_fill" then fill = f end
        if f.layer == "BACKGROUND" and f.colorAlpha == 1 then base = f end
        if f.layer == "BORDER" and f.texture == "sanctum_inner_contour" then contour = f end
    end
end
check(fill and base and fill.sublevel > base.sublevel,
    "Template picker shows the Sanctum art on top of an opaque reading surface")
check(contour, "Template picker uses the Sanctum contour")

-- Officer tools can get a native scrollbar via the named global even
-- when the ScrollFrame has no .ScrollBar property.
function methods:ClearAllPoints() self.points = {} end
function methods:SetPoint(...) self.points = self.points or {}; self.points[#self.points+1] = {...} end
function methods:GetEditBox() return self end
function methods:FittedWidth() return 68 end
GW.Components.FilterPill = labeled
GW.Components.EmptyState = widget
run("UI/Officer.lua", GW)
Theme.CreateTemplate = function(kind, parent)
    local template = scrollbarMode ~= "fallback" and "UIPanelScrollFrameTemplate" or nil
    return CreateFrame(kind, "OfficerTestScroll", parent, template)
end
scrollbarMode = "namedNative"
local officerTools = GW.Officer.Create(frame("Frame")).ui
local nativeBar = _G.OfficerTestScrollScrollBar
check(officerTools.toolsSlider==nil and nativeBar.hi==nil and nativeBar.points==nil,
    "Officer keeps a named native scrollbar in its game-managed layout")
officerTools.toolsViewport:SetHeight(220)
officerTools.toolsViewport:Fire("OnMouseWheel", -1)
check(nativeBar.value==36, "Officer wheel scrolling still uses the named native scrollbar")

scrollbarMode = "fallback"
_G.OfficerTestScrollScrollBar = nil
local fallbackTools = GW.Officer.Create(frame("Frame")).ui
local toolsScroll = fallbackTools.toolsViewport
local fallbackBar = fallbackTools.toolsSlider
toolsScroll:SetHeight(220)
toolsScroll:Fire("OnSizeChanged")
fallbackBar:SetValue(fallbackBar.hi)
toolsScroll:SetHeight(fallbackTools.body:GetHeight()-30)
toolsScroll:Fire("OnSizeChanged")
check(toolsScroll:GetVerticalScroll()==30 and fallbackBar:GetValue()==30,
    "Officer fallback scrollbar and viewport clamp together during resize")

for _, failure in ipairs(failures) do print("FAIL: " .. failure) end
print(string.format("Guild view assertions: %d passed, %d failed (simulated native frame boundary)",
    checks - #failures, #failures))
assert(#failures == 0)
