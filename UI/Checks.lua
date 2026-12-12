-- Guild Gate — check panel (0.1.0-alpha.34).
-- One small overlay inside the Guild Gate window with three views:
--   "sharing"  the two-player sharing check (GW.SyncCheck)
--   "tools"    the guild tools self-check (GW.SelfCheck)
--   "whatsnew" this week's changes, shown once after an update
-- Built lazily on first use, does no work while hidden, never opens a
-- native WoW window. Same modal style as the welcome tour.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local P = {}
GW.CheckPanel = P

local panel, mode = nil, nil
local PANEL_W, PANEL_H = 680, 480
local ROWS, ROW_H, ROW_TOP = 9, 31, -132

local function str(key, fallback)
    return (L and L[key]) or fallback or key
end

-- This week's notes. Kept short and plain; the Friday post copies them.
P.WHATS_NEW = {
    { "WN_17_1_T", "Hand over a run", "WN_17_1_B", "Open an activity > Organizer. Send an offer; your guildmate must accept." },
    { "WN_17_2_T", "Keep the group", "WN_17_2_B", "The new post keeps the time, details, attendees and roster. The old post closes." },
    { "WN_17_3_T", "More Spanish text", "WN_17_3_B", "Spanish text now covers more pages, help and guild tools." },
    { "WN_17_4_T", "Easier typing", "WN_17_4_B", "Tab and Shift+Tab move between text fields, with a clear focus outline." },
    { "WN_17_5_T", "More room to read", "WN_17_5_B", "Activity tools wrap into rows and long confirmations get more space." },
    { "WN_17_6_T", "Finish together", "WN_17_6_B", "Both organizers need an updated Guild Gate and must come online to finish a handoff." },
}

local STATE_COLOR = {
    ok = "onlineBright", problem = "crimsonBright", note = "gold", wait = "dimSilver", new = "goldBright",
}

local function color(state)
    local key = STATE_COLOR[state] or "gold"
    return Theme.Color[key] or (key == "crimsonBright" and Theme.Color.crimson) or Theme.Color.gold
end

