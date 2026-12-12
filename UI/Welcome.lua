-- Guild Gate — welcome greeter card, greeter prompt and the officers'
-- card editor (0.1.0-alpha.38). Our own frames (never a native window),
-- each built the first time it is needed. Nothing here ticks while
-- hidden; the only delays are one-shot (a join, a prompt's auto-hide).
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local Welcome = {}
GW.Welcome = Welcome

Welcome.TIP_ROWS = 6
Welcome.PROMPT_HOLD = 45
Welcome.MAX_QUEUE = 3

local function L() return GW.L or {} end
local function str(k, fb) return L()[k] or fb end
local function D() return GW.Data and GW.Data.Welcome end

local function after(sec, fn)
    if GW.Compat and GW.Compat.After then GW.Compat.After(sec, fn) else fn() end
end

local function inCombat()
    return GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() and true or false
end

local function paintPanel(f)
    if GW.Lita and GW.Lita.PaintInset then
        GW.Lita.PaintInset(f)
    elseif Theme.ApplyInset then
        Theme.ApplyInset(f)
    end
    if GW.Lita and GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(f) end
end

local function uiParent() return rawget(_G, "UIParent") end

---------------------------------------------------------------------------
-- The card
---------------------------------------------------------------------------
local card, editor, draftCard

local function buildCard()
    if card then return card end
    if not CreateFrame then return nil end
    local f = CreateFrame("Frame", nil, uiParent())
    f:SetSize(560, 470)
    f:SetPoint("CENTER", uiParent(), "CENTER", 0, 40)
    if f.SetFrameStrata then f:SetFrameStrata("DIALOG") end
    if f.EnableMouse then f:EnableMouse(true) end
    if f.SetClampedToScreen then pcall(f.SetClampedToScreen, f, true) end
    paintPanel(f)

    local glow = f:CreateTexture(nil, "ARTWORK")
    if glow.SetTexture then pcall(glow.SetTexture, glow, Theme.Icon("glow_soft")) end
    if glow.SetBlendMode then pcall(glow.SetBlendMode, glow, "ADD") end
    glow:SetSize(420, 70)
    glow:SetPoint("TOP", f, "TOP", 0, -14)
    if glow.SetAlpha then glow:SetAlpha(0.35) end

    f.title = Theme.CreateFontString(f, "OVERLAY", "title")
    Theme.SetTextColor(f.title, Theme.Color.goldBright or Theme.Color.gold)
    f.title:SetPoint("TOP", f, "TOP", 0, -26)
    f.title:SetWidth(500)
    if f.title.SetJustifyH then f.title:SetJustifyH("CENTER") end
    if f.title.SetWordWrap then f.title:SetWordWrap(false) end

    local rule = GW.Lita and GW.Lita.GoldDivider and GW.Lita.GoldDivider(f, 6)
    if rule then
        rule:SetPoint("TOPLEFT", 34, -58)
        rule:SetPoint("TOPRIGHT", -34, -58)
    end

    f.msg = C.Label(f, "", "body", Theme.Color.white)
    f.msg:SetPoint("TOPLEFT", 40, -74)
    f.msg:SetWidth(480)
    if f.msg.SetJustifyH then f.msg:SetJustifyH("CENTER") end
    if f.msg.SetWordWrap then f.msg:SetWordWrap(true) end
    if f.msg.SetMaxLines then pcall(f.msg.SetMaxLines, f.msg, 4) end
    if f.msg.SetHeight then f.msg:SetHeight(66) end
    if f.msg.SetJustifyV then pcall(f.msg.SetJustifyV, f.msg, "TOP") end

    f.by = C.Label(f, "", "help", Theme.Color.gold)
    f.by:SetPoint("TOP", f.msg, "BOTTOM", 0, -2)
    f.by:SetWidth(480)
    if f.by.SetJustifyH then f.by:SetJustifyH("CENTER") end

    f.tipsHead = C.Label(f, str("WEL_TIPS_HEAD", "Starter tips"), "section", Theme.Color.gold)
    f.tipsHead:SetPoint("TOPLEFT", 40, -168)

    f.rows = {}
    local i
    for i = 1, Welcome.TIP_ROWS do
        local gem = f:CreateTexture(nil, "ARTWORK")
        gem:SetSize(14, 14)
        if gem.SetTexture then pcall(gem.SetTexture, gem, Theme.Icon("tip_gem")) end
        gem:SetPoint("TOPLEFT", 42, -194 - (i - 1) * 38)
        local t = C.Label(f, "", "body", Theme.Color.white)
        t:SetPoint("TOPLEFT", gem, "TOPRIGHT", 10, 2)
        t:SetWidth(452)
        if t.SetJustifyH then t:SetJustifyH("LEFT") end
        if t.SetWordWrap then t:SetWordWrap(true) end
        if t.SetMaxLines then pcall(t.SetMaxLines, t, 2) end
        if t.SetJustifyV then pcall(t.SetJustifyV, t, "TOP") end
        if t.SetHeight then t:SetHeight(34) end
        f.rows[i] = { gem = gem, text = t }
    end

    f.open = C.Button(f, str("WEL_OPEN", "Open Guild Gate"), 170, 26, function()
        local toHall = card and card._hall
        Welcome.HideCard()
        if GW.Shell and GW.Shell.Show then GW.Shell.Show() end
        if toHall and GW.Shell and GW.Shell.ShowTab then pcall(GW.Shell.ShowTab, "hall") end
    end, "blue")
    f.open:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -8, 20)
    f.ok = C.Button(f, str("WEL_GOT_IT", "Got it"), 170, 26, function()
        Welcome.HideCard()
    end)
    f.ok:SetPoint("BOTTOMLEFT", f, "BOTTOM", 8, 20)
    f:Hide()
    card = f
    return f
