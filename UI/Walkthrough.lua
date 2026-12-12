-- Guild Gate — first-time welcome tour (0.1.0-alpha.33).
-- A short, skippable, step-by-step walkthrough shown the first time
-- someone opens Guild Gate, and reopenable from Settings. It lives
-- inside the Guild Gate window (never a native WoW window), is built
-- only when it is first shown, and does no work while hidden.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local W = {}
GW.Walkthrough = W

W.STEPS = {
    { title = "TOUR_1_TITLE", body = "TOUR_1_BODY" },
    { title = "TOUR_2_TITLE", body = "TOUR_2_BODY" },
    { title = "TOUR_3_TITLE", body = "TOUR_3_BODY" },
    { title = "TOUR_4_TITLE", body = "TOUR_4_BODY", extra = "addons" },
    { title = "TOUR_5_TITLE", body = "TOUR_5_BODY", extra = "story" },
    { title = "TOUR_6_TITLE", body = "TOUR_6_BODY" },
}

-- Helper addons the tour reports on. Folder names first, then any
-- older alias. Detection is read-only (Compat.AddOnState), never a load.
W.HELPERS = {
    { names = { "QuestingGate" }, text = "TOUR_ADDON_QG" },
    { names = { "TomTom" }, text = "TOUR_ADDON_TOMTOM" },
    { names = { "Guild_Roster_Manager", "GuildRosterManager" }, text = "TOUR_ADDON_GRM" },
}

local panel, step = nil, 1
local PANEL_W, PANEL_H = 620, 420

local function str(key)
    return (L and L[key]) or key
end

-- "loaded" / "installed" / "missing", via the Compat adapter.
function W.State(name)
    if GW.Compat and GW.Compat.AddOnState then
        local ok, st = pcall(GW.Compat.AddOnState, name)
        if ok and type(st) == "string" then return st end
    end
    return "missing"
end

function W.IsLoaded(name)
    return W.State(name) == "loaded"
end

