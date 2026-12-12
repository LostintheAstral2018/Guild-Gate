-- Guild Gate — main window shell: chrome, navigation, and tab host.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Theme = GW.Theme
local C = GW.Components
local L = GW.L
local Shell = {}
GW.Shell = Shell

local frame
local refreshAfterCombat = false
local pages = {}
local current
local navButtons = {}
local coming
local statusFS
local onlineFS
local setStatus
local host
local invitePop
local inviteEdit

Theme.Style.sanctumNav = {
    size = 15, inherit = "GameFontNormal", forceSize = true, flags = "OUTLINE",
}
Theme.Style.sanctumIdentity = {
    size = 20, inherit = "GameFontNormalLarge", forceSize = true, flags = "OUTLINE",
}
Theme.Style.sanctumPlaque = {
    size = 30, inherit = "GameFontNormalLarge", forceSize = true, flags = "OUTLINE",
}

local function setPlaqueTitle()
    if Theme.SetFrameTitle then Theme.SetFrameTitle(frame, "Guild Gate") end
    local plaque = frame.gwDeco and frame.gwDeco.title
    if plaque then
        Theme.SetText(plaque, (GW.L.UI_36B907B7DEFB or "Guild Gate"), "sanctumPlaque")
        Theme.SetTextColor(plaque, Theme.Color.goldBright)
    end
end

local function closeInvite()
    if invitePop and invitePop.Hide then invitePop:Hide() end
end

function Shell.OpenInvite()
    if not frame then Shell.Create() end
    if not invitePop then return end
    -- Only officers with invite permission can actually send; the button
    -- on Home is already gated. Opening the dialog is always allowed.
    if inviteEdit and inviteEdit.SetText then inviteEdit:SetText("") end
    if invitePop.Show then invitePop:Show() end
    if invitePop.Raise then pcall(invitePop.Raise, invitePop) end
end

-- Re-entry guard: a micro-button HookScript and a Toggle* hooksecurefunc
-- can both fire for one click. One AfterNativeToggle per click is enough.
-- inAfter covers nested calls. nativeLock covers sequential calls in the
-- same click (HookScript runs after hooksecurefunc has already returned);
-- it is cleared on the next frame via After(0).
local inAfter = false
local nativeLock = false

function Shell.AfterNativeToggle(fnName)
    -- Replacement is always on. A leftover bypass is ignored.
    if inAfter or nativeLock then return end
    inAfter = true
    nativeLock = true
    local function done()
        inAfter = false
        -- Clear the same-click lock on the next frame. On a client
        -- where After(0) runs immediately (the harness), a second
        -- sequential hook in the same click is still possible; the
        -- production client defers After(0) and the lock holds.
        if GW.Compat and GW.Compat.After then
            GW.Compat.After(0, function()
                nativeLock = false
            end)
        else
            nativeLock = false
        end
    end

    -- Compatibility only forwards explicit guild actions to this hook.
    if GW.Compat.InCombat() then
        -- Do not open, close, or hide anything during lockdown.
        -- A direct Show during combat sets pendingCombatNative; if
        -- Guild Gate is already up this Toggle should close it after
        -- combat, otherwise it should open.
        if GW.Shell.IsShown and GW.Shell.IsShown() then
            GW.Compat.QueueUI("toggle")
        else
            GW.Compat.QueueUI("show")
        end
        if GW.Compat.ConsumeNativeShowRedirect then
            GW.Compat.ConsumeNativeShowRedirect()
        end
        setStatus()
        done()
        return
    end

    if fnName == "ToggleFriendsFrame" or fnName == "GuildMicroButton"
        or fnName == "GuildAndCommunitiesMicroButton"
        or fnName == "CommunitiesMicroButton" then
        GW.Compat.HideNativeGuildFrames("friends-all")
    elseif fnName == "ToggleCommunitiesFrame" then
        GW.Compat.HideNativeGuildFrames("communities")
    elseif fnName == "ToggleGuildFrame" then
        GW.Compat.HideNativeGuildFrames("guild")
    else
        GW.Compat.HideNativeGuildFrames()
    end
    -- OnShow may already have opened Guild Gate for this same Show.
    -- Do not Toggle it closed. Only skip when the window is actually
    -- shown: a leftover consumedByShow from an earlier direct Show
    -- (never followed by a Toggle*) would otherwise skip the open
    -- and leave Guild Gate closed.
    local redirected = GW.Compat.ConsumeNativeShowRedirect
        and GW.Compat.ConsumeNativeShowRedirect()
    if redirected and Shell.IsShown and Shell.IsShown() then
        done()
        return
    end
    if GW.Compat and GW.Compat.RecordToggle then
        pcall(GW.Compat.RecordToggle, "hook:" .. tostring(fnName or "?"))
    end
    Shell.ToggleNow()
    done()
