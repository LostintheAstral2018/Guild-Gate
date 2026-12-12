-- Guild Gate — Home: header banner (live tabard, guild name,
-- motto, castle art) and a 2x2 grid of gold-bordered cards.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Home = {}
GW.Home = Home

Theme.Style.sanctumHomeTitle = { size = 28, inherit = "GameFontNormalLarge", forceSize = true }
Theme.Style.sanctumHomeHeader = { size = 17, inherit = "GameFontNormalLarge", forceSize = true }
Theme.Style.sanctumHomeBody = { size = 15, inherit = "GameFontHighlight", forceSize = true }

local function playFeedback()
    if GW.Compat and GW.Compat.PlayUISound then
        GW.Compat.PlayUISound()
    end
end

local function refreshHomeAndShell(ui)
    Home.Refresh(ui)
    if GW.Shell and GW.Shell.Refresh then GW.Shell.Refresh() end
end

local function raiseAbove(btn, hit)
    if not btn then return end
    local lvl = 5
    if hit and hit.GetFrameLevel then
        local ok, v = pcall(hit.GetFrameLevel, hit)
        if ok and type(v) == "number" then lvl = v + 2 end
    end
    if btn.SetFrameLevel then pcall(btn.SetFrameLevel, btn, lvl) end
    if btn.Raise then pcall(btn.Raise, btn) end
end