local function build()
    if panel then return panel end
    local host = GW.Shell and GW.Shell.GetFrame and GW.Shell.GetFrame()
    if not host or not CreateFrame then return nil end

    local cover = CreateFrame("Frame", nil, host)
    cover:SetAllPoints(host)
    if cover.SetFrameStrata then cover:SetFrameStrata("DIALOG") end
    if cover.EnableMouse then cover:EnableMouse(true) end
    local dim = cover:CreateTexture(nil, "BACKGROUND")
    dim:SetPoint("TOPLEFT", 14, -14)
    dim:SetPoint("BOTTOMRIGHT", -14, 14)
    Theme.SetColorTexture(dim, Theme.Color.black, 0.72)

    local base = CreateFrame("Frame", nil, cover)
    base:SetSize(PANEL_W, PANEL_H)
    base:SetPoint("CENTER", cover, "CENTER", 0, -6)
    if GW.Lita and GW.Lita.Inset then
        local ins = GW.Lita.Inset(base)
        ins:SetAllPoints(base)
    elseif Theme.ApplyInset then
        Theme.ApplyInset(base)
    end
    local p = CreateFrame("Frame", nil, base)
    p:SetAllPoints(base)
    if p.SetFrameLevel and base.GetFrameLevel then
        p:SetFrameLevel((base:GetFrameLevel() or 0) + 4)
    end
    p.cover, p.base = cover, base

    local glow = p:CreateTexture(nil, "ARTWORK")
    if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Icon("glow_soft")) end
    if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
    glow:SetSize(240, 70)
    glow:SetPoint("TOP", p, "TOP", 0, -4)
    if glow.SetAlpha then glow:SetAlpha(0.45) end

    p.title = Theme.CreateFontString(p, "OVERLAY", "title")
    Theme.SetTextColor(p.title, Theme.Color.gold)
    p.title:SetPoint("TOP", p, "TOP", 0, -24)
    if p.title.SetJustifyH then p.title:SetJustifyH("CENTER") end

    -- Verdict: one clear word (PASS / FAIL / ...) then a plain sentence.
    p.verdict = Theme.CreateFontString(p, "OVERLAY", "label")
    p.verdict:SetPoint("TOP", p.title, "BOTTOM", 0, -6)
    if p.verdict.SetJustifyH then p.verdict:SetJustifyH("CENTER") end

    p.headline = Theme.CreateFontString(p, "OVERLAY", "body")
    Theme.SetTextColor(p.headline, Theme.Color.white)
    p.headline:SetPoint("TOP", p, "TOP", 0, -74)
    p.headline:SetWidth(PANEL_W - 96)
    if p.headline.SetJustifyH then p.headline:SetJustifyH("CENTER") end
    if p.headline.SetWordWrap then p.headline:SetWordWrap(true) end
    if p.headline.SetMaxLines then pcall(p.headline.SetMaxLines, p.headline, 2) end

    p.rule = Theme.GiltRule(p, 6, "ARTWORK", 1)
    p.rule:SetPoint("TOPLEFT", 40, -118)
    p.rule:SetPoint("TOPRIGHT", -40, -118)

    p.rows = {}
    local i
    for i = 1, ROWS do
        local y = ROW_TOP - (i - 1) * ROW_H
        local r = {}
        r.label = Theme.CreateFontString(p, "OVERLAY", "label")
        Theme.SetTextColor(r.label, Theme.Color.gold)
        r.label:SetPoint("TOPLEFT", 44, y)
        r.label:SetWidth(150)
        if r.label.SetJustifyH then r.label:SetJustifyH("LEFT") end
        if r.label.SetMaxLines then pcall(r.label.SetMaxLines, r.label, 1) end
        r.state = Theme.CreateFontString(p, "OVERLAY", "label")
        r.state:SetPoint("TOPLEFT", 200, y)
        r.state:SetWidth(90)
        if r.state.SetJustifyH then r.state:SetJustifyH("LEFT") end
        r.text = Theme.CreateFontString(p, "OVERLAY", "help")
        Theme.SetTextColor(r.text, Theme.Color.white)
        r.text:SetPoint("TOPLEFT", 294, y)
        r.text:SetWidth(PANEL_W - 330)
        if r.text.SetJustifyH then r.text:SetJustifyH("LEFT") end
        if r.text.SetWordWrap then r.text:SetWordWrap(true) end
        if r.text.SetMaxLines then pcall(r.text.SetMaxLines, r.text, 2) end
        p.rows[i] = r
    end

    p.close = C.Button(p, str("CHECK_CLOSE", "Close"), 110, 26, function() P.Hide() end)
    p.close:SetPoint("BOTTOMRIGHT", -28, 22)
    p.again = C.Button(p, str("CHECK_AGAIN", "Run again"), 130, 26, function() P.Run() end, "blue")
    p.again:SetPoint("RIGHT", p.close, "LEFT", -10, 0)
    p.foot = Theme.CreateFontString(p, "OVERLAY", "help")
    Theme.SetTextColor(p.foot, Theme.Color.gold)
    p.foot:SetPoint("BOTTOMLEFT", 32, 28)
    p.foot:SetWidth(PANEL_W - 340)
    if p.foot.SetJustifyH then p.foot:SetJustifyH("LEFT") end
    if p.foot.SetMaxLines then pcall(p.foot.SetMaxLines, p.foot, 2) end
    if p.foot.SetWordWrap then p.foot:SetWordWrap(true) end

    cover:Hide()
    panel = p
    return p
end

local function setRows(list)
    local p = panel
    local i
    for i = 1, ROWS do
        local r, d = p.rows[i], list[i]
        C.SetShown(r.label, d ~= nil)
        C.SetShown(r.state, d ~= nil)
        C.SetShown(r.text, d ~= nil)
        if d then
            Theme.SetText(r.label, d.label or "", "label")
            Theme.SetText(r.state, d.word or "", "label")
            Theme.SetTextColor(r.state, color(d.state))
            Theme.SetText(r.text, d.text or "", "help")
        end
    end