end

function Shell.OpenOriginal()
    -- Retired: the native guild window is never opened. Leftover
    -- callers are sent to Guild Gate.
    if GW.Compat and GW.Compat.OpenOriginalGuildUI then
        local _, reason = GW.Compat.OpenOriginalGuildUI()
        if reason == "queued" then
            setStatus()
        end
        return
    end
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then
        GW.Compat.QueueUI("show")
        setStatus()
        return
    end
    Shell.ShowNow()
end

function Shell.ResetPosition()
    GW.Storage.Set("point", "CENTER")
    GW.Storage.Set("x", 0)
    GW.Storage.Set("y", 0)
    if frame then
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

function Shell.ApplySettings()
    if not frame then return end
    -- The window is a single fixed size. Ignore any leftover scale
    -- from an earlier alpha and pin both the setting and the frame to 1.
    if GW.Storage and GW.Storage.Set then GW.Storage.Set("scale", 1) end
    if frame.SetScale then pcall(frame.SetScale, frame, 1) end
    local fw, fh = Theme.Size.frameWidth, Theme.Size.frameHeight
    if Theme.FittedSize then fw, fh = Theme.FittedSize() end
    Theme.EnsureSize(frame, fw, fh)
    local point = GW.Storage.Get("point", "CENTER") or "CENTER"
    local x = tonumber(GW.Storage.Get("x", 0)) or 0
    local y = tonumber(GW.Storage.Get("y", 0)) or 0
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, point, x, y)
end

local function savePosition()
    if not frame then return end
    local point, _, _, x, y = frame:GetPoint()
    if point then
        GW.Storage.Set("point", point)
        GW.Storage.Set("x", x)
        GW.Storage.Set("y", y)
    end
end

function setStatus()
    if not statusFS then return end
    -- The persistent "Local only — …" footer is gone: it sat on the
    -- tabs. Status is only used for combat / queue, in the title band.
    if GW.Compat.InCombat() then
        local msg = L.STATUS_COMBAT
        if GW.Compat.HasQueuedUI and GW.Compat.HasQueuedUI() then
            local q = GW.Compat.PeekQueue and GW.Compat.PeekQueue()
            if q and q.gw == false then
                msg = L.STATUS_QUEUED_CLOSE or msg
            elseif q and q.gw == true then
                msg = L.STATUS_QUEUED_OPEN or msg
            end
        end
        Theme.SetText(statusFS, msg, "help")
        Theme.SetTextColor(statusFS, Theme.Color.gold)
        C.SetShown(statusFS, true)
        return
    end
    Theme.SetText(statusFS, "", "help")
    C.SetShown(statusFS, false)
end

