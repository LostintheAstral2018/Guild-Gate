local _, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
-- 0.1.0-alpha.36: sign up with a role (tank / healer / damage, the
-- usual one for your class picked), going or tentative, and a short
-- note. Also used to change an existing sign-up. Built on first use.
local Dialog = {}
GW.SignupDialog = Dialog
local C, Theme = GW.Components, GW.Theme
local f

local ROLES = { "tank", "healer", "damage" }

local function myClass()
    local ok, _, file = pcall(UnitClass, "player")
    if ok and GW.Compat and GW.Compat.Plain then file = GW.Compat.Plain(file) end
    return ok and type(file) == "string" and file or nil
end

local function signupChoice(parent, label, width, onClick, icon)
    local b = C.Button(parent, label, width, 28, onClick)
    local selected = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    selected:SetTexture(Theme.Media("sanctum_row_shade"))
    selected:SetPoint("TOPLEFT", 5, -4)
    selected:SetPoint("BOTTOMRIGHT", -5, 4)
    if icon then
        local roleIcon = b:CreateTexture(nil, "ARTWORK")
        roleIcon:SetSize(16, 16)
        roleIcon:SetPoint("LEFT", 12, 0)
        roleIcon:SetTexture(Theme.Icon(icon))
    end
    function b:SetSelected(on)
        C.SetShown(selected, on)
        Theme.SetTextColor(self.label, on and Theme.Color.white or Theme.Color.goldBright)
    end
    C.SetShown(selected, false)
    return b
end

local function build()
    if f then return end
    local L = GW.L or {}
    f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(520, 410)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetFrameLevel then f:SetFrameLevel(130) end
    GW.Lita.SanctumDialog(f, 20, 80)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(26, 26)
    icon:SetPoint("TOPLEFT", 24, -17)
    icon:SetTexture(Theme.Icon("nav_members"))
    f.title = C.Label(f, "", "title", Theme.Color.goldBright)
    f.title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    f.title:SetWidth(432)
    f.eventTitle = C.Label(f, "", "body", Theme.Color.goldBright)
    f.eventTitle:SetPoint("TOPLEFT", 24, -48)
    f.eventTitle:SetWidth(472)
    f.eventTitle:SetHeight(31)
    f.eventTitle:SetWordWrap(true)
    f.eventTitle:SetJustifyV("TOP")
    if f.eventTitle.SetMaxLines then f.eventTitle:SetMaxLines(2) end
    f.meta = C.Label(f, "", "help", Theme.Color.white)
    f.meta:SetPoint("TOPLEFT", 24, -82)
    f.meta:SetWidth(472)
    f.meta:SetWordWrap(true)
    if f.meta.SetMaxLines then f.meta:SetMaxLines(2) end
    local rule = Theme.GiltRule(f, 4, "ARTWORK", 1)
    rule:SetPoint("TOPLEFT", 24, -120)
    rule:SetPoint("TOPRIGHT", -24, -120)
    local roleCap = C.Label(f, L.SIGNUP_ROLE or "Role", "label", Theme.Color.goldBright)
    roleCap:SetPoint("TOPLEFT", 24, -134)
    f.roles = {}
    local i
    for i = 1, #ROLES do
        local id = ROLES[i]
        local p = signupChoice(f, GW.Data.Activities.RoleLabel(id), 130, function()
            Dialog.SetRole(id)
        end, "role_" .. id)
        if i == 1 then p:SetPoint("TOPLEFT", 24, -156)
        else p:SetPoint("LEFT", f.roles[i - 1], "RIGHT", 10, 0) end
        p._id = id
        f.roles[i] = p
    end
    f.usual = C.Label(f, "", "help", Theme.Color.white)
    f.usual:SetPoint("TOPLEFT", 24, -190)
    f.usual:SetWidth(472)
    local stCap = C.Label(f, L.SIGNUP_STATUS or "Coming?", "label", Theme.Color.goldBright)
    stCap:SetPoint("TOPLEFT", 24, -217)
    f.going = signupChoice(f, L.SIGNUP_GOING or "Going", 110, function() Dialog.SetStatus(nil) end)
    f.going:SetPoint("TOPLEFT", 24, -240)
    f.tent = signupChoice(f, L.SIGNUP_TENTATIVE or "Tentative", 110, function() Dialog.SetStatus("tentative") end)
    f.tent:SetPoint("LEFT", f.going, "RIGHT", 10, 0)
    local noteCap = C.Label(f, L.SIGNUP_NOTE or "Note (optional)", "help", Theme.Color.gold)
    noteCap:SetPoint("TOPLEFT", 24, -284)
    f.note = C.EditBox(f, 472, 26, GW.Data.Activities.NOTE_MAX)
    f.note:SetPoint("TOPLEFT", 24, -303)
    f.seat = C.Label(f, "", "help", Theme.Color.white)
    f.seat:SetPoint("TOPLEFT", 24, -334)
    f.seat:SetWidth(472)
    f.seat:SetWordWrap(true)
    if f.seat.SetMaxLines then f.seat:SetMaxLines(2) end
    f.ok = C.SignUpButton(f, function() Dialog.Submit() end)
    f.ok:SetSize(148, 30)
    f.ok:SetPoint("BOTTOMRIGHT", -24, 18)
    f.cancel = C.Button(f, L.CANCEL or "Cancel", 100, 26, function() f:Hide() end)
    f.cancel:SetPoint("RIGHT", f.ok, "LEFT", -10, 0)
    f:Hide()