end

local VERDICT = {
    pass = { "CHECK_V_PASS", "PASS", "ok" },
    partial = { "CHECK_V_PARTIAL", "NOT YET", "note" },
    alone = { "CHECK_V_ALONE", "NO ONE TO TEST WITH", "note" },
    fail = { "CHECK_V_FAIL", "FAIL", "problem" },
    running = { "CHECK_V_RUNNING", "CHECKING", "wait" },
}

local function setVerdict(v)
    local d = VERDICT[v]
    C.SetShown(panel.verdict, d ~= nil)
    if d then
        Theme.SetText(panel.verdict, str(d[1], d[2]), "label")
        Theme.SetTextColor(panel.verdict, color(d[3]))
    end
end

-- Rows for the sharing check (exposed for tests).
function P.SharingRows(res)
    local out = {}
    if not res then return out end
    local i
    for i = 1, #res.lines do
        local ln = res.lines[i]
        local state = (ln.ok == true and "ok") or (ln.ok == false and "problem") or "wait"
        local word = (ln.ok == true and str("CHECK_W_YES", "Yes")) or (ln.ok == false and str("CHECK_W_NO", "No")) or str("CHECK_W_WAIT", "Not yet")
        out[#out + 1] = { label = ln.label, word = word, state = state, text = ln.text }
    end
    local room = ROWS - #out
    local n = #res.peers
    for i = 1, math.min(n, room) do
        local pr = res.peers[i]
        if i == room and n > room then
            out[#out + 1] = { label = string.format(str("CHECK_MORE", "and %d more"), n - room + 1), word = "", state = "note", text = str("CHECK_MORE_HELP", "Full list printed in chat.") }
            break
        end
        local state = pr.confirmed and "ok" or (pr.received and "problem" or "wait")
        local word = pr.confirmed and str("CHECK_W_CONFIRMED", "Confirmed")
            or (pr.received and str("CHECK_W_GARBLED", "Garbled") or str("CHECK_W_ANSWERED", "Answered"))
        local ver = string.format(str("CHECK_PEER_VER", "Guild Gate %s"), tostring(pr.version or "?"))
        if pr.newer then ver = ver .. str("CHECK_PEER_NEWER", " (newer than yours, please update)")
        elseif pr.older then ver = ver .. str("CHECK_PEER_OLDER", " (older than yours)") end
        out[#out + 1] = { label = tostring(pr.name or "?"), word = word, state = state, text = ver }
    end
    return out
end

function P.ToolsRows(res)
    local out = {}
    if not res then return out end
    local i
    for i = 1, math.min(#res.lines, ROWS) do
        local ln = res.lines[i]
        local word = (ln.state == "ok" and str("SC_OK", "OK")) or (ln.state == "note" and str("SC_NOTE", "Note")) or str("SC_PROBLEM", "Problem")
        out[#out + 1] = { label = ln.label, word = word, state = ln.state, text = ln.text }
    end
    return out
end

function P.WhatsNewRows()
    local out = {}
    local i
    for i = 1, #P.WHATS_NEW do
        local w = P.WHATS_NEW[i]
        out[#out + 1] = { label = str(w[1], w[2]), word = str("WN_WORD", "New"), state = "new", text = str(w[3], w[4]) }
    end
    return out
end

local function paint()
    local p = panel
    if not p then return end
    C.SetShown(p.again, mode ~= "whatsnew")
    if mode == "sharing" then
        Theme.SetText(p.title, str("CHECK_TITLE", "Sharing check"), "title")
        local res = GW.SyncCheck and GW.SyncCheck.Result and GW.SyncCheck.Result()
        if res then
            setVerdict(res.verdict)
            Theme.SetText(p.headline, res.headline or "", "body")
        else
            setVerdict(nil)
            Theme.SetText(p.headline, "", "body")
        end
        setRows(P.SharingRows(res))
        Theme.SetText(p.foot, str("CHECK_FOOT", "Ask a guildmate with an up-to-date Guild Gate to come online for this check."), "help")
        C.SetShown(p.again, not (GW.SyncCheck and GW.SyncCheck.IsRunning and GW.SyncCheck.IsRunning()))
    elseif mode == "tools" then
        Theme.SetText(p.title, str("SC_TITLE", "Guild tools check"), "title")
        local res = P.toolsResult
        setVerdict(res and res.verdict or nil)
        Theme.SetText(p.headline, res and res.headline or "", "body")
        setRows(P.ToolsRows(res))
        Theme.SetText(p.foot, str("SC_FOOT", "Nothing was changed. This only opens pages and reads what the game allows."), "help")
    else
        Theme.SetText(p.title, string.format(str("WN_TITLE", "What's new in %s"), tostring(GW.VERSION or "")), "title")
        setVerdict(nil)
        Theme.SetText(p.headline, str("WN_HEAD", "Clearer help, current news, and a quick look at the latest Guild Hall additions."), "body")
        setRows(P.WhatsNewRows())
        Theme.SetText(p.foot, str("WN_FOOT", "Reopen from Settings > What's new."), "help")
    end
end

function P.Run()
    if mode == "sharing" and GW.SyncCheck and GW.SyncCheck.Start then
        GW.SyncCheck.Start()
    elseif mode == "tools" and GW.SelfCheck and GW.SelfCheck.Run then
        local ok, res = pcall(GW.SelfCheck.Run)
        P.toolsResult = ok and res or {
            verdict = "fail", lines = {},
            headline = str("SC_CRASH", "The guild tools check itself hit an error. /gg caps shows the details."),
        }
        -- The self-check visits each tab; keep the panel on top.
        if panel and panel.cover and panel.cover.Raise then pcall(panel.cover.Raise, panel.cover) end
    end
    paint()
end

-- Show a view. run=true starts the check right away.
function P.Show(which, run)
    local p = build()
    if not p then return false end
    mode = which or "whatsnew"
    if GW.Walkthrough and GW.Walkthrough.Hide then GW.Walkthrough.Hide() end
    if GW.SyncCheck then GW.SyncCheck.OnChange = function() if mode == "sharing" then paint() end end end
    p.cover:Show()
    if p.cover.Raise then pcall(p.cover.Raise, p.cover) end
    if run then P.Run() else paint() end
    if mode == "whatsnew" then P.MarkWhatsNewSeen() end
    return true
end

function P.Hide()
    if GW.SyncCheck then GW.SyncCheck.OnChange = nil end
    if panel and panel.cover then panel.cover:Hide() end
end

function P.IsShown()
    return panel ~= nil and panel.cover:IsShown() and true or false
end

function P.Mode() return mode end
function P._Built() return panel ~= nil end
function P._Panel() return panel end

-- What's new: once per version, account-wide, outside settings.
function P.WhatsNewSeen()
    if not (GW.Storage and GW.Storage.Init) then return true end
    GW.Storage.Init()
    return GW.Storage.account.whatsNewSeen == GW.VERSION
end

function P.MarkWhatsNewSeen()
    if not (GW.Storage and GW.Storage.Init) then return end
    GW.Storage.Init()
    GW.Storage.account.whatsNewSeen = GW.VERSION
end

-- Called by Shell.ShowNow after the tour check. New installs see the
-- tour instead (and this note is marked seen); updaters see the note.
function P.MaybeShowWhatsNew()
    if P.WhatsNewSeen() then return false end
    if GW.Walkthrough and GW.Walkthrough.IsShown and GW.Walkthrough.IsShown() then
        P.MarkWhatsNewSeen()
        return false
    end
    return P.Show("whatsnew")
end