local lastNavSig
function Shell.LayoutNav()
    if not frame then return end
    local isOfficer = GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()
    local scale = 1
    if Theme.GetTextScale then scale = Theme.GetTextScale() end
    local navX, navY, navW = 22, 116, 164
    local navH = math.floor(36 * math.min(math.max(1, scale), 1.15) + 0.5)
    local visible = {}
    local i
    for i = 1, #(GW.TABS or {}) do
        local tab = GW.TABS[i]
        local show = (tab.id ~= "officer") or isOfficer
        local btn = navButtons[tab.id]
        if btn then
            C.SetShown(btn, show)
            if show then
                visible[#visible + 1] = btn
            end
        end
    end
    -- Re-pointing every nav button on every roster tick is wasted work.
    -- Skip when officer-visibility, scale and tab count have not changed.
    -- alpha.42: ten tabs plus the status line must fit the window at
    -- every text size, so the step shrinks when needed.
    local fh = 640
    if frame.GetHeight then
        local ok, h = pcall(frame.GetHeight, frame)
        if ok and tonumber(h) and h > 200 then fh = h end
    end
    local n = math.max(1, #visible)
    if fh < 520 then navY = 102 end
    if current == "home" and fh >= 590 and frame:GetWidth() >= 1000 then navY = 169 end
    local maxHeight = math.floor((fh - 43 - navY - 3 * (n - 1)) / n)
    navH = math.min(navH, maxHeight)
    local navStep = navH + 3
    Shell._navStep, Shell._navH, Shell._navW, Shell._navY = navStep, navH, navW, navY
    local sig = tostring(isOfficer) .. "|" .. tostring(scale) .. "|" .. tostring(navH) .. "|" .. tostring(#visible) .. "|" .. tostring(fh) .. "|" .. tostring(navY)
    if sig == lastNavSig then
        -- still fall through to the officer-page bounce below
    else
        lastNavSig = sig
        for i = 1, #visible do
            local btn = visible[i]
            if btn.ClearAllPoints then btn:ClearAllPoints() end
            btn:SetPoint("TOPLEFT", frame, "TOPLEFT", navX, -(navY + (i - 1) * navStep))
            if btn.SetSize then btn:SetSize(navW, navH) end
            local iconSize = math.min(28, navH - 2)
            if btn.icon then btn.icon:SetSize(iconSize, iconSize) end
        end
        -- The combat/queue status line sits just under the last tab.
        if statusFS and statusFS.SetPoint then
            local y = math.min(navY + (n - 1) * navStep + navH + 6, fh - 34)
            if statusFS.ClearAllPoints then statusFS:ClearAllPoints() end
            statusFS:SetPoint("TOPLEFT", frame, "TOPLEFT", navX, -y)
            if statusFS.SetWidth then statusFS:SetWidth(navW) end
            if statusFS.SetHeight then statusFS:SetHeight(28) end
        end
    end
    -- A rank change can arrive while Officer is open. Use the same
    -- transition as clicking Home so its art, identity and content agree.
    if current == "officer" and not isOfficer then
        Shell.ShowTab("home")
    end
end

function Shell.ApplyTextScale()
    if not frame then return end
    -- Window stays the fixed 1100x640 (or FittedSize). Only type changes.
    if frame.SetScale then pcall(frame.SetScale, frame, 1) end
    if GW.Storage and GW.Storage.Set then GW.Storage.Set("scale", 1) end
    if Theme.RestyleFrame then
        Theme.RestyleFrame(frame)
    end
    Shell.LayoutNav()
    if pages.members and pages.members.ui and GW.Members and GW.Members.ApplyLayout then
        GW.Members.ApplyLayout(pages.members.ui)
    end
    if pages.home and pages.home.ui and GW.Home and GW.Home.ApplyLayout then
        GW.Home.ApplyLayout(pages.home.ui)
    end
    -- Refresh the visible page so lists and headings pick up new sizes.
    -- Settings is skipped as a full ShowTab to avoid jumping the slider
    -- mid-drag; its fonts were already restyled.
    if current and current ~= "settings" then
        Shell.ShowTab(current)
    elseif current == "members" and pages.members and pages.members.ui then
        GW.Members.Refresh(pages.members.ui)
    elseif current == "home" and pages.home and pages.home.ui then
        GW.Home.Refresh(pages.home.ui)
    end
end

local function refreshSharedIdentity(snapshot)
    local identity = frame and frame.gwSharedGuildName
    if not identity then return end
    local name = snapshot and snapshot.inGuild and snapshot.guildName
    local shown = current ~= "home" and type(name) == "string" and name ~= ""
    C.SetShown(identity, shown)
    if not shown then return end
    if identity.guildName ~= name then
        identity.guildName = name
        Theme.SetText(identity, name, "sanctumIdentity")
    end
end

function Shell.ShowTab(id)
    if not frame then return end
    if id == "officer" then
        local isOff = GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()
        if not isOff then
            id = "home"
        end
    end
    -- Map coming-soon ids to the shared coming-soon page.
    local tab
    local i
    for i = 1, #GW.TABS do
        if GW.TABS[i].id == id then tab = GW.TABS[i] end
    end
    if not tab then id, tab = "home", GW.TABS[1] end
    -- Close the member pop-out whenever we leave Members. It is parented
    -- to the shell, so hiding the Members page is not enough — it was
    -- showing on Home, Activities and Settings, half behind the frame.
    if id ~= "members" then
        local mp = pages.members
        if mp and mp.ui and GW.Members and GW.Members.ShowDetail then
            GW.Members.ShowDetail(mp.ui, nil)
        end
    end
    current = id
    if GW.Lita and GW.Lita.SetSanctumPage then GW.Lita.SetSanctumPage(frame, id == "home") end
    if frame.gwDeco then C.SetShown(frame.gwDeco.hanging, id ~= "home") end
    refreshSharedIdentity(id ~= "home" and GW.Data.Guild.Snapshot() or nil)
    GW.Storage.SetLastTab(id)
    -- The activity editor sits on the page host (Calendar can open it);
    -- it belongs to the page that opened it, so close it on a tab change.
    if GW.Activities and GW.Activities.CloseEditor then GW.Activities.CloseEditor() end
    local k, page
    for k, page in pairs(pages) do
        C.SetShown(page, false)
    end
    if tab.comingSoon and not pages[id] then
        C.SetShown(coming, true)
        if coming._body then
            Theme.SetText(coming._body, L.COMING_SOON_BODY, "body")
        end
    else
        C.SetShown(coming, false)
        local p = pages[id]
        C.SetShown(p, true)
        if id == "home" and p and p.ui then GW.Home.Refresh(p.ui) end
        if id == "members" and p and p.ui then GW.Members.Refresh(p.ui) end
        if id == "settings" and p and p.ui then GW.Settings.Refresh(p.ui) end
        if id == "activities" and p and p.ui and GW.Activities then GW.Activities.Refresh(p.ui) end
        if id == "calendar" and p and p.ui and GW.Calendar then GW.Calendar.Refresh(p.ui) end
        if id == "requests" and p and p.ui and GW.Requests then GW.Requests.Refresh(p.ui) end
        if id == "hall" and p and p.ui and GW.GuildHall then GW.GuildHall.Refresh(p.ui) end
        if id == "crafts" and p and p.ui and GW.Crafts then GW.Crafts.Refresh(p.ui) end
        if id == "chronicle" and p and p.ui and GW.Chronicle then GW.Chronicle.Refresh(p.ui) end
        if id == "officer" and p and p.ui and GW.Officer then GW.Officer.Refresh(p.ui) end
    end
    local id2, btn
    for id2, btn in pairs(navButtons) do
        if btn.SetSelected then btn:SetSelected(id2 == id) end
    end
    Shell.LayoutNav()
end

local function refreshOverlays()
    -- Open overlays (built only once used) follow the same refresh.
    if GW.Calendar and GW.Calendar.Repaint then GW.Calendar.Repaint() end
    if GW.RosterPanel and GW.RosterPanel.Repaint then GW.RosterPanel.Repaint() end
end

function Shell.RefreshCurrentPage()
    local id = current or "home"
    local p = pages[id]
    if id == "home" and p and p.ui and GW.Home then GW.Home.Refresh(p.ui) end
    if id == "members" and p and p.ui and GW.Members then GW.Members.Refresh(p.ui) end
    if id == "settings" and p and p.ui and GW.Settings then GW.Settings.Refresh(p.ui) end
    if id == "activities" and p and p.ui and GW.Activities then GW.Activities.Refresh(p.ui) end
    if id == "calendar" and p and p.ui and GW.Calendar then GW.Calendar.Refresh(p.ui) end
    if id == "requests" and p and p.ui and GW.Requests then GW.Requests.Refresh(p.ui) end
    if id == "hall" and p and p.ui and GW.GuildHall then GW.GuildHall.Refresh(p.ui) end
        if id == "crafts" and p and p.ui and GW.Crafts then GW.Crafts.Refresh(p.ui) end
    if id == "chronicle" and p and p.ui and GW.Chronicle then GW.Chronicle.Refresh(p.ui) end
    if id == "officer" and p and p.ui and GW.Officer then GW.Officer.Refresh(p.ui) end
    refreshOverlays()
end

local function refreshShell(pageAlreadyPainted)
    -- A hidden shell is never rebuilt. Callers also guard IsShown;
    -- this is the last line of defence so a stray event is free.
    if not frame then return end
    if frame.IsShown and not frame:IsShown() then return end
    if GW.Compat.InCombat() then
        refreshAfterCombat = true
        return
    end
    refreshAfterCombat = false
    Shell.LayoutNav()
    local snap = GW.Data.Guild.Snapshot()
    refreshSharedIdentity(snap)
    setPlaqueTitle()
    -- Once: the previous Refresh called RefreshEmblems twice.
    if Theme.RefreshEmblems and frame.gwDeco then
        Theme.RefreshEmblems(frame.gwDeco)
    end
    -- Invite permission is applied on Home's Invite button during Home.Refresh.
    setStatus()
    -- Refresh the visible page only. ShowTab hides every page, re-points
    -- nav, writes lastTab, and was the source of thousands of SetPoint
    -- calls per minute when roster events arrived at several per second.
    if pageAlreadyPainted then
        refreshOverlays()
    else
        Shell.RefreshCurrentPage()
    end
end

function Shell.Refresh()
    refreshShell(false)
end

function Shell.OnCombat(inCombat)
    setStatus()
    if not inCombat then
        -- Flush anything queued during lockdown (open, close, hide native).
        if GW.Compat.FlushQueuedUI then GW.Compat.FlushQueuedUI() end
        if refreshAfterCombat then
            refreshAfterCombat = false
            Shell.Refresh()
        end
        setStatus()
    end
    -- If we were already open when combat started, the window stays
    -- up and can still be read. Opening or closing is queued.
    if current == "members" and pages.members and pages.members.ui then
        GW.Members.ShowDetail(pages.members.ui, pages.members.ui._member)
    end
end

function Shell.GetPage(id)
    return pages[id]
end

function Shell.CurrentTab() return current end
function Shell.GetNavButton(id) return navButtons[id] end

function Shell._CreateInner()
    if frame then return frame end
    if not CreateFrame then return nil end

    -- A plain frame painted with the exact Questing Gate beta.19
    -- outer frame (gold filigree rails, jewel corners, bottom gem,
    -- gold plaque, top-center crest). The hanging guild-tabard crest
    -- from the approved mockup stays. We do not inherit a frame
    -- template as the only chrome: those produced a flat debug panel
    -- on Forever in alpha.5. We never reskin the game's own windows.
    frame = CreateFrame("Frame", "GuildWaystationFrame", UIParent)
    local fw, fh = Theme.Size.frameWidth, Theme.Size.frameHeight
    if Theme.FittedSize then fw, fh = Theme.FittedSize() end
    Theme.EnsureSize(frame, fw, fh)
    frame._gwW, frame._gwH = fw, fh
    frame:SetFrameStrata("HIGH")
    if frame.SetToplevel then frame:SetToplevel(true) end
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition()
    end)
    frame:SetScript("OnHide", function()
        -- Closed (button, Escape or /gg): stop sharing timers and any
        -- running check, and drop the check panel's live updates.
        if GW.Sync and GW.Sync.Pause then GW.Sync.Pause() end
        if GW.SyncCheck and GW.SyncCheck.Cancel then GW.SyncCheck.Cancel() end
        if GW.CheckPanel and GW.CheckPanel.Hide then GW.CheckPanel.Hide() end
        if GW.Calendar and GW.Calendar.HideDetail then GW.Calendar.HideDetail() end
        -- Restore the native offline-filter if we changed it.
        -- Keep it for the session while the player may reopen us;
        -- restore on logout is automatic. We leave it as-is to avoid
        -- surprising a player who is looking at both UIs.
    end)
    frame:Hide()

    Theme.Decorate(frame, {
        title = "Guild Gate",
        scale = Theme.Size.decoScale, crestSize = Theme.Size.crestSize,
        -- crest defaults true: QG top-center LITA rosette, same as the L window.
        -- The hanging guild-tabard shield is a separate ornament below.
        titleColor = Theme.Color.white,
    })
    if frame.SetClipsChildren then pcall(frame.SetClipsChildren, frame, false) end
    if GW.Lita and GW.Lita.Sanctum then GW.Lita.Sanctum(frame) end
    -- Same obsidian shine QG's Quest Log applies over the fill.
    if GW.Lita and GW.Lita.Gloss then
        local shine = GW.Lita.Gloss(frame, 0.6, "BACKGROUND", 0)
        if shine and shine.ClearAllPoints then
            shine:ClearAllPoints()
            shine:SetPoint("TOPLEFT", 10, -10)
            shine:SetPoint("BOTTOMRIGHT", -10, 10)
        end
    end
    if Theme.RecordChrome then
        Theme.RecordChrome(frame, "QG-rails", { { name = "Lita.Decorate", ok = true } })
    end
    GW.ChromeInfo = GW.ChromeInfo or {}
    GW.ChromeInfo.painted = (frame.gwDeco and frame.gwDeco._border) or "QG-rails"
    GW.ChromeInfo.template = "QG-rails"
    GW.ChromeInfo.header = frame.gwDeco and frame.gwDeco._header

    local R = GW.Layout and GW.Layout.Compute and GW.Layout.Compute(frame._gwW, frame._gwH)
    local cb = C.CloseButton(frame, function() GW.Shell.Hide() end)
    -- Small X on the inner top-right rail, clear of the TR gem.
    cb:ClearAllPoints()
    if R and R.close and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(cb, frame, R.close)
    else
        cb:SetSize(32, 32)
        cb:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -36, -14)
    end
    if cb.SetFrameLevel and frame.GetFrameLevel then
        pcall(cb.SetFrameLevel, cb, (frame:GetFrameLevel() or 1) + 20)
    end
    frame.gwClose = cb
    if GW.ChromeInfo then
        GW.ChromeInfo.closeSource = (GW.Lita and GW.Lita.Close) and "Lita.Close" or "UIPanelCloseButton"
    end

    -- Matching sculpted bronze help disc, left of close.
    local help
    if GW.Lita and GW.Lita.Help then
        help = GW.Lita.Help(frame, 32)
    else
        help = CreateFrame("Button", nil, frame)
        local hfs = Theme.CreateFontString(help, "OVERLAY", "section")
        Theme.SetText(hfs, "?", "section")
        Theme.SetTextColor(hfs, Theme.Color.goldBright or Theme.Color.gold)
        hfs:SetPoint("CENTER", 0, 0)
        if Theme.GoldBevel then Theme.GoldBevel(help) end
    end
    if R and R.help and GW.Layout and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(help, frame, R.help)
    else
        help:SetSize(32, 32)
        help:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -76, -14)
    end
    C.SetTooltip(help, L.TIP_HELP or "Guild Gate — your guild's home. The hanging shield and Home banner show your live guild tabard.")
    if help.SetFrameLevel and frame.GetFrameLevel then
        pcall(help.SetFrameLevel, help, (frame:GetFrameLevel() or 1) + 20)
    end
    frame.gwHelp = help

    setPlaqueTitle()

    -- No members-online line under the title (Scott's mockup). The
    -- count lives on the Members header and the Home Online card.
    onlineFS = nil

    -- There is no Original Guild UI button (0.1.0-alpha.17).
    frame.gwOriginal = nil

    -- Keep the live tabard in the header, clear of the top and side rails.
    if Theme.CreateGuildEmblem then
        local hang = Theme.CreateGuildEmblem(frame, {
            kind = "hanging", size = 78, width = 58, height = 78,
        })
        hang:SetPoint("TOPLEFT", frame, "TOPLEFT", 28, -16)
        if hang.SetFrameLevel and frame.GetFrameLevel then
            pcall(hang.SetFrameLevel, hang, (frame:GetFrameLevel() or 1) + 8)
        end
        if C.SetTooltip then C.SetTooltip(hang, L.TIP_EMBLEM) end
        frame.gwDeco = frame.gwDeco or {}
        frame.gwDeco.hanging = hang
        if hang.Apply then hang:Apply() end
        local name = C.Label(frame, "", "sanctumIdentity", Theme.Color.white)
        name:SetPoint("LEFT", hang, "RIGHT", 10, 8)
        name:SetWidth(math.min(260, math.max(78, (frame:GetWidth() - 276) / 2 - 108)))
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        if name.SetMaxLines then name:SetMaxLines(1) end
        frame.gwSharedGuildName = name
        C.SetShown(name, false)
    end

    -- Content host: layout inset, tabs hang below the frame so they
    -- cannot crowd the content or the bottom buttons.
    host = CreateFrame("Frame", nil, frame)
    if R and R.host then
        host:SetPoint("TOPLEFT", R.host.x, -R.host.y)
        local usedW = frame._gwW or Theme.Size.frameWidth
        local usedH = frame._gwH or Theme.Size.frameHeight
        local right = usedW - (R.host.x + R.host.w)
        local bottom = usedH - (R.host.y + R.host.h)
        host:SetPoint("BOTTOMRIGHT", -right, bottom)
    else
        host:SetPoint("TOPLEFT", 178, -66)
        host:SetPoint("BOTTOMRIGHT", -20, 18)
    end

    statusFS = Theme.CreateFontString(frame, "OVERLAY", "help")
    Theme.SetText(statusFS, "", "help")
    Theme.SetTextColor(statusFS, Theme.Color.gold)
    if R and R.status and GW.Layout.ApplyPoint then
        GW.Layout.ApplyPoint(statusFS, frame, R.status)
        GW.Layout.ApplyTextBox(statusFS, R.status)
    else
        statusFS:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 2)
        if statusFS.SetWidth then statusFS:SetWidth(300) end
        if statusFS.SetHeight then statusFS:SetHeight(12) end
    end
    if statusFS.SetJustifyH then statusFS:SetJustifyH("LEFT") end
    if statusFS.SetWordWrap then statusFS:SetWordWrap(false) end

    -- Left navigation uses readable labels and a violet selected row.
    nav = frame
    local prev
    local function addTab(tab)
        local id = tab.id
        local btn = C.IconNavButton(frame, id, tab.label, tab.icon, tab.comingSoon, function()
            Shell.ShowTab(id)
        end)
        btn._id = id
        local tr = R and R["tab_" .. id]
        if tr and GW.Layout and GW.Layout.ApplyPoint then
            GW.Layout.ApplyPoint(btn, frame, tr)
        elseif not prev then
            btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -92)
        else
            btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -5)
        end
        prev = btn
        navButtons[id] = btn
    end
    local i
    for i = 1, #GW.TABS do addTab(GW.TABS[i]) end
    Shell.LayoutNav()

    -- Guild-invite popover (Officer and Settings). The title is the
    -- guild-invite name, never the group-invite tooltip (L.TIP_INVITE
    -- is "Invite this member to your group", which was the wrong string).
    invitePop = CreateFrame("Frame", nil, frame)
    invitePop:SetFrameStrata("FULLSCREEN_DIALOG")
    invitePop:SetSize(340, 180)
    invitePop:SetPoint("CENTER", frame, "CENTER", 0, 10)
    if GW.Lita and GW.Lita.PaintInset then
        GW.Lita.PaintInset(invitePop)
    elseif Theme.ApplyInset then
        Theme.ApplyInset(invitePop)
    end
    local invTitle = Theme.CreateFontString(invitePop, "OVERLAY", "section")
    Theme.SetText(invTitle, L.GUILD_INVITE or L.OFFICER_INVITE or "Invite to Guild", "section")
    Theme.SetTextColor(invTitle, Theme.Color.gold)
    invTitle:SetPoint("TOP", invitePop, "TOP", 0, -20)
    local invRule
    if GW.Lita and GW.Lita.GoldDivider then
        invRule = GW.Lita.GoldDivider(invitePop, 6)
    else
        invRule = invitePop:CreateTexture(nil, "ARTWORK")
        if Theme.SetColorTexture then Theme.SetColorTexture(invRule, Theme.Color.gold, 0.9) end
        invRule:SetHeight(6)
    end
    invRule:SetPoint("TOPLEFT", 24, -42)
    invRule:SetPoint("TOPRIGHT", -24, -42)
    local invHelp = Theme.CreateFontString(invitePop, "OVERLAY", "help")
    Theme.SetText(invHelp, L.GUILD_INVITE_HELP or "Invite the current target, or type a name.", "help")
    Theme.SetTextColor(invHelp, Theme.Color.gold)
    invHelp:SetPoint("TOP", invRule, "BOTTOM", 0, -8)
    if invHelp.SetWidth then invHelp:SetWidth(292) end
    if invHelp.SetJustifyH then invHelp:SetJustifyH("CENTER") end
    if invHelp.SetWordWrap then invHelp:SetWordWrap(true) end
    inviteEdit = C.EditBox(invitePop, 260, 24, 24)
    inviteEdit:SetPoint("TOP", invHelp, "BOTTOM", 0, -10)
    local invOk = C.Button(invitePop, L.BTN_INVITE or L.INVITE or "Invite", 110, 26, function()
        local name = (inviteEdit.GetText and inviteEdit:GetText()) or ""
        closeInvite()
        local ok, reason = GW.Compat.GuildInvite(name)
        if ok then
            if DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage(L.GUILD_INVITE_OK or name)
            end
        else
            if DEFAULT_CHAT_FRAME then
                local msg = L.GUILD_INVITE_FAIL or ""
                if reason == "empty" then msg = L.GUILD_INVITE_NEED_NAME or msg
                elseif reason == "denied" then msg = L.GUILD_INVITE_DENIED or msg
                end
                DEFAULT_CHAT_FRAME:AddMessage(msg)
            end
        end
    end)
    invOk:SetPoint("BOTTOMLEFT", invitePop, "BOTTOMLEFT", 28, 20)
    local invCancel = C.Button(invitePop, L.CANCEL or "Cancel", 110, 26, function()
        closeInvite()
    end)
    invCancel:SetPoint("BOTTOMRIGHT", invitePop, "BOTTOMRIGHT", -28, 20)
    invitePop:Hide()

    -- Pages
    pages.home = GW.Home.Create(host)
    if pages.home and pages.home.ui and pages.home.ui.headerEmblem then
        frame.gwDeco = frame.gwDeco or {}
        frame.gwDeco.headerEmblem = pages.home.ui.headerEmblem
        if pages.home.ui.headerEmblem.Apply then
            pages.home.ui.headerEmblem:Apply()
        end
    end
    pages.members = GW.Members.Create(host)
    pages.settings = GW.Settings.Create(host)
    if GW.Activities and GW.Activities.Create then
        pages.activities = GW.Activities.Create(host)
    end
    if GW.Calendar and GW.Calendar.Create then
        pages.calendar = GW.Calendar.Create(host)
    end
    if GW.Requests and GW.Requests.Create then
        pages.requests = GW.Requests.Create(host)
    end
    if GW.GuildHall then pages.hall = GW.GuildHall.Create(host) end
    if GW.Crafts and GW.Crafts.Create then
        pages.crafts = GW.Crafts.Create(host)
    end
    if GW.Chronicle and GW.Chronicle.Create then
        pages.chronicle = GW.Chronicle.Create(host)
    end
    if GW.Officer and GW.Officer.Create then
        pages.officer = GW.Officer.Create(host)
    end
    local k, p
    for k, p in pairs(pages) do C.SetShown(p, false) end

    coming = C.ComingSoon(host, L.COMING_SOON_BODY)
    -- C.ComingSoon already created a title and body; keep a handle.
    coming._body = coming._body
    -- Find the body fontstring created as the second child... the
    -- helper doesn't return it. Recreate a known handle:
    -- We'll just leave the default body. For refresh we set if present.
    C.SetShown(coming, false)

    -- Keep Escape on the normal close path (deferred during combat).
    if frame.SetScript then
        frame:SetScript("OnKeyDown", function(self, key)
            local escape = key == "ESCAPE"
            if escape then Shell.Hide() end
            if not GW.Compat.InCombat() and self.SetPropagateKeyboardInput then
                pcall(self.SetPropagateKeyboardInput, self, not escape)
            end
        end)
    end

    -- Click-to-open button used by override bindings. Compat owns the
    -- OnClick (records the "override" path); create it if needed.
    if GW.Compat and GW.Compat.EnsureGuildKeyButton then
        GW.Compat.EnsureGuildKeyButton()
    elseif not _G.GuildWaystationKeyButton then
        local kb = CreateFrame("Button", "GuildWaystationKeyButton", UIParent)
        kb:SetScript("OnClick", function()
            if GW.Compat and GW.Compat.NoteGuildOpenPath then
                GW.Compat.NoteGuildOpenPath("override")
            end
            Shell.Toggle()
        end)
        kb:SetSize(1, 1)
        kb:Hide()
        if kb.RegisterForClicks then pcall(kb.RegisterForClicks, kb, "AnyUp", "AnyDown") end
    end

    Shell.ApplySettings()
    return frame