local function iconBtn(parent, iconName, tip, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(18, 18)
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    if tex.SetTexture then pcall(tex.SetTexture, tex, Theme.Icon(iconName)) end
    -- Frameless: a soft gold ADD glow on hover, never a lit square
    -- behind the glyph (icons never sit in boxes).
    local hi = b:CreateTexture(nil, "HIGHLIGHT")
    hi:SetPoint("TOPLEFT", -5, 5)
    hi:SetPoint("BOTTOMRIGHT", 5, -5)
    if hi.SetTexture then pcall(hi.SetTexture, hi, Theme.Icon("glow_soft")) end
    if hi.SetBlendMode then pcall(hi.SetBlendMode, hi, "ADD") end
    b:SetScript("OnClick", onClick)
    if tip and C.SetTooltip then C.SetTooltip(b, tip) end
    return b
end


local function place(region, rect, origin)
    if not region or not rect then return end
    if GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(region, region:GetParent(), rect, origin)
    end
end

local function sanctumCard(parent, title, icon)
    local card = C.JewelCard(parent, title, icon)
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(card, title == "" and 14 or nil) end
    return card
end

local function viewTab(parent, label, tab)
    local button = C.Button(parent, label, 76, 18, function()
        if GW.Shell and GW.Shell.ShowTab then GW.Shell.ShowTab(tab) end
    end, "purple")
    button:SetPoint("TOPRIGHT", -20, -15)
    raiseAbove(button, parent.hdrStrip)
    if parent.title then
        parent.title:SetPoint("RIGHT", button, "LEFT", -6, 0)
    end
    return button
end

local function currentCardRecord(ui, row, record, store)
    if record and row._guildKey and row._guildKey == GW.Identity.GuildKey() then
        local current = store.Get(record.id)
        if current and current.rev == record.rev then return current end
    end
    refreshHomeAndShell(ui)
end

function Home.Create(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local ui = { root = f }
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local host = R and R.host

    -- Leave the hall visible above a dedicated message for unguilded characters.
    ui.empty = CreateFrame("Frame", nil, f)
    ui.empty:SetPoint("CENTER", 0, -43)
    ui.empty:SetSize(math.min(480, (host and host.w or 500) - 24), 148)
    if GW.Lita and GW.Lita.HomePanel then GW.Lita.HomePanel(ui.empty) end
    local emptyIcon = ui.empty:CreateTexture(nil, "ARTWORK")
    emptyIcon:SetTexture(Theme.Icon("nav_hall"))
    emptyIcon:SetSize(36, 36)
    emptyIcon:SetPoint("TOP", 0, -12)
    ui.emptyTitle = C.Label(ui.empty, L.NO_GUILD_TITLE or "", "sanctumHomeHeader", Theme.Color.goldBright)
    ui.emptyTitle:SetPoint("TOPLEFT", 20, -49)
    ui.emptyTitle:SetPoint("TOPRIGHT", -20, -49)
    ui.emptyTitle:SetJustifyH("CENTER")
    ui.emptyBody = C.Label(ui.empty, (GW.L.UI_E1EF278C2236 or "Join or create a guild in World of Warcraft. Your guild’s members, message, and activities will appear here."), "sanctumHomeBody", Theme.Color.white)
    ui.emptyBody:SetPoint("TOPLEFT", ui.emptyTitle, "BOTTOMLEFT", 0, -9)
    ui.emptyBody:SetPoint("TOPRIGHT", ui.emptyTitle, "BOTTOMRIGHT", 0, -9)
    ui.emptyBody:SetJustifyH("CENTER")
    ui.emptyBody:SetWordWrap(true)
    C.SetShown(ui.empty, false)

    -- The shell paints a continuous backdrop; this holds only the live guild details.
    ui.banner = CreateFrame("Frame", nil, f)
    place(ui.banner, R and R.banner, host)
    if not (R and R.banner) then
        ui.banner:SetPoint("TOPLEFT", 0, 0)
        ui.banner:SetPoint("TOPRIGHT", 0, 0)
        ui.banner:SetHeight(90)
    end

    local identityShade = ui.banner:CreateTexture(nil, "BACKGROUND")
    identityShade:SetTexture(Theme.Media("sanctum_hero_shade"))
    identityShade:SetPoint("TOPLEFT", 0, 4)
    identityShade:SetPoint("BOTTOMRIGHT", ui.banner, "BOTTOM", 80, 5)
    identityShade:SetAlpha(0.86)
    ui.headerEmblem = Theme.CreateGuildEmblem(ui.banner, {
        kind = "hanging", size = 112, width = 92, height = 112,
    })
    if R and R.bannerEmblem and R.banner and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(ui.headerEmblem, ui.banner, R.bannerEmblem, R.banner)
    else
        ui.headerEmblem:SetPoint("TOPLEFT", 12, -4)
        ui.headerEmblem:SetSize(64, 84)
    end
    if C.SetTooltip then C.SetTooltip(ui.headerEmblem, L.TIP_EMBLEM) end

    ui.guildName = C.Label(ui.banner, "", "sanctumHomeTitle", Theme.Color.white)
    if R and R.bannerName and R.banner and GW.Layout then
        GW.Layout.ApplyPoint(ui.guildName, ui.banner, R.bannerName, R.banner)
    else
        ui.guildName:SetPoint("TOPLEFT", ui.headerEmblem, "TOPRIGHT", 14, -12)
    end
    if ui.guildName.SetJustifyH then ui.guildName:SetJustifyH("LEFT") end
    if ui.guildName.SetJustifyV then ui.guildName:SetJustifyV("MIDDLE") end
    if ui.guildName.SetMaxLines then ui.guildName:SetMaxLines(1) end
    if ui.guildName.SetWordWrap then ui.guildName:SetWordWrap(false) end
    ui.bannerOnline = C.Label(ui.banner, "", "sanctumHomeBody", Theme.Color.white)
    ui.bannerOnline:SetPoint("TOPLEFT", ui.guildName, "BOTTOMLEFT", 16, -3)
    ui.onlineDot = ui.banner:CreateTexture(nil, "OVERLAY")
    ui.onlineDot:SetTexture(Theme.Media("glow_round"))
    ui.onlineDot:SetSize(12, 12)
    ui.onlineDot:SetPoint("RIGHT", ui.bannerOnline, "LEFT", -4, 0)
    if ui.onlineDot.SetVertexColor then ui.onlineDot:SetVertexColor(0.45, 1, 0.38, 1) end

    ui.infoText = C.Label(ui.banner, "", "help", Theme.Color.gold)
    if R and R.bannerMotto and R.banner and GW.Layout then
        GW.Layout.ApplyPoint(ui.infoText, ui.banner, R.bannerMotto, R.banner)
        if GW.Layout.ApplyTextBox then GW.Layout.ApplyTextBox(ui.infoText, R.bannerMotto) end
    else
        ui.infoText:SetPoint("TOPLEFT", ui.guildName, "BOTTOMLEFT", 0, -4)
    end
    if ui.infoText.SetJustifyH then ui.infoText:SetJustifyH("LEFT") end

    ui.quick = sanctumCard(f, "", nil)
    ui.quickFiligree = ui.quick:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-4))
    ui.quickFiligree:SetTexture(Theme.Media("sanctum_interlace"))
    ui.quickFiligree:SetPoint("TOPLEFT", 3, 3)
    ui.quickFiligree:SetPoint("BOTTOMRIGHT", -3, -3)
    ui.quickLabel = C.Label(ui.quick, (GW.L.UI_C40810F5C31D or "Quick Actions"), "sanctumHomeBody", Theme.Color.goldBright)
    ui.quickLabel:SetPoint("LEFT", 18, 0)
    ui.quickInvite = C.Button(ui.quick, (GW.L.UI_B136609F0684 or "Invite"), 94, 28, function()
        if GW.Permissions.CanGuildInvite() and GW.Shell and GW.Shell.OpenInvite then
            GW.Shell.OpenInvite()
        end
    end, "purple")
    ui.quickChat = C.Button(ui.quick, (GW.L.UI_EB4D34ECF7DD or "Guild Chat"), 106, 28, function()
        if GW.Compat and GW.Compat.IsInGuild() and GW.Compat.OpenGuildChat then
            GW.Compat.OpenGuildChat()
        end
    end, "purple")
    ui.quickChat:SetPoint("LEFT", ui.quickInvite, "RIGHT", 8, 0)
    ui.quickMine = C.Button(ui.quick, (GW.L.UI_6A33A6734175 or "My Activities"), 148, 28, function()
        if GW.Activities then GW.Activities.OpenMine() end
    end, "purple")
    ui.quickMine:SetPoint("LEFT", ui.quickChat, "RIGHT", 8, 0)
    local function actionIcon(button, asset)
        if not button.label then return end
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetTexture(Theme.Icon(asset))
        icon:SetSize(18, 18)
        icon:SetPoint("RIGHT", button.label, "LEFT", -4, 0)
    end
    actionIcon(ui.quickInvite, "act_invite")
    actionIcon(ui.quickChat, "act_chat")
    actionIcon(ui.quickMine, "act_calendar")

    ui.cardMotd = sanctumCard(f, L.CARD_MOTD or "Guild Message", "card_motd")
    place(ui.cardMotd, R and R.cardMotd, host)
    ui.motdTitle = ui.cardMotd.title
    Theme.SetText(ui.motdTitle, L.CARD_MOTD or "Guild Message", "sanctumHomeHeader")
    Theme.SetTextColor(ui.motdTitle, Theme.Color.goldBright)
    ui.motdInset = ui.cardMotd
    local painting = ui.cardMotd:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-4))
    painting:SetTexture(Theme.Media("approved_motd_art"))
    painting:SetPoint("TOPLEFT", ui.cardMotd, "TOP", 32, -6)
    painting:SetPoint("BOTTOMRIGHT", ui.cardMotd, "BOTTOMRIGHT", -6, 6)
    local ink = ui.cardMotd:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-3))
    ink:SetTexture(Theme.Media("sanctum_row_shade"))
    ink:SetPoint("TOPLEFT", 6, -6)
    ink:SetPoint("BOTTOMRIGHT", -6, 6)
    ui.motdText = C.Label(ui.cardMotd.body, "", "sanctumHomeBody", Theme.Color.white)
    ui.motdText:SetPoint("TOPLEFT", 4, -4)
    ui.motdText:SetPoint("BOTTOMRIGHT", -28, 2)
    if ui.motdText.SetWordWrap then ui.motdText:SetWordWrap(true) end
    if ui.motdText.SetJustifyV then ui.motdText:SetJustifyV("TOP") end
    if ui.motdText.SetJustifyH then ui.motdText:SetJustifyH("LEFT") end
    if ui.motdText.SetMaxLines then pcall(ui.motdText.SetMaxLines, ui.motdText, 10) end

    ui.motdEdit = C.EditBox(ui.cardMotd.body, 200, 60, 500)
    ui.motdEdit:SetPoint("TOPLEFT", 4, -2)
    ui.motdEdit:SetPoint("BOTTOMRIGHT", -8, 22)
    C.SetShown(ui.motdEdit, false)
    ui.motdSave = C.Button(ui.cardMotd.body, L.SAVE or "Save", 64, 18, function()
        local text = ui.motdEdit:GetText() or ""
        if GW.Data and GW.Data.Guild and GW.Data.Guild.SetMOTD then
            local ok = GW.Data.Guild.SetMOTD(text)
            if ok then ui._editingMOTD = false
            elseif GW.Print then GW.Print(L.MOTD_FAILED or "The game did not accept that message.") end
        end
        Home.Refresh(ui)
    end)
    ui.motdSave:SetPoint("BOTTOMRIGHT", -4, 2)
    C.SetShown(ui.motdSave, false)
    ui.motdCancel = C.Button(ui.cardMotd.body, L.CANCEL or "Cancel", 64, 18, function()
        ui._editingMOTD = false
        C.SetShown(ui.motdEdit, false)
        C.SetShown(ui.motdSave, false)
        C.SetShown(ui.motdCancel, false)
        C.SetShown(ui.motdText, true)
    end)
    ui.motdCancel:SetPoint("RIGHT", ui.motdSave, "LEFT", -6, 0)
    C.SetShown(ui.motdCancel, false)
    ui.motdHit = CreateFrame("Button", nil, ui.cardMotd.body)
    ui.motdHit:SetAllPoints(ui.motdText)
    ui.motdHit:SetScript("OnClick", function()
        if not ui._canEditMOTD then return end
        ui._editingMOTD = true
        C.SetShown(ui.motdText, false)
        C.SetShown(ui.motdEdit, true)
        C.SetShown(ui.motdSave, true)
        C.SetShown(ui.motdCancel, true)
        if ui.motdEdit.SetFocus then ui.motdEdit:SetFocus() end
    end)
    ui.motdHint = C.Label(ui.cardMotd.body, "", "help", Theme.Color.dimGold)
    C.SetShown(ui.motdHint, false)
    -- Standalone bronze quill (unframed) on the MOTD card, clear of the text.
    local quill = ui.cardMotd.body:CreateTexture(nil, "ARTWORK")
    if quill.SetTexture then pcall(quill.SetTexture, quill, Theme.Icon("card_quill")) end
    quill:SetSize(28, 28)
    quill:SetPoint("BOTTOMRIGHT", ui.cardMotd.body, "BOTTOMRIGHT", -2, 2)
    ui.motdQuill = quill
    -- info edit is on the banner (motto), officer-only
    ui.infoEdit = C.EditBox(ui.banner, 280, 18, 500)
    ui.infoEdit:SetPoint("TOPLEFT", ui.infoText, "TOPLEFT", 0, 0)
    C.SetShown(ui.infoEdit, false)
    ui.infoSave = C.Button(ui.banner, L.SAVE or "Save", 56, 16, function()
        local text = ui.infoEdit:GetText() or ""
        if GW.Compat and GW.Compat.SetGuildInfoText then
            pcall(GW.Compat.SetGuildInfoText, text)
        end
        Home.Refresh(ui)
    end)
    C.SetShown(ui.infoSave, false)

    ui.cardActs = sanctumCard(f, L.CARD_ACTIVITIES or "Upcoming Activities", "act_calendar")
    place(ui.cardActs, R and R.cardActs, host)
    ui.actsTitle = ui.cardActs.title
    ui.activitiesAll = viewTab(ui.cardActs, L.VIEW_ALL or "View All", "activities")
    ui.actsEmpty = C.Label(ui.cardActs.body, L.ACTIVITIES_EMPTY or "", "help", Theme.Color.white)
    ui.actsEmpty:SetPoint("TOPLEFT", 4, -2)
    ui.actsEmpty:SetPoint("TOPRIGHT", -4, -2)
    if ui.actsEmpty.SetWordWrap then ui.actsEmpty:SetWordWrap(true) end
    -- Up to two compact activity rows (filled only when real data exists).
    ui.actRows = {}
    local ar
    for ar = 1, 2 do
        local row = CreateFrame("Frame", nil, ui.cardActs.body)
        row:SetHeight(36)
        if ar == 1 then
            row:SetPoint("TOPLEFT", 2, -2)
            row:SetPoint("TOPRIGHT", -2, -2)
        else
            row:SetPoint("TOPLEFT", ui.actRows[1], "BOTTOMLEFT", 0, -4)
            row:SetPoint("TOPRIGHT", ui.actRows[1], "BOTTOMRIGHT", 0, -4)
        end
        row.thumb = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-5))
        row.thumb:SetPoint("TOPLEFT", row, "TOP", -18, -3)
        row.thumb:SetPoint("BOTTOMRIGHT", -3, 3)
        row.thumb:SetTexCoord(0, 1, 0.10, 0.90)
        local shade = row:CreateTexture(nil, "BACKGROUND", nil, GW.ClampSublevel(-4))
        shade:SetAllPoints()
        shade:SetTexture(Theme.Media("sanctum_row_shade"))
        if GW.Lita and GW.Lita.NineSlice then
            GW.Lita.NineSlice(row, "sanctum_inner_contour", 14, 29, "BORDER", 1)
        end
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(28, 28)
        row.icon:SetPoint("LEFT", 10, 0)
        row.icon:SetTexture(Theme.Icon("act_calendar"))
        row.name = C.Label(row, "", "label", Theme.Color.white)
        row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 1)
        row.when = C.Label(row, "", "help", Theme.Color.gold)
        row.when:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
        if row.name.SetWordWrap then row.name:SetWordWrap(false) end
        if row.when.SetWordWrap then row.when:SetWordWrap(false) end
        C.SetShown(row, false)
        local hit = CreateFrame("Button", nil, row)
        hit:SetAllPoints(row)
        -- 0.1.0-alpha.33: native quest-title glow on hover.
        local rowHl = hit:CreateTexture(nil, "HIGHLIGHT")
        rowHl:SetAllPoints(row)
        Theme.NativeHighlight(rowHl, 0.50)
        hit:SetScript("OnClick", function()
            local act = currentCardRecord(ui, row, row._act, GW.Data.Activities)
            if act and GW.Calendar and GW.Calendar.ShowDetail then
                GW.Calendar.ShowDetail(act)
            end
        end)
        row.hit = hit
        row.action = C.Button(row, L.SIGN_UP or "Sign Up", 70, 18, function()
            local act = currentCardRecord(ui, row, row._act, GW.Data.Activities)
            if not act or act.state == "cancelled" then return end
            if act.approvalRequired and GW.Calendar then
                GW.Calendar.ShowDetail(act)
                return
            end
            local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
            local signed = GW.Data.Activities.IsSigned(act, me)
            if signed ~= row._signed then refreshHomeAndShell(ui); return end
            local ok, why
            if signed then
                ok, why = GW.Data.Activities.Withdraw(act.id)
            else
                ok, why = GW.Data.Activities.SignUp(act.id)
            end
            if not ok then
                if GW.Print and why and why ~= "already" then
                    GW.Print(tostring(why))
                end
            else
                playFeedback()
            end
            refreshHomeAndShell(ui)
        end)
        row.action:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        C.SetShown(row.action, false)
        raiseAbove(row.action, hit)
        ui.actRows[ar] = row
    end

    ui.cardReqs = sanctumCard(f, L.CARD_REQUESTS or "Requests", "card_requests")
    place(ui.cardReqs, R and R.cardReqs, host)
    ui.reqTitle = ui.cardReqs.title
    ui.requestsAll = viewTab(ui.cardReqs, "View All", "requests")
    ui.reqEmpty = C.Label(ui.cardReqs.body, L.NO_REQUESTS or "", "body", Theme.Color.white)
    ui.reqEmpty:SetPoint("TOPLEFT", 4, -2)
    ui.reqEmpty:SetPoint("TOPRIGHT", -4, -2)
    if ui.reqEmpty.SetWordWrap then ui.reqEmpty:SetWordWrap(true) end
    ui.reqHint = C.Label(ui.cardReqs.body, "", "help", Theme.Color.dimGold)
    C.SetShown(ui.reqHint, false)
    -- Count badge (hidden at 0)
    ui.reqBadge = CreateFrame("Frame", nil, ui.cardReqs)
    ui.reqBadge:SetSize(22, 22)
    ui.reqBadge:SetPoint("RIGHT", ui.requestsAll, "LEFT", -4, 0)
    ui.reqTitle:SetPoint("RIGHT", ui.reqBadge, "LEFT", -4, 0)
    raiseAbove(ui.reqBadge, ui.cardReqs.hdrStrip)
    -- A round amethyst glow behind the count, not a flat square tile.
    local bbg = ui.reqBadge:CreateTexture(nil, "BACKGROUND")
    if bbg.SetTexture then pcall(bbg.SetTexture, bbg, Theme.Media("glow_round")) end
    if bbg.SetVertexColor then pcall(bbg.SetVertexColor, bbg, Theme.Unpack(Theme.Color.amethystBright, 1)) end
    bbg:SetAllPoints()
    ui.reqBadgeCount = Theme.CreateFontString(ui.reqBadge, "OVERLAY", "help")
    Theme.SetText(ui.reqBadgeCount, "0", "help")
    Theme.SetTextColor(ui.reqBadgeCount, Theme.Color.white)
    ui.reqBadgeCount:SetPoint("CENTER", 0, 0)
    C.SetShown(ui.reqBadge, false)
    ui.reqRows = {}
    local rr
    for rr = 1, 2 do
        local row = CreateFrame("Frame", nil, ui.cardReqs.body)
        row:SetHeight(36)
        if rr == 1 then
            row:SetPoint("TOPLEFT", 2, -2)
            row:SetPoint("TOPRIGHT", -2, -2)
        else
            row:SetPoint("TOPLEFT", ui.reqRows[1], "BOTTOMLEFT", 0, -4)
            row:SetPoint("TOPRIGHT", ui.reqRows[1], "BOTTOMRIGHT", 0, -4)
        end
        row.name = C.Label(row, "", "label", Theme.Color.white)
        row.name:SetPoint("TOPLEFT", 4, 0)
        if row.name.SetWidth then row.name:SetWidth(300) end
        if row.name.SetWordWrap then row.name:SetWordWrap(false) end
        row.meta = C.Label(row, "", "help", Theme.Color.gold)
        row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
        C.SetShown(row, false)
        local hit = CreateFrame("Button", nil, row)
        hit:SetAllPoints(row)
        -- 0.1.0-alpha.33: native quest-title glow on hover.
        local rowHl = hit:CreateTexture(nil, "HIGHLIGHT")
        rowHl:SetAllPoints(row)
        Theme.NativeHighlight(rowHl, 0.50)
        hit:SetScript("OnClick", function()
            if GW.Shell and GW.Shell.ShowTab then GW.Shell.ShowTab("requests") end
        end)
        row.hit = hit
        row.no = iconBtn(row, "btn_deny", L.HOME_DENY or "Deny", function()
            local req = currentCardRecord(ui, row, row._req, GW.Data.Requests)
            if not req or not row._pendingName then return end
            local pending = GW.Data.Requests.FirstPending(req)
            if not pending or pending.name ~= row._pendingName then refreshHomeAndShell(ui); return end
            local ok, why = GW.Data.Requests.Deny(req.id, row._pendingName)
            if not ok and GW.Print and why then GW.Print(tostring(why)) end
            if ok then playFeedback() end
            refreshHomeAndShell(ui)
        end)
        row.no:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        row.yes = iconBtn(row, "btn_check", L.HOME_APPROVE or "Approve", function()
            local req = currentCardRecord(ui, row, row._req, GW.Data.Requests)
            if not req or not row._pendingName then return end
            local pending = GW.Data.Requests.FirstPending(req)
            if not pending or pending.name ~= row._pendingName then refreshHomeAndShell(ui); return end
            local ok, why = GW.Data.Requests.Approve(req.id, row._pendingName)
            if not ok and GW.Print and why then GW.Print(tostring(why)) end
            if ok then playFeedback() end
            refreshHomeAndShell(ui)
        end)
        row.yes:SetPoint("RIGHT", row.no, "LEFT", -4, 0)
        row.offerBtn = C.Button(row, L.HOME_OFFER or "Offer", 56, 18, function()
            local req = currentCardRecord(ui, row, row._req, GW.Data.Requests)
            if not req then return end
            local ok, why = GW.Data.Requests.Offer(req.id)
            if not ok and GW.Print and why and why ~= "already" then
                GW.Print(tostring(why))
            end
            if ok then playFeedback() end
            refreshHomeAndShell(ui)
        end)
        row.offerBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        row.withdrawBtn = C.Button(row, L.REQ_WITHDRAW_SHORT or "Withdraw", 70, 18, function()
            local req = currentCardRecord(ui, row, row._req, GW.Data.Requests)
            if not req then return end
            local ok, why = GW.Data.Requests.WithdrawOffer(req.id)
            if not ok and GW.Print and why then GW.Print(tostring(why)) end
            if ok then playFeedback() end
            refreshHomeAndShell(ui)
        end)
        row.withdrawBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        C.SetShown(row.yes, false)
        C.SetShown(row.no, false)
        C.SetShown(row.offerBtn, false)
        C.SetShown(row.withdrawBtn, false)
        raiseAbove(row.yes, hit)
        raiseAbove(row.no, hit)
        raiseAbove(row.offerBtn, hit)
        raiseAbove(row.withdrawBtn, hit)
        ui.reqRows[rr] = row
    end

    ui.cardOnl = sanctumCard(f, L.CARD_ONLINE or "Online Members", "card_online")
    place(ui.cardOnl, R and R.cardOnl, host)
    ui.onlineTitle = ui.cardOnl.title
    ui.membersAll = viewTab(ui.cardOnl, "View All", "members")
    local listW = (R and R.onlineList and R.onlineList.w) or 300
    local listH = (R and R.onlineList and R.onlineList.h) or 88
    local function onlineCols(row)
        local rowW = (row and row.GetWidth and row:GetWidth())
            or (ui.onlineList and ui.onlineList.GetRowWidth and ui.onlineList:GetRowWidth())
            or ((listW or 300) - 32)
        local scale = (Theme.GetTextScale and Theme.GetTextScale()) or 1
        if GW.Layout and GW.Layout.FitOnlineColumns then
            return GW.Layout.FitOnlineColumns(rowW, scale)
        end
        -- Conservative fallback that always keeps level + zone on the row.
        local lvW = math.max(24, math.floor(28 * scale + 0.5))
        local nameW = math.floor((rowW - 40 - lvW) * 0.45)
        local zoneW = (rowW - 40 - lvW) - nameW
        return { pad = 8, icon = 2, name = 22, nameW = nameW, level = 22 + nameW + 6, levelW = lvW, zone = 22 + nameW + lvW + 12, zoneW = zoneW }
    end
    local function placeOnline(row)
        if ui.onlineTwoColumns then
            local width = math.max(108, row:GetWidth())
            local labels = width - 49
            row.icon:ClearAllPoints()
            row.icon:SetPoint("LEFT", 4, 0)
            row.name:ClearAllPoints()
            row.name:SetPoint("TOPLEFT", 25, -3)
            row.name:SetWidth(labels)
            row.level:ClearAllPoints()
            row.level:SetPoint("TOPRIGHT", -5, -3)
            row.level:SetWidth(19)
            row.level:SetJustifyH("CENTER")
            row.zone:ClearAllPoints()
            row.zone:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 11, -1)
            row.zone:SetWidth(width - 39)
            row.dot:ClearAllPoints()
            row.dot:SetPoint("LEFT", row.zone, "LEFT", -10, 0)
            return
        end
        local c = onlineCols(row)
        if row.icon then
            row.icon:ClearAllPoints()
            row.icon:SetPoint("LEFT", c.icon or 2, 0)
        end
        if row.name then
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", c.name, 0)
            if row.name.SetWidth then row.name:SetWidth(c.nameW) end
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
        end
        if row.level then
            row.level:ClearAllPoints()
            row.level:SetPoint("LEFT", c.level, 0)
            if row.level.SetWidth then row.level:SetWidth(c.levelW) end
            if row.level.SetWordWrap then row.level:SetWordWrap(false) end
            if row.level.SetJustifyH then row.level:SetJustifyH("CENTER") end
        end
        if row.zone then
            row.zone:ClearAllPoints()
            row.zone:SetPoint("LEFT", c.zone, 0)
            if row.zone.SetWidth then row.zone:SetWidth(c.zoneW) end
            if row.zone.SetWordWrap then row.zone:SetWordWrap(false) end
        end
        if row.dot then
            row.dot:ClearAllPoints()
            row.dot:SetPoint("RIGHT", -4, 0)
        end
    end
    local scale0 = (Theme.GetTextScale and Theme.GetTextScale()) or 1
    local onlineRowH = math.max(24, math.floor(24 * scale0 + 0.5))
    local function renderMember(row, mem)
        if not row._built then
            row._built = true
            row.icon = C.ClassIcon(row, 22)
            row.name = Theme.CreateFontString(row, "OVERLAY", "label")
            Theme.SetText(row.name, "", "label")
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.level = Theme.CreateFontString(row, "OVERLAY", "label")
            Theme.SetText(row.level, "", "label")
            Theme.SetTextColor(row.level, Theme.Color.white)
            if row.level.SetWordWrap then row.level:SetWordWrap(false) end
            row.zone = Theme.CreateFontString(row, "OVERLAY", "label")
            Theme.SetText(row.zone, "", "label")
            Theme.SetTextColor(row.zone, Theme.Color.white)
            if row.zone.SetWordWrap then row.zone:SetWordWrap(false) end
            row.dot = row:CreateTexture(nil, "ARTWORK")
            row.dot:SetSize(8, 8)
            Theme.SetColorTexture(row.dot, Theme.Color.online or { 0.18, 0.77, 0.36 }, 1)
            C.SetTooltip(row, "")
        end
        placeOnline(row)
        local display = mem.shortName or mem.name or ""
        Theme.SetText(row.name, display, "label")
        local cr, cg, cb = GW.Compat.ClassColor(mem.classFile)
        if row.name.SetTextColor then pcall(row.name.SetTextColor, row.name, cr, cg, cb, 1) end
        -- Real level and zone; never a placeholder ellipsis.
        local lv = mem.level
        if type(lv) == "number" then
            lv = string.format("%d", lv)
        else
            lv = tostring(lv or "")
        end
        Theme.SetText(row.level, lv, "label")
        Theme.SetTextColor(row.level, Theme.Color.white)
        local zone = mem.zone or mem.area or ""
        if type(zone) ~= "string" then zone = tostring(zone or "") end
        row._gwTip = zone ~= "" and display .. "\n" .. zone or display
        Theme.SetText(row.zone, zone, ui.onlineTwoColumns and "help" or "label")
        Theme.SetTextColor(row.zone, Theme.Color.white)
        if row.icon and row.icon.SetClass then
            row.icon:SetClass(mem.class, mem.classFile)
        end
        if row.dot then C.SetShown(row.dot, mem.online and true or false) end
    end
    local function showMember(mem)
        local guild = GW.Identity.GuildKey()
        local current
        if guild and guild == ui.onlineGuild then
            current = GW.Data.Members.Get(mem.guid or mem.name)
        end
        if not current or current.name ~= mem.name then
            Home.Refresh(ui)
            return
        end
        -- Opening a member from Home jumps to the Members tab.
        if GW.Shell and GW.Shell.ShowTab then
            GW.Shell.ShowTab("members")
            local page = GW.Shell.GetPage and GW.Shell.GetPage("members")
            if page and page.ui and GW.Members and GW.Members.ShowDetail then
                GW.Members.ShowDetail(page.ui, current)
            end
        end
    end
    ui.onlineList = C.VirtualList(ui.cardOnl.body, listW, listH, onlineRowH, renderMember, showMember, true)
    ui.onlineList:SetPoint("TOPLEFT", 0, 0)
    ui.onlineSecond = C.VirtualList(ui.cardOnl.body, listW, listH, onlineRowH, renderMember, showMember, true)
    C.SetShown(ui.onlineSecond, false)
    ui.onlineFoot = C.Label(ui.cardOnl.body, "", "help", Theme.Color.gold)
    C.SetShown(ui.onlineFoot, false)

    -- Hidden aliases used by Refresh / older hooks.
    ui.actions = {}
    ui.btnBank, ui.btnCal, ui.btnInvite, ui.btnChat = nil, nil, nil, nil
    ui.cardBanner = ui.banner
    function ui.LayoutMOTD() end

    f.ui = ui
    return f