end

local function paintCard()
    if not card then return end
    local Wd = D()
    local c = Wd and Wd.Card(draftCard) or { title = "", msg = "", tips = {} }
    Theme.SetText(card.title, c.title or "", "title")
    Theme.SetText(card.msg, c.msg or "", "body")
    if c.custom and c.by then
        Theme.SetText(card.by, string.format(str("WEL_FROM_FMT", "— %s, for the officers"), c.by), "help")
    else
        Theme.SetText(card.by, "", "help")
    end
    local i
    card._hall = false
    for i = 1, #card.rows do
        local r, tip = card.rows[i], c.tips[i]
        if tip and tip.hall then card._hall = true end
        C.SetShown(r.gem, tip ~= nil)
        Theme.SetText(r.text, tip and tip.text or "", "body")
        if tip then Theme.SetTextColor(r.text, (tip.officer or tip.hall) and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.white) end
    end
end

function Welcome.ShowCard(draft)
    if inCombat() then
        Welcome._afterCombat = true
        Welcome._cardAfterCombat = true
        return false, "combat"
    end
    local f = buildCard()
    if not f then return false end
    draftCard = draft
    paintCard()
    f:Show()
    if f.Raise then pcall(f.Raise, f) end
    Welcome._shown = (Welcome._shown or 0) + 1
    return true
end

function Welcome.HideCard()
    if card then card:Hide() end
    if draftCard and editor then editor:Show() end
    draftCard = nil
end
function Welcome.CardShown() return card ~= nil and card:IsShown() and true or false end
function Welcome._Card() return card end

---------------------------------------------------------------------------
-- Greeter prompt: "<Name> joined the guild." [Say welcome] [Not now]
---------------------------------------------------------------------------
local prompt, queue, token, noticed = nil, {}, 0, {}