end

function Dialog.SetRole(id)
    f.role = id
    local i
    for i = 1, #f.roles do f.roles[i]:SetSelected(f.roles[i]._id == id) end
end

function Dialog.SetStatus(st)
    f.status = st
    f.going:SetSelected(st == nil)
    f.tent:SetSelected(st == "tentative")
end

-- Open for an activity. Returns false when signing up is not possible.
function Dialog.Open(act, onDone)
    local A = GW.Data.Activities
    if type(act) ~= "table" or act.state == "cancelled" or act.completedAt then return false end
    build()
    local L = GW.L or {}
    local player = GW.Compat.GetPlayerName()
    local mine = A.ParseSignup(A._SignupOf(act, player))
    local requiresApproval = act.approvalRequired and not A.SamePlayer(act.author, player)
    if requiresApproval and (mine or act.myApproval == "withdrawing") then return false end
    f.act, f.onDone, f.guildKey = act, onDone, GW.Identity.GuildKey()
    local shown = GW.Story and GW.Story.Show and GW.Story.Show(act.title or "") or (act.title or "")
    Theme.SetText(f.title, requiresApproval and (GW.L.UI_D65EF673DB63 or "Request to join") or mine and (L.SIGNUP_CHANGE or "Change sign-up") or (L.SIGN_UP or "Sign Up"), "title")
    Theme.SetText(f.eventTitle, shown, "body")
    local when = act.startAt and GW.Time and (GW.Time.Format(act.startAt) .. " " .. GW.Time.ZoneLabel(act.startAt)) or (act.when or "")
    local place = (type(act.where) == "string" and act.where) or ""
    local nGoing, capacity = A.GoingCount(act), tonumber(act.capacity) or 0
    local seats = (L.CAL_D_WHO or "Going") .. " " .. nGoing
    if capacity > 0 then seats = seats .. "/" .. capacity end
    local meta = when ~= "" and (when .. "   ·   " .. seats) or seats
    Theme.SetText(f.meta, place ~= "" and (meta .. "\n" .. place) or meta, "help")
    local cls = myClass()
    local usual = GW.Data.Roster.DefaultRole(cls)
    Dialog.SetRole(mine and mine.role ~= "" and mine.role or usual)
    Theme.SetText(f.usual, string.format(L.SIGNUP_USUAL or "Usual for your class: %s.", A.RoleLabel(usual)), "help")
    Dialog.SetStatus(mine and mine.status or nil)
    f.note:SetText(mine and mine.note or "")
    local seatText = ""
    if requiresApproval then
        seatText = "The organizer must approve this request before you receive a seat."
    elseif mine then
        local seat, idx = A.SeatOf(act, mine.name)
        if seat == "waitlist" then
            seatText = string.format(L.SIGNUP_ON_WAITLIST or "You are number %d on the waitlist.", idx or 1)
        end
    elseif capacity > 0 and nGoing >= capacity then
        seatText = L.SIGNUP_FULL or "This activity is full. Signing up puts you on the waitlist; you move up when a seat opens."
    end
    Theme.SetText(f.seat, seatText, "help")
    f.ok:SetLabel(requiresApproval and (GW.L.UI_A89D64179469 or "Send request") or mine and (L.SAVE or "Save") or ((seatText ~= "" and (L.SIGNUP_WAIT_BTN or "Join waitlist")) or (L.SIGN_UP or "Sign Up")))
    f:Show()
    return true
end

function Dialog.Submit()
    if not (f and f.act) then return false end
    local act, onDone = f.act, f.onDone
    local role, status, note = f.role, f.status, f.note:GetText() or ""
    local A = GW.Data.Activities
    local ok, why
    if not f.guildKey or f.guildKey ~= GW.Identity.GuildKey() then
        ok, why = false, "changed"
    else
        local current = A.Get(act.id)
        if not current then
            ok, why = false, "missing"
        elseif current.state == "cancelled" then
            ok, why = false, "cancelled"
        elseif current.title ~= act.title or current.startAt ~= act.startAt or current.when ~= act.when
            or current.where ~= act.where or (tonumber(current.capacity) or 0) ~= (tonumber(act.capacity) or 0) then
            if Dialog.Open(current, onDone) then
                Dialog.SetRole(role)
                Dialog.SetStatus(status)
                f.note:SetText(note)
                local L = GW.L or {}
                Theme.SetText(f.usual, L.ACT_SIGNUP_CHANGED or "This activity changed. Check its details and sign up again.", "help")
                if onDone then pcall(onDone, false, "changed") end
                return false, "changed"
            end
            ok, why = false, "changed"
        else
            ok, why = A.SignUp(act.id, {
                role = role, status = status or false, note = note, extras = true,
            })
        end
    end
    f.act, f.onDone, f.guildKey = nil, nil, nil
    f:Hide()
    if onDone then pcall(onDone, ok, why) end
    return ok, why
end

function Dialog.UI() return f end
