-- Guild Gate — small on-screen alert (0.1.0-alpha.35).
-- A raid-warning-style line near the top of the screen for activity
-- nudges: gold headline, white detail, a soft frameless glow behind.
-- Our own frame (never RaidWarningFrame or any native window), built
-- on first use, hidden after a few seconds. No OnUpdate while hidden.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local Alert = {}
GW.Alert = Alert

Alert.HOLD = 7

local f, token = nil, 0

local function build()
    if f then return f end
    if not CreateFrame then return nil end
    local parent = rawget(_G, "UIParent")
    f = CreateFrame("Frame", nil, parent)
    f:SetSize(620, 64)
    f:SetPoint("TOP", parent, "TOP", 0, -150)
    if f.SetFrameStrata then f:SetFrameStrata("HIGH") end
    if f.EnableMouse then f:EnableMouse(false) end
    local glow = f:CreateTexture(nil, "BACKGROUND")
    if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Icon("glow_soft")) end
    if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
    glow:SetPoint("TOPLEFT", -40, 18)
    glow:SetPoint("BOTTOMRIGHT", 40, -18)
    if glow.SetAlpha then glow:SetAlpha(0.55) end
    f.glow = glow
    f.head = Theme.CreateFontString(f, "OVERLAY", "title")
    Theme.SetTextColor(f.head, Theme.Color.goldBright or Theme.Color.gold)
    f.head:SetPoint("TOP", f, "TOP", 0, -2)
    if f.head.SetJustifyH then f.head:SetJustifyH("CENTER") end
    f.body = Theme.CreateFontString(f, "OVERLAY", "body")
    Theme.SetTextColor(f.body, Theme.Color.white)
    f.body:SetPoint("TOP", f.head, "BOTTOM", 0, -6)
    f.body:SetWidth(600)
    if f.body.SetJustifyH then f.body:SetJustifyH("CENTER") end
    if f.body.SetWordWrap then f.body:SetWordWrap(true) end
    if f.body.SetMaxLines then pcall(f.body.SetMaxLines, f.body, 2) end
    f:Hide()
    return f
end

function Alert.Show(head, body)
    local a = build()
    if not a then return false end
    Theme.SetText(a.head, head or "", "title")
    Theme.SetText(a.body, body or "", "body")
    a:Show()
    if a.SetAlpha then a:SetAlpha(1) end
    Alert._count = (Alert._count or 0) + 1
    Alert._last = body
    token = token + 1
    local mine = token
    if GW.Compat and GW.Compat.After and not Alert._hold then
        GW.Compat.After(Alert.HOLD, function()
            if mine == token and f then f:Hide() end
        end)
    end
    return true
end

function Alert.Hide() if f then f:Hide() end end
function Alert.IsShown() return f ~= nil and f:IsShown() and true or false end
function Alert._Frame() return f end