local function buildPrompt()
    if prompt then return prompt end
    if not CreateFrame then return nil end
    local f = CreateFrame("Frame", nil, uiParent())
    f:SetSize(440, 92)
    f:SetPoint("TOP", uiParent(), "TOP", 0, -210)
    if f.SetFrameStrata then f:SetFrameStrata("HIGH") end
    if f.EnableMouse then f:EnableMouse(true) end
    paintPanel(f)
    f.head = Theme.CreateFontString(f, "OVERLAY", "section")
    Theme.SetTextColor(f.head, Theme.Color.goldBright or Theme.Color.gold)
    f.head:SetPoint("TOP", f, "TOP", 0, -16)
    f.head:SetWidth(400)
    if f.head.SetJustifyH then f.head:SetJustifyH("CENTER") end
    if f.head.SetWordWrap then f.head:SetWordWrap(false) end
    f.say = C.Button(f, str("WEL_SAY", "Say welcome"), 150, 26, function()
        local name = f._name
        local Wd = D()
        if name and Wd then
            local ok, why = Wd.SayWelcome(name)
            if not ok and why == "combat" then
                GW.Print(str("WEL_CHAT_COMBAT", "You can send a welcome after combat."))
                return
            end
            if not ok and why == "unavailable" then GW.Print(str("WEL_CHAT_UNAVAILABLE", "Guild chat isn't available right now.")) end
        end
        Welcome.NextPrompt()
    end, "blue")
    f.say:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 16)
    f.skip = C.Button(f, str("WEL_NOT_NOW", "Not now"), 150, 26, function()
        Welcome.NextPrompt()
    end)
    f.skip:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 16)
    f:Hide()
    prompt = f
    return f
end

local function showPrompt(name)
    local f = buildPrompt()
    if not f then return false end
    f._name = name
    Theme.SetText(f.head, string.format(str("WEL_JOINED_FMT", "%s joined the guild."), name), "section")
    f:Show()
    token = token + 1
    local mine = token
    after(Welcome.PROMPT_HOLD, function()
        if mine == token and prompt and prompt:IsShown() then Welcome.NextPrompt() end
    end)
    return true
end

function Welcome.Greet(name)
    if GW.Compat and GW.Compat.Plain then name = GW.Compat.Plain(name) end
    if type(name) ~= "string" or name == "" or #name > 48 or name:find("[%c|]") then return false, "bad" end
    if not (GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()) then return false, "no-guild" end
    if noticed[string.lower(name)] then return false, "already" end
    if GW.Storage and GW.Storage.Get and GW.Storage.Get("greeter", true) == false then return false, "off" end
    noticed[string.lower(name)] = true
    if prompt and prompt:IsShown() then
        if #queue < Welcome.MAX_QUEUE then queue[#queue + 1] = name end
        return true, "queued"
    end
    if inCombat() then
        if #queue < Welcome.MAX_QUEUE then queue[#queue + 1] = name end
        Welcome._afterCombat = true
        return true, "queued"
    end
    return showPrompt(name)
end

function Welcome.NextPrompt()
    if prompt then prompt:Hide() end
    token = token + 1
    local name = table.remove(queue, 1)
    if name and not inCombat() then return showPrompt(name) end
    if name then table.insert(queue, 1, name) end
    return false
end

function Welcome.PromptShown() return prompt ~= nil and prompt:IsShown() and true or false end
function Welcome._Prompt() return prompt end
function Welcome._Queue() return queue end