end

function Home.Refresh(ui)
    if not ui then return end
    local snap = GW.Data.Guild.Snapshot()
    local guild = GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey()
    if ui._draftGuild ~= guild then ui._editingMOTD = false; ui._draftGuild = guild end
    if not snap.canEditMOTD then ui._editingMOTD = false end
    local on = snap.inGuild and true or false
    ui._canEditMOTD = snap.canEditMOTD
    ui._canEditInfo = GW.Permissions.CanEditGuildInfo()

    local shown = {
        ui.banner, ui.headerEmblem, ui.guildName, ui.infoText, ui.quick,
        ui.cardMotd, ui.cardActs, ui.cardReqs, ui.cardOnl,
        ui.motdTitle, ui.motdText, ui.motdInset, ui.onlineTitle,
        ui.reqTitle, ui.reqEmpty, ui.motdHit, ui.onlineList,
        ui.actsTitle, ui.actsEmpty,
    }
    C.SetShown(ui.reqHint, false)
    C.SetShown(ui.onlineFoot, false)
    C.SetShown(ui.motdHint, false)

    local i
    for i = 1, #shown do C.SetShown(shown[i], on) end
    C.SetShown(ui.empty, not on)
    if not on then
        ui.onlineMembers, ui.onlineNeedsData, ui.onlineTwoColumns, ui.onlineGuild = nil, nil, nil, nil
        ui.onlineList:SetData({})
        ui.onlineSecond:SetData({})
        C.SetShown(ui.onlineSecond, false)
        return
    end

    Theme.SetText(ui.guildName, snap.guildName or L.GUILD_NAME_UNKNOWN, "sanctumHomeTitle")
    Theme.SetTextColor(ui.guildName, Theme.Color.white)
    if ui.quickInvite.SetEnabledLook then ui.quickInvite:SetEnabledLook(GW.Permissions.CanGuildInvite()) end
    C.SetShown(ui.guildName, true)
    if ui.headerEmblem and ui.headerEmblem.Apply then
        ui.headerEmblem:Apply()
    end

    local motd = snap.motd
    if not motd or motd == "" then motd = L.MOTD_EMPTY end
    if GW.Story and GW.Story.Show then motd = GW.Story.Show(motd) end
    Theme.SetText(ui.motdText, motd, "sanctumHomeBody")
    if ui.LayoutMOTD then ui.LayoutMOTD() end
    if not ui._editingMOTD then ui.motdEdit:SetText(snap.motd or "") end
    C.SetShown(ui.motdText, not ui._editingMOTD)
    C.SetShown(ui.motdHint, ui._canEditMOTD and true or false)
    C.SetShown(ui.motdEdit, ui._editingMOTD)
    C.SetShown(ui.motdSave, ui._editingMOTD)
    C.SetShown(ui.motdCancel, ui._editingMOTD)
    -- The invisible hit target that opens the MOTD editor is only
    -- present when the game actually grants CanEditMOTD.
    C.SetShown(ui.motdHit, ui._canEditMOTD and not ui._editingMOTD)
    if ui.motdHit and ui.motdHit.EnableMouse then
        pcall(ui.motdHit.EnableMouse, ui.motdHit, ui._canEditMOTD and true or false)
    end

    -- Tagline is the first non-empty line of guild info text. Leading
    -- blank lines (a common GetGuildInfoText shape) are skipped so the
    -- motto actually appears. Never invent a motto.
    if GW.Compat and GW.Compat.RequestGuildInfo then
        pcall(GW.Compat.RequestGuildInfo)
    end
    local info = GW.Compat.GetGuildInfoText and GW.Compat.GetGuildInfoText()
    if type(info) ~= "string" then info = "" end
    local tagline = ""
    if GW.Layout and GW.Layout.FirstNonEmptyLine then
        tagline = GW.Layout.FirstNonEmptyLine(info) or ""
    else
        local s = info:gsub("|n", "\n")
        local line
        for line in (s .. "\n"):gmatch("(.-)\n") do
            local trimmed = line:gsub("^%s+", ""):gsub("%s+$", "")
            if trimmed ~= "" then tagline = trimmed; break end
        end
    end
    if ui.infoText then
        if ui.infoText.SetFrameLevel and ui.banner and ui.banner.GetFrameLevel then
            pcall(ui.infoText.SetFrameLevel, ui.infoText, (ui.banner:GetFrameLevel() or 1) + 6)
        end
        if ui.infoText.SetJustifyH then ui.infoText:SetJustifyH("LEFT") end
        if ui.infoText.SetJustifyV then ui.infoText:SetJustifyV("TOP") end
        if ui.infoText.SetWordWrap then ui.infoText:SetWordWrap(true) end
    end
    if tagline == "" then
        Theme.SetText(ui.infoText, ui._canEditInfo and (L.INFO_EMPTY or "") or "", "help")
        if ui.infoEdit and ui.infoEdit.SetText then ui.infoEdit:SetText("") end
    else
        Theme.SetText(ui.infoText, tagline, "help")
        Theme.SetTextColor(ui.infoText, Theme.Color.gold)
        if ui.infoEdit and ui.infoEdit.SetText then ui.infoEdit:SetText(info) end
    end
    C.SetShown(ui.infoText, true)
    C.SetShown(ui.infoEdit, false)
    C.SetShown(ui.infoSave, false)
    -- Info edit is officer/info-permission only (the empty hint is the cue).
    if ui.infoEdit and not ui._canEditInfo then
        C.SetShown(ui.infoEdit, false)
        C.SetShown(ui.infoSave, false)
    end

    local reqs = (GW.Data and GW.Data.Requests and GW.Data.Requests.Open and GW.Data.Requests.Open()) or {}
    local hasReqs = type(reqs) == "table" and #reqs > 0
    C.SetShown(ui.reqEmpty, not hasReqs)
    if not hasReqs then
        Theme.SetText(ui.reqEmpty, L.NO_REQUESTS, "body")
    end
    C.SetShown(ui.reqBadge, hasReqs)
    if hasReqs and ui.reqBadgeCount then
        Theme.SetText(ui.reqBadgeCount, tostring(#reqs), "help")
    end
    local rr
    for rr = 1, #(ui.reqRows or {}) do
        local row, req = ui.reqRows[rr], reqs[rr]
        if req and row then
            C.SetShown(row, true)
            row._req = req
            row._guildKey = guild
            Theme.SetText(row.name, GW.Story.Show(req.title or ""), "label")
            local meta = req.author or ""
            if req.window and req.window ~= "" then
                meta = (meta ~= "" and (meta .. "  ·  ") or "") .. req.window
            end
            local Rq = GW.Data and GW.Data.Requests
            local pending = Rq and Rq.FirstPending and Rq.FirstPending(req)
            local isAuthor = Rq and Rq.IsAuthor and Rq.IsAuthor(req)
            local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
            local myOffer = Rq and Rq.GetOffer and Rq.GetOffer(req, me)
            if isAuthor and pending and pending.name then
                meta = (pending.name .. " offered")
                if req.window and req.window ~= "" then
                    meta = meta .. "  ·  " .. req.window
                end
            end
            Theme.SetText(row.meta, meta, "help")
            row._pendingName = (isAuthor and pending and pending.name) or nil
            local showDecide = isAuthor and pending and true or false
            local canOffer = (not isAuthor) and (not myOffer)
                and (req.state == "open" or req.state == "help-offered")
            local ost = myOffer and (myOffer.state or "offered") or ""
            local canWithdraw = (not isAuthor) and myOffer
                and (ost == "offered" or ost == "accepted")
            if row.yes then
                C.SetShown(row.yes, showDecide)
                C.SetShown(row.no, showDecide)
                raiseAbove(row.yes, row.hit)
                raiseAbove(row.no, row.hit)
            end
            if row.offerBtn then
                C.SetShown(row.offerBtn, canOffer and not showDecide)
                raiseAbove(row.offerBtn, row.hit)
            end
            if row.withdrawBtn then
                C.SetShown(row.withdrawBtn, canWithdraw and not showDecide)
                raiseAbove(row.withdrawBtn, row.hit)
            end
            if row.name and row.name.SetWidth then
                local shrink = showDecide or canOffer or canWithdraw
                row.name:SetWidth(shrink and 210 or 300)
            end
        elseif row then
            row._req = nil
            row._guildKey = nil
            row._pendingName = nil
            C.SetShown(row, false)
        end
    end

    -- Upcoming activities: do not invent rows. Friendly empty until a
    -- real activity store exists.
    local acts = (GW.Data and GW.Data.Activities and GW.Data.Activities.Upcoming and GW.Data.Activities.Upcoming()) or {}
    local hasActs = type(acts) == "table" and #acts > 0
    C.SetShown(ui.actsEmpty, not hasActs)
    if not hasActs then
        Theme.SetText(ui.actsEmpty, L.ACTIVITIES_EMPTY, "help")
    end
    local ar
    for ar = 1, #(ui.actRows or {}) do
        local row, act = ui.actRows[ar], acts[ar]
        if act and row then
            C.SetShown(row, true)
            row._act = act
            row._guildKey = guild
            Theme.SetText(row.name, GW.Story.Show(act.title or act.name or ""), "label")
            local when = act.whenLocal or act.when or act.time or ""
            if type(when) ~= "string" then when = "" end
            local n = (GW.Data.Activities.SignedCount and GW.Data.Activities.SignedCount(act)) or act.signed
            local cap = tonumber(act.capacity) or 0
            if n ~= nil and cap > 0 then
                when = (when ~= "" and (when .. "  ·  ") or "") .. tostring(n) .. "/" .. tostring(cap)
            end
            Theme.SetText(row.when, when, "help")
            local kind = act.type or act.kind
            local category = Theme.ActivityKind and Theme.ActivityKind(kind)
            local art = category == "dungeon" and "approved_activity_raid"
                or category == "openworld" and "approved_activity_adventure"
            local path = art and Theme.Media(art) or (Theme.ActivityThumb and Theme.ActivityThumb(kind))
            if path and row.thumb and row.thumb.SetTexture then
                pcall(row.thumb.SetTexture, row.thumb, path)
            end
            local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
            local signed = GW.Data.Activities.IsSigned(act, me)
            row._signed = signed
            local isAuthor = act.author and me and (
                (GW.Data.Activities.SamePlayer and GW.Data.Activities.SamePlayer(act.author, me))
                or (GW.Compat and GW.Compat.NamesEqual and GW.Compat.NamesEqual(act.author, me))
            )
            local showW = signed and (not isAuthor) and act.state ~= "cancelled"
            local showS = (not signed) and act.state == "open"
            local review = act.approvalRequired and not act.completedAt and act.state ~= "cancelled"
            if row.action then
                C.SetShown(row.action, review or showW or showS)
                if (review or showW or showS) and row.action.SetLabel then
                    row.action:SetLabel(review and (GW.L.UI_DC3DECBB9384 or "Details") or showW and (L.WITHDRAW or "Withdraw") or (L.SIGN_UP or "Sign Up"))
                end
                raiseAbove(row.action, row.hit)
            end
            row.labelInset = (review or showW or showS) and 78 or 8
        elseif row then
            row._act = nil
            row._guildKey = nil
            C.SetShown(row, false)
        end
    end

    ui.onlineGuild = guild
    local online = GW.Data.Members.Query({ onlineOnly = true, sort = "name" }) or {}
    local total, nOnline = GW.Data.Members.Count()
    if not total then
        total, nOnline = 0, #online
    end
    ui.onlineMembers = online
    ui.onlineNeedsData = true
    if ui.cardOnl and ui.cardOnl.SetTitle then
        ui.cardOnl:SetTitle(string.format((L.CARD_ONLINE_N or "Online Members (%d)"), nOnline or #online))
    end
    Theme.SetText(ui.bannerOnline, string.format((GW.L.UI_FCA0583E0462 or "%d online"), nOnline or #online), "sanctumHomeBody")
    Theme.SetText(ui.onlineFoot, string.format(L.ONLINE_FOOT or "%d of %d online", nOnline or #online, total or 0), "help")
    -- Re-fit online columns (and banner motto) at the current text scale.
    Home.ApplyLayout(ui)
end

function Home.ApplyLayout(ui)
    if not ui then return end
    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute()
    local host = R and R.host
    local function place(frame, rect)
        if frame and rect and GW.Layout and GW.Layout.ApplyPoint then
            GW.Layout.ApplyPoint(frame, ui.root or (ui.banner and ui.banner.GetParent and ui.banner:GetParent()), rect, host)
        end
    end
    place(ui.banner, R and R.banner)
    if ui.headerEmblem and R and R.bannerEmblem then
        GW.Layout.ApplyPoint(ui.headerEmblem, ui.banner, R.bannerEmblem, R.banner)
    end
    if ui.quick and R and R.homeQuick then
        place(ui.quick, R.homeQuick)
        local compact = R.homeQuick.compact
        C.SetShown(ui.quickLabel, not compact)
        C.SetShown(ui.quickFiligree, not compact)
        C.SetShown(ui.quickMine, not compact and R.homeQuick.w >= 564)
        ui.quickInvite:SetWidth(compact and 94 or 128)
        ui.quickChat:SetWidth(compact and 106 or 150)
        ui.quickInvite:ClearAllPoints()
        ui.quickInvite:SetPoint("LEFT", compact and 6 or 146, 0)
    end
    if ui.guildName and R and R.bannerName then
        GW.Layout.ApplyPoint(ui.guildName, ui.banner, R.bannerName, R.banner)
    end
    if ui.infoText and R and R.bannerMotto then
        GW.Layout.ApplyPoint(ui.infoText, ui.banner, R.bannerMotto, R.banner)
        if GW.Layout.ApplyTextBox then GW.Layout.ApplyTextBox(ui.infoText, R.bannerMotto) end
    end
    place(ui.cardMotd, R and R.cardMotd)
    place(ui.cardActs, R and R.cardActs)
    place(ui.cardReqs, R and R.cardReqs)
    place(ui.cardOnl, R and R.cardOnl)
    if ui.onlineList then
        local scale = (Theme.GetTextScale and Theme.GetTextScale()) or 1
        local listW = (R and R.onlineList and R.onlineList.w)
            or (ui.onlineList.GetWidth and ui.onlineList:GetWidth())
            or 300
        local listH = (R and R.onlineList and R.onlineList.h)
            or (ui.onlineList.GetHeight and ui.onlineList:GetHeight())
            or 88
        local bodyWidth = ui.cardOnl.body:GetWidth()
        if bodyWidth and bodyWidth > 0 then listW = math.min(listW, bodyWidth) end
        local bodyHeight = ui.cardOnl.body:GetHeight()
        if bodyHeight and bodyHeight > 0 then listH = math.min(listH, bodyHeight) end
        local online = ui.onlineMembers or {}
        local two = #online > 1 and listW >= 350 and listH >= 36 and scale <= 1.10
        local redata = ui.onlineNeedsData or two ~= ui.onlineTwoColumns
        ui.onlineTwoColumns, ui.onlineNeedsData = two, false
        local rowH = math.floor((two and 31 or 24) * math.max(scale, 1) + 0.5)
        -- The unframed scroll view uses 2px at each edge. Fit whole rows
        -- so the last visible member's zone stays above the bottom rail.
        listH = 4 + rowH * math.max(1, math.floor((listH - 4) / rowH))
        local width = two and math.floor((listW - 6) / 2) or listW
        local second = ui.onlineSecond
        C.SetShown(second, two)
        if two then
            second:ClearAllPoints()
            second:SetPoint("TOPLEFT", ui.onlineList, "TOPRIGHT", 6, 0)
        end
        ui.onlineList:SetRowHeight(rowH)
        ui.onlineList:SetInnerSize(width, listH)
        if two then second:SetRowHeight(rowH); second:SetInnerSize(width, listH) end
        if redata then
            if two then
                local left, right = {}, {}
                for i, member in ipairs(online) do
                    local column = i % 2 == 1 and left or right
                    column[#column + 1] = member
                end
                ui.onlineList:SetData(left)
                second:SetData(right)
            else
                ui.onlineList:SetData(online)
                second:SetData({})
            end
        else
            ui.onlineList:Refresh()
            if two then second:Refresh() end
        end
    end
    -- Activity rows on the Home card grow with the type size.
    if ui.actRows then
        local scale = (Theme.GetTextScale and Theme.GetTextScale()) or 1
        local baseHeight = R and R.cardActs and R.cardActs.h >= 164 and 51 or 36
        local h = math.max(32, math.floor(baseHeight * scale + 0.5))
        if baseHeight == 51 then h = math.min(h, math.floor((R.cardActs.h - 59) / 2)) end
        local i
        for i = 1, #ui.actRows do
            local row = ui.actRows[i]
            row:SetHeight(h)
            local width = row.GetWidth and row:GetWidth() or 0
            if width <= 0 and R and R.cardActs then width = R.cardActs.w - 40 end
            if width > 0 then
                local labelWidth = math.max(1, width - 46 - (row.labelInset or 78))
                row.name:SetWidth(labelWidth)
                row.when:SetWidth(labelWidth)
            end
            local fits = not R or not R.cardActs or 55 + i * h + (i - 1) * 4 <= R.cardActs.h
            C.SetShown(row, fits and row._act ~= nil)
        end
    end
end