end

local function reportShow(where, err)
    if GW.Compat and GW.Compat.ReportShowError then
        pcall(GW.Compat.ReportShowError, where, err)
    elseif GW.NoteError then
        pcall(GW.NoteError, where, err)
    else
        local msg = "|cffff2020Guild Gate error (" .. tostring(where) .. "): " .. tostring(err) .. "|r"
        local chat = _G.DEFAULT_CHAT_FRAME or _G.ChatFrame1
        if chat and chat.AddMessage then pcall(chat.AddMessage, chat, msg) end
        if GW.Print then pcall(GW.Print, msg) end
    end
end

function Shell.Create()
    if frame then return frame end
    local ok, err = xpcall(function()
        Shell._CreateInner()
    end, function(e)
        reportShow("Shell.Create", e)
        return e
    end)
    -- Return whatever we managed to build so Show can still display it.
    return frame
end

function Shell.ShowNow()
    local ok, err = xpcall(function()
        if not frame then Shell.Create() end
        if not frame then return end
        if frame.Show then frame:Show() end
        if frame.Raise then pcall(frame.Raise, frame) end
        if GW.Sync and GW.Sync.Resume then GW.Sync.Resume() end
        local tab = "home"
        if GW.Storage and GW.Storage.GetLastTab then
            tab = GW.Storage.GetLastTab() or "home"
        end
        local chroniclePage = tab == "chronicle" and pages.chronicle
        local chronicleRefreshes = chroniclePage and chroniclePage.ui and GW.Chronicle and GW.Chronicle.Refresh
        -- Chronicle refresh already imports cached native events when it opens.
        if not chronicleRefreshes and GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.IngestNative then
            pcall(GW.Data.Chronicle.IngestNative)
        end
        Shell.ShowTab(tab)
        refreshShell(true)
        -- First open: the short welcome tour (skippable; Settings can
        -- reopen it). Built lazily, inside this window.
        if GW.Walkthrough and GW.Walkthrough.MaybeShowFirstRun then
            pcall(GW.Walkthrough.MaybeShowFirstRun)
        end
        if GW.CheckPanel and GW.CheckPanel.MaybeShowWhatsNew then
            pcall(GW.CheckPanel.MaybeShowWhatsNew)
        end
    end, function(e)
        reportShow("Shell.ShowNow", e)
        -- Still try to show a half-built frame so the window is not invisible.
        if frame and frame.Show then pcall(frame.Show, frame) end
        return e
    end)
    return ok
end

function Shell.HideNow()
    if frame and frame.Hide then frame:Hide() end
end

function Shell.Show()
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then
        GW.Compat.QueueUI("show")
        setStatus()
        return
    end
    Shell.ShowNow()
end

function Shell.Hide()
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then
        GW.Compat.QueueUI("hide")
        setStatus()
        return
    end
    Shell.HideNow()
end

function Shell.ToggleNow()
    local ok, err = xpcall(function()
        if not frame then Shell.Create() end
        if not frame then return end
        if frame.IsShown and frame:IsShown() then
            Shell.HideNow()
        else
            Shell.ShowNow()
        end
    end, function(e)
        reportShow("Shell.ToggleNow", e)
        if frame and frame.Show then pcall(frame.Show, frame) end
        return e
    end)
    return ok
end

function Shell.Toggle()
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then
        GW.Compat.QueueUI("toggle")
        setStatus()
        return
    end
    Shell.ToggleNow()
end

function Shell.IsShown()
    return frame and frame.IsShown and frame:IsShown()
end

function Shell.GetFrame()
    return frame
end