---------------------------------------------------------------------------
-- Officers' editor
---------------------------------------------------------------------------
local function buildEditor()
    if editor then return editor end
    local host = (GW.Shell and GW.Shell.GetFrame and GW.Shell.GetFrame()) or uiParent()
    local f = CreateFrame("Frame", nil, host)
    f:SetSize(600, 470)
    f:SetPoint("CENTER", host, "CENTER", 0, 0)
    if f.SetFrameStrata then f:SetFrameStrata("FULLSCREEN_DIALOG") end
    if f.SetFrameLevel then pcall(f.SetFrameLevel, f, 90) end
    if f.EnableMouse then f:EnableMouse(true) end
    paintPanel(f)
    local head = C.Label(f, str("WEL_EDIT_HEAD", "Welcome card"), "section", Theme.Color.gold)
    head:SetPoint("TOP", 0, -18)
    local help = C.Label(f, str("WEL_EDIT_HELP", "New members see this once, when they join. Guild Gate's own starter tips follow yours."), "help", Theme.Color.white)
    help:SetPoint("TOPLEFT", 28, -44)
    help:SetWidth(544)
    if help.SetWordWrap then help:SetWordWrap(true) end
    local mcap = C.Label(f, str("WEL_EDIT_MSG", "Welcome note"), "help", Theme.Color.gold)
    mcap:SetPoint("TOPLEFT", 28, -78)
    f.msg = C.EditBox(f, 544, 56, D() and D().MAX_MSG or 240)
    f.msg:SetPoint("TOPLEFT", 28, -96)
    if f.msg.SetMultiLine then f.msg:SetMultiLine(true) end
    local tcap = C.Label(f, str("WEL_EDIT_TIPS", "Your tips (up to five)"), "help", Theme.Color.gold)
    tcap:SetPoint("TOPLEFT", 28, -164)
    f.tips = {}
    local i
    for i = 1, 5 do
        local eb = C.EditBox(f, 544, 24, D() and D().MAX_TIP or 90)
        eb:SetPoint("TOPLEFT", 28, -182 - (i - 1) * 32)
        f.tips[i] = eb
    end
    f.err = C.Label(f, "", "help", Theme.Color.gold)
    f.err:SetPoint("BOTTOMLEFT", 28, 54)
    f.err:SetWidth(544)
    f.preview = C.Button(f, str("WEL_PREVIEW", "Preview"), 110, 26, function()
        -- Preview the unsaved fields, without publishing them.
        local tips, j = {}, nil
        for j = 1, 5 do
            local t = D().Clean(f.tips[j]:GetText(), D().MAX_TIP)
            if t ~= "" then tips[#tips + 1] = t end
        end
        local draft = { rev = 1, by = GW.Compat.GetPlayerName(), msg = D().Clean(f.msg:GetText(), D().MAX_MSG), tips = tips }
        f:Hide()
        Welcome.ShowCard(draft)
    end)
    f.preview:SetPoint("BOTTOMLEFT", 28, 18)
    f.default = C.Button(f, str("WEL_USE_DEFAULT", "Use default"), 120, 26, function()
        f.msg:SetText("")
        local j
        for j = 1, 5 do f.tips[j]:SetText("") end
    end)
    f.default:SetPoint("LEFT", f.preview, "RIGHT", 10, 0)
    f.cancel = C.Button(f, L().CANCEL or (GW.L.UI_77DFD2135F4D or "Cancel"), 110, 26, function() f:Hide() end)
    f.cancel:SetPoint("BOTTOMRIGHT", -28, 18)
    f.save = C.Button(f, str("WEL_SAVE", "Save and share"), 150, 26, function()
        Welcome.SaveEditor()
    end, "blue")
    f.save:SetPoint("RIGHT", f.cancel, "LEFT", -10, 0)
    f:Hide()
    editor = f
    return f
end

function Welcome.OpenEditor()
    if not (GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()) then
        GW.Print(str("WEL_ONLY_OFFICERS", "Only officers can change the welcome card."))
        return false
    end
    local f = buildEditor()
    if not f then return false end
    local raw = D() and D().Raw() or {}
    f.msg:SetText(raw.msg or "")
    local i
    for i = 1, 5 do f.tips[i]:SetText((raw.tips or {})[i] or "") end
    Theme.SetText(f.err, "", "help")
    f:Show()
    if f.Raise then pcall(f.Raise, f) end
    return true
end

function Welcome.SaveEditor()
    local f = editor
    if not f then return false end
    local tips, i = {}, nil
    for i = 1, 5 do tips[i] = f.tips[i]:GetText() or "" end
    local ok, why = D().Save(f.msg:GetText() or "", tips)
    if ok then
        f:Hide()
        GW.Print(str("WEL_SAVED", "Welcome card saved and shared with the guild."))
        if Welcome.CardShown() then paintCard() end
        return true
    end
    Theme.SetText(f.err, tostring(why or ""), "help")
    return false
end

function Welcome._Editor() return editor end

---------------------------------------------------------------------------
-- Events: who joined
---------------------------------------------------------------------------
local wasGuildless, started = false, false

local function guildKey()
    return GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey() or nil
end

-- Show my card once the guild is known, a few seconds after the join.
function Welcome.TryShowMine()
    local Wd = D()
    if not (Wd and Wd.Pending()) then return false end
    local key = guildKey()
    if not key then
        -- The guild's name can lag the join by a few seconds; try a
        -- few more times, then wait for the next login.
        Welcome._tries = (Welcome._tries or 0) + 1
        if Welcome._tries <= 3 then after(10, function() Welcome.TryShowMine() end) end
        return false
    end
    Welcome._tries = 0
    if Wd.Seen(key) then Wd.SetPending(false); return false end
    local ok = Welcome.ShowCard()
    if ok then Wd.MarkSeen(key) end
    return ok
end

function Welcome.OnSelfJoined()
    local Wd = D()
    if not Wd or Wd.Pending() then return end
    Wd.SetPending(true)
    if GW.Compat and GW.Compat.RequestRoster then pcall(GW.Compat.RequestRoster) end
    after(Wd.SHOW_DELAY, function() Welcome.TryShowMine() end)
end

function Welcome.OnSystemMessage(msg)
    local Wd = D()
    if not Wd then return end
    local name = Wd.ParseJoin(msg)
    if not name then return end
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    local short = me and me:match("^([^%-]+)") or me
    if me and (string.lower(name) == string.lower(me) or string.lower(name) == string.lower(short or "")) then
        Wd.NoteJoin(name)
        Welcome.OnSelfJoined()
        return
    end
    Wd.NoteJoin(name)
    Welcome.Greet(name)
end

function Welcome.Init()
    if started then return end
    started = true
    GW.Events.On("CHAT_MSG_SYSTEM", function(_, msg) Welcome.OnSystemMessage(msg) end, "welcome")
    GW.Events.On("PLAYER_GUILD_UPDATE", function()
        local inG = GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()
        if inG and wasGuildless then
            wasGuildless = false
            Welcome.OnSelfJoined()
        elseif not inG then
            -- Don't carry a card, prompt or pending self-join into a
            -- different guild.
            Welcome._Reset()
            if D() then D().SetPending(false) end
            wasGuildless = true
        end
        -- The one-shot join delay shows the card, not this event.
    end, "welcome")
    GW.Events.On("PLAYER_REGEN_ENABLED", function()
        if not Welcome._afterCombat then return end
        Welcome._afterCombat = false
        if D() and D().Pending() then
            Welcome.TryShowMine()
        elseif Welcome._cardAfterCombat then
            Welcome.ShowCard()
        end
        Welcome._cardAfterCombat = false
        if not Welcome.PromptShown() and #queue > 0 then Welcome.NextPrompt() end
    end, "welcome")
    GW.Events.On("GW_WELCOME", function()
        if Welcome.CardShown() then paintCard() end
    end, "welcome")
end

-- Called a few seconds after login: not in a guild yet means a guild
-- that appears later this session is a fresh join. A join noted just
-- before a reload still gets its card.
function Welcome.AfterLogin()
    local inG = GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()
    if not inG then wasGuildless = true end
    if inG then Welcome.TryShowMine() end
end

function Welcome._Reset()
    if card then card:Hide() end
    if prompt then prompt:Hide() end
    if editor then editor:Hide() end
    queue, token, wasGuildless, noticed = {}, token + 1, false, {}
    draftCard = nil
    Welcome._afterCombat, Welcome._cardAfterCombat, Welcome._tries = false, false, 0
end

-- Listen from load: a join can happen any time (cheap handlers only).
Welcome.Init()