function W.HelperStatus()
    local out = {}
    local i
    for i = 1, #W.HELPERS do
        local h = W.HELPERS[i]
        local best, j = "missing", nil
        for j = 1, #h.names do
            local st = W.State(h.names[j])
            if st == "loaded" then best = "loaded"
            elseif st == "installed" and best == "missing" then best = "installed" end
        end
        out[#out + 1] = { name = h.names[1], state = best, found = (best == "loaded"), text = str(h.text) }
    end
    return out
end

function W.Seen()
    if not (GW.Storage and GW.Storage.Init) then return false end
    GW.Storage.Init()
    local acc = GW.Storage.account
    return acc and acc.tourSeen ~= nil and acc.tourSeen ~= false
end

function W.MarkSeen()
    if not (GW.Storage and GW.Storage.Init) then return end
    GW.Storage.Init()
    -- Account-wide, outside settings, so "Reset settings" does not
    -- replay the tour. The value is the version that showed it.
    GW.Storage.account.tourSeen = GW.VERSION or true
end

local function placeDots(p, n)
    p.dots = p.dots or {}
    local gap, size = 16, 10
    local total = (n - 1) * gap
    local i
    for i = 1, n do
        local d = p.dots[i]
        if not d then
            d = p:CreateTexture(nil, "OVERLAY")
            if d.SetTexture then pcall(d.SetTexture, d, Theme.Media("glow_round")) end
            if d.SetBlendMode then pcall(d.SetBlendMode, d, "ADD") end
            p.dots[i] = d
        end
        d:ClearAllPoints()
        d:SetPoint("BOTTOM", p, "BOTTOM", -total / 2 + (i - 1) * gap, 30)
        d:SetSize(size, size)
    end
end

local function build()
    if panel then return panel end
    local host = GW.Shell and GW.Shell.GetFrame and GW.Shell.GetFrame()
    if not host or not CreateFrame then return nil end

    -- Full-window cover: dims Guild Gate and swallows clicks so the
    -- tour reads as a modal step, not a second window.
    local cover = CreateFrame("Frame", nil, host)
    cover:SetAllPoints(host)
    if cover.SetFrameStrata then cover:SetFrameStrata("DIALOG") end
    if cover.EnableMouse then cover:EnableMouse(true) end
    local dim = cover:CreateTexture(nil, "BACKGROUND")
    dim:SetPoint("TOPLEFT", 14, -14)
    dim:SetPoint("BOTTOMRIGHT", -14, 14)
    Theme.SetColorTexture(dim, Theme.Color.black, 0.72)

    local p = CreateFrame("Frame", nil, cover)
    p:SetSize(PANEL_W, PANEL_H)
    p:SetPoint("CENTER", cover, "CENTER", 0, -6)
    if GW.Lita and GW.Lita.Inset then
        local ins = GW.Lita.Inset(p)
        ins:SetAllPoints(p)
    elseif Theme.ApplyInset then
        Theme.ApplyInset(p)
    end
    p.cover = cover
    -- Child frames paint over their parent, so everything the reader
    -- sees sits on a content layer above the inset frame.
    local base = p
    p = CreateFrame("Frame", nil, base)
    p:SetAllPoints(base)
    if p.SetFrameLevel and base.GetFrameLevel then
        p:SetFrameLevel((base:GetFrameLevel() or 0) + 4)
    end
    p.cover = cover
    p.base = base

    -- Crest glow behind the title, frameless.
    local glow = p:CreateTexture(nil, "ARTWORK")
    if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Icon("glow_soft")) end
    if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
    glow:SetSize(220, 70)
    glow:SetPoint("TOP", p, "TOP", 0, -4)
    if glow.SetAlpha then glow:SetAlpha(0.45) end

    p.title = Theme.CreateFontString(p, "OVERLAY", "title")
    Theme.SetTextColor(p.title, Theme.Color.gold)
    p.title:SetPoint("TOP", p, "TOP", 0, -26)
    if p.title.SetJustifyH then p.title:SetJustifyH("CENTER") end

    p.stepFS = Theme.CreateFontString(p, "OVERLAY", "help")
    Theme.SetTextColor(p.stepFS, Theme.Color.gold)
    p.stepFS:SetPoint("TOP", p.title, "BOTTOM", 0, -6)

    p.rule = Theme.GiltRule(p, 6, "ARTWORK", 1)
    p.rule:SetPoint("TOPLEFT", 40, -78)
    p.rule:SetPoint("TOPRIGHT", -40, -78)

    p.body = Theme.CreateFontString(p, "OVERLAY", "body")
    Theme.SetTextColor(p.body, Theme.Color.white)
    p.body:SetPoint("TOPLEFT", 44, -96)
    p.body:SetWidth(PANEL_W - 88)
    if p.body.SetJustifyH then p.body:SetJustifyH("LEFT") end
    if p.body.SetJustifyV then p.body:SetJustifyV("TOP") end
    if p.body.SetWordWrap then p.body:SetWordWrap(true) end
    if p.body.SetSpacing then pcall(p.body.SetSpacing, p.body, 3) end

    -- Step 4: helper-addon lines (built once, filled on show).
    p.helpers = {}
    local i
    for i = 1, #W.HELPERS do
        local row = {}
        row.state = Theme.CreateFontString(p, "OVERLAY", "label")
        row.state:SetPoint("TOPLEFT", 44, -150 - (i - 1) * 44)
        row.state:SetWidth(110)
        if row.state.SetJustifyH then row.state:SetJustifyH("LEFT") end
        row.text = Theme.CreateFontString(p, "OVERLAY", "help")
        Theme.SetTextColor(row.text, Theme.Color.white)
        row.text:SetPoint("TOPLEFT", 160, -150 - (i - 1) * 44)
        row.text:SetWidth(PANEL_W - 204)
        if row.text.SetJustifyH then row.text:SetJustifyH("LEFT") end
        if row.text.SetWordWrap then row.text:SetWordWrap(true) end
        p.helpers[i] = row
    end

    -- Step 5: the story-mode switch, right here in the tour.
    p.story = C.Check(p, str("TOUR_STORY_CHECK"), function(on)
        if GW.Story and GW.Story.SetOn then GW.Story.SetOn(on) end
    end)
    p.story:SetPoint("TOPLEFT", 44, -250)

    p.skip = C.Button(p, str("TOUR_SKIP"), 120, 26, function() W.Finish() end)
    p.skip:SetPoint("BOTTOMLEFT", 28, 22)
    p.back = C.Button(p, str("TOUR_BACK"), 100, 26, function() W.Go(step - 1) end)
    p.next = C.Button(p, str("TOUR_NEXT"), 100, 26, function()
        if step >= #W.STEPS then W.Finish() else W.Go(step + 1) end
    end, "blue")
    p.next:SetPoint("BOTTOMRIGHT", -28, 22)
    p.back:SetPoint("RIGHT", p.next, "LEFT", -10, 0)

    placeDots(p, #W.STEPS)
    cover:Hide()
    panel = p
    return p
end

local function paint()
    local p = panel
    if not p then return end
    local n = #W.STEPS
    if step < 1 then step = 1 end
    if step > n then step = n end
    local s = W.STEPS[step]
    Theme.SetText(p.title, str(s.title), "title")
    Theme.SetText(p.stepFS, string.format(str("TOUR_STEP"), step, n), "help")
    Theme.SetText(p.body, str(s.body), "body")
    local showAddons = s.extra == "addons"
    local status = showAddons and W.HelperStatus() or nil
    local i
    for i = 1, #p.helpers do
        local row = p.helpers[i]
        C.SetShown(row.state, showAddons)
        C.SetShown(row.text, showAddons)
        if showAddons and status[i] then
            local st = status[i].state
            local key = (st == "loaded" and "TOUR_ADDON_FOUND") or (st == "installed" and "TOUR_ADDON_OFF") or "TOUR_ADDON_MISSING"
            Theme.SetText(row.state, str(key), "label")
            local col = (st == "loaded" and (Theme.Color.onlineBright or Theme.Color.gold))
                or (st == "installed" and Theme.Color.gold) or Theme.Color.dimSilver
            Theme.SetTextColor(row.state, col)
            Theme.SetText(row.text, status[i].text, "help")
        end
    end
    C.SetShown(p.story, s.extra == "story")
    if s.extra == "story" and p.story.SetChecked then
        p.story:SetChecked(GW.Story and GW.Story.IsOn and GW.Story.IsOn())
    end
    C.SetShown(p.back, step > 1)
    if p.next.SetLabel then
        p.next:SetLabel(step >= n and str("TOUR_DONE") or str("TOUR_NEXT"))
    end
    C.SetShown(p.skip, step < n)
    for i = 1, #(p.dots or {}) do
        local d = p.dots[i]
        local on = (i == step)
        d:SetSize(on and 14 or 9, on and 14 or 9)
        if d.SetVertexColor then
            if on then
                pcall(d.SetVertexColor, d, Theme.Unpack(Theme.Color.goldBright, 1))
            else
                pcall(d.SetVertexColor, d, Theme.Unpack(Theme.Color.gold, 0.55))
            end
        end
    end
end

function W.Go(n)
    step = tonumber(n) or 1
    if step < 1 then step = 1 end
    if step > #W.STEPS then step = #W.STEPS end
    paint()
end

function W.Show(n)
    local p = build()
    if not p then return false end
    if n then step = n end
    paint()
    p.cover:Show()
    if p.cover.Raise then pcall(p.cover.Raise, p.cover) end
    return true
end

function W.Hide()
    if panel and panel.cover then panel.cover:Hide() end
end

function W.Finish()
    W.MarkSeen()
    W.Hide()
    step = 1
end

function W.IsShown()
    return panel ~= nil and panel.cover ~= nil and panel.cover:IsShown() and true or false
end

function W.Step()
    return step
end

-- Called by Shell.ShowNow. First open only; resumes the same step if
-- the window was closed mid-tour without Skip or Done.
function W.MaybeShowFirstRun()
    if W.Seen() then return false end
    return W.Show()
end

function W._Built()
    return panel ~= nil
end
