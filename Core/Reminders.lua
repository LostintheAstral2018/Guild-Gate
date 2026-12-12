-- Guild Gate — quiet, optional reminders for activities
-- the player has signed up for. Once per activity per calendar day,
-- disabled from Settings, never a guilt message.
-- 0.1.0-alpha.35: activities with a real start time (startAt) also get
-- nudges at the real time (default 15 minutes before and at the start).
-- Only one timer ever exists: for the next nudge. Nothing scheduled
-- means no timer at all.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Reminders = {}
GW.Reminders = Reminders

local function todayKey()
    if date then
        local ok, s = pcall(date, "%Y-%m-%d")
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    local t = 0
    if time then
        local ok, v = pcall(time)
        if ok and type(v) == "number" then t = v end
    end
    return tostring(math.floor(t / 86400))
end

local function remindedTable()
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    if not (GW.Storage and GW.Storage.char) then return nil end
    GW.Storage.char.reminded = GW.Storage.char.reminded or {}
    return GW.Storage.char.reminded
end

function Reminders.Enabled()
    if not (GW.Storage and GW.Storage.Get) then return true end
    return GW.Storage.Get("reminders", true) ~= false
end

local function nowE()
    if GW.Time and GW.Time.Now then return GW.Time.Now() end
    return 0
end

function Reminders.Pending()
    local out = {}
    if not (GW.Data and GW.Data.Activities and GW.Data.Activities.Query) then
        return out
    end
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    if not me then return out end
    local list = GW.Data.Activities.Query({ includeCancelled = false }) or {}
    local now = nowE()
    for _, act in ipairs(list) do
        if act.state ~= "cancelled" and not act.completedAt and (not act.startAt or act.startAt >= now)
            and GW.Data.Activities.IsSigned(act, me) then
            out[#out + 1] = {
                id = act.id,
                title = act.title or "",
                when = act.whenLocal or act.when or "",
            }
        end
    end
    return out
end

function Reminders.WasShownToday(id)
    if type(id) ~= "string" or id == "" then return false end
    local t = remindedTable()
    if not t then return false end
    return t[id] == todayKey()
end

function Reminders.MarkShown(id)
    if type(id) ~= "string" or id == "" then return end
    local t = remindedTable()
    if not t then return end
    t[id] = todayKey()
end

function Reminders.ResetForTest()
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    if GW.Storage and GW.Storage.char then
        GW.Storage.char.reminded = {}
    end
end

-- Returns how many activities were newly announced this call.
function Reminders.Announce()
    if not Reminders.Enabled() then return 0 end
    if GW.Compat and GW.Compat.IsInGuild and not GW.Compat.IsInGuild() then
        return 0
    end
    local pending = Reminders.Pending()
    local L = GW.L or {}
    local lines, i, shown = {}, 1, 0
    for i = 1, #pending do
        local p = pending[i]
        if p and p.id and not Reminders.WasShownToday(p.id) then
            Reminders.MarkShown(p.id)
            shown = shown + 1
            if #lines < 3 then
                local line = p.title or ""
                if p.when and p.when ~= "" then
                    line = line .. " — " .. p.when
                end
                if line ~= "" then
                    lines[#lines + 1] = line
                end
            end
        end
    end
    if shown == 0 then return 0 end
    local extra = shown - #lines
    local msg
    if #lines == 1 and extra <= 0 then
        msg = string.format(L.REMIND_ONE or "You're signed up for %s.", lines[1])
    else
        msg = string.format(L.REMIND_MANY or "You're signed up for: %s.", table.concat(lines, "; "))
        if extra > 0 then
            msg = msg .. " " .. string.format(L.REMIND_MORE or "And %d more.", extra)
        end
    end
    if GW.Print then GW.Print(msg) end
    if GW.Compat and GW.Compat.PlayUISound then
        GW.Compat.PlayUISound()
    end
    return shown
end

function Reminders.Schedule()
    local function go()
        local ok, err = pcall(Reminders.Announce)
        if not ok and GW.NoteError then
            GW.NoteError("reminders", err)
        end
    end
    if GW.Compat and GW.Compat.After then
        -- A few seconds after login, so the guild and any incoming
        -- snapshot have a chance to arrive. The mock After fires at once.
        GW.Compat.After(5, go)
    else
        go()
    end
end

------------------------------------------------------------------------
-- Nudges at the real time (0.1.0-alpha.35)
------------------------------------------------------------------------

Reminders.LEADS = { 5, 10, 15, 30, 60 }

function Reminders.NextLead(cur)
    cur = tonumber(cur) or 15
    local i
    for i = 1, #Reminders.LEADS do
        if Reminders.LEADS[i] > cur then return Reminders.LEADS[i] end
    end
    return Reminders.LEADS[1]
end
-- A nudge that comes due while you were logged out is shown on login
-- only if it is still this fresh; older ones are skipped quietly.
Reminders.LATE_GRACE = 300

local timerHandle, timerDue, timerToken = nil, nil, 0
local fallbackTimer
local scheduledGuild

local function opt(key, default)
    if not (GW.Storage and GW.Storage.Get) then return default end
    local v = GW.Storage.Get(key, default)
    if v == nil then return default end
    return v
end

function Reminders.Lead()
    if opt("remindSoon", true) == false then return 0 end
    local v = tonumber(opt("remindLead", 15)) or 15
    if v < 0 then v = 0 end
    if v > 120 then v = 120 end
    return v
end

function Reminders.AtStart() return opt("remindAtStart", true) ~= false end
function Reminders.AlertOn() return opt("remindAlert", true) ~= false end
function Reminders.SoundOn() return opt("remindSound", true) ~= false end

local function firedTable()
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    if not (GW.Storage and GW.Storage.char) then return nil end
    GW.Storage.char.nudged = GW.Storage.char.nudged or {}
    return GW.Storage.char.nudged
end

local function nudgeKey(id, kind, startAt)
    return tostring(id) .. ":" .. kind .. ":" .. tostring(startAt)
end

-- Every nudge for activities I'm signed up for, each { due, kind,
-- act }, not yet shown, soonest first.
function Reminders.Nudges()
    local out = {}
    if not Reminders.Enabled() then return out end
    if not (GW.Data and GW.Data.Activities and GW.Data.Activities.Query) then return out end
    local me = GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    if not me then return out end
    local fired = firedTable() or {}
    local lead = Reminders.Lead()
    local now = nowE()
    local oldest = now - Reminders.LATE_GRACE
    local list = GW.Data.Activities.Query({}) or {}
    for _, a in ipairs(list) do
        if a.startAt and a.startAt >= oldest and a.state ~= "cancelled" and not a.completedAt and GW.Data.Activities.IsSigned(a, me) then
            local soon = a.startAt - lead * 60
            if lead > 0 and now < a.startAt and soon >= oldest
                and not fired[nudgeKey(a.id, "soon", a.startAt)] then
                out[#out + 1] = { due = soon, kind = "soon", act = a }
            end
            if Reminders.AtStart() and not fired[nudgeKey(a.id, "start", a.startAt)] then
                out[#out + 1] = { due = a.startAt, kind = "start", act = a }
            end
        end
    end
    table.sort(out, function(x, y)
        if x.due ~= y.due then return x.due < y.due end
        return x.kind == "soon" and y.kind ~= "soon"
    end)
    return out
end

-- 0.1.0-alpha.37: request reminders and request ends share the one
-- timer. Each { due, kind = "req-remind" | "req-end", req }.
local function reqKey(n)
    return "req:" .. tostring(n.req.id) .. ":" .. n.kind .. ":" .. tostring(n.req.expires)
end

function Reminders.Due()
    local out = Reminders.Nudges()
    local R = GW.Data and GW.Data.Requests
    if R and R.TimedItems then
        local fired = firedTable() or {}
        local items = R.TimedItems(Reminders.Enabled())
        local i
        for i = 1, #items do
            if not fired[reqKey(items[i])] then out[#out + 1] = items[i] end
        end
        table.sort(out, function(x, y)
            if x.due ~= y.due then return x.due < y.due end
            return tostring(x.kind) < tostring(y.kind)
        end)
    end
    return out
end

local function show(n)
    local L = GW.L or {}
    local a = n.act
    local title = a.title or ""
    if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
    local msg
    if n.kind == "start" then
        msg = string.format(L.NUDGE_START or "Starting now: %s.", title)
    else
        local mins = math.floor((a.startAt - nowE()) / 60 + 0.5)
        if mins < 1 then mins = 1 end
        msg = string.format(L.NUDGE_SOON or "%s starts in %d min (%s).", title, mins,
            (GW.Time and GW.Time.Format and GW.Time.Format(a.startAt, "clock")) or "")
    end
    if a.where and a.where ~= "" then
        msg = msg .. " " .. string.format(L.NUDGE_WHERE or "Where: %s.", a.where)
    end
    if GW.Print then GW.Print(msg) end
    if Reminders.AlertOn() and GW.Alert and GW.Alert.Show then
        pcall(GW.Alert.Show, n.kind == "start" and (L.NUDGE_ALERT_START or "Starting now") or (L.NUDGE_ALERT_SOON or "Starting soon"), msg)
    end
    if Reminders.SoundOn() and GW.Compat and GW.Compat.PlayUISound then
        local kit = rawget(_G, "SOUNDKIT")
        pcall(GW.Compat.PlayUISound, (type(kit) == "table" and kit.RAID_WARNING) or 8959)
    end
    Reminders._shown = (Reminders._shown or 0) + 1
end

-- Show everything due now (fresh ones), skip stale ones, then
-- schedule the next. Returns the number shown.
function Reminders.FireDue()
    local t = nowE()
    local fired = firedTable()
    if not fired then return 0 end
    local list = Reminders.Due()
    local shown, i = 0, nil
    for i = 1, #list do
        local n = list[i]
        if n.req and n.due <= t + 1 then
            fired[reqKey(n)] = t
            -- A reminder is still worth saying late, as long as the
            -- request has not ended yet.
            if n.kind == "req-end" or t < (tonumber(n.req.expires) or 0) then
                local ok, said = pcall(GW.Data.Requests.OnDue, n)
                if ok and said and n.kind == "req-remind" then shown = shown + 1 end
            end
        elseif n.req then
            break
        elseif n.due <= t + 1 then
            fired[nudgeKey(n.act.id, n.kind, n.act.startAt)] = t
            if (n.kind == "start" or t < n.act.startAt)
                and t - n.due <= Reminders.LATE_GRACE and t - n.act.startAt <= Reminders.LATE_GRACE then
                show(n)
                shown = shown + 1
            end
        else
            break
        end
    end
    -- Forget nudges for activities more than a week past.
    local k, v
    for k, v in pairs(fired) do
        if type(v) == "number" and t - v > 7 * 86400 then fired[k] = nil end
    end
    return shown
end

local function cancelTimer()
    timerToken = timerToken + 1
    if timerHandle and (type(timerHandle) == "table" or type(timerHandle) == "userdata") then
        pcall(function() if timerHandle.Cancel then timerHandle:Cancel() end end)
    end
    timerHandle, timerDue = nil, nil
end

-- One timer, for the next nudge only. Long waits are re-checked every
-- hour so a changed clock or a rescheduled activity can't drift.
Reminders.MAX_WAIT = 3600

local function reminderGuild()
    return GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey()
end

function Reminders.Reschedule()
    scheduledGuild = reminderGuild()
    local list = Reminders.Due()
    local t = nowE()
    local nextDue = list[1] and list[1].due
    if not nextDue then
        cancelTimer()
        return nil
    end
    if timerDue == nextDue and timerHandle then return nextDue end
    cancelTimer()
    local wait = nextDue - t
    if wait < 0.5 then wait = 0.5 end
    if wait > Reminders.MAX_WAIT then wait = Reminders.MAX_WAIT end
    timerToken = timerToken + 1
    local token = timerToken
    timerDue = nextDue
    local setAt = t
    local function tick()
        if token ~= timerToken then return end
        timerHandle, timerDue = nil, nil
        local ok, err = pcall(Reminders.FireDue)
        if not ok and GW.NoteError then GW.NoteError("nudge", err) end
        -- A clock that did not move (a frozen test clock, or a timer
        -- fired early) must not turn into a busy loop.
        if nowE() > setAt then Reminders.Reschedule() end
    end
    local ct = rawget(_G, "C_Timer")
    if type(ct) == "table" and type(ct.NewTimer) == "function" then
        local ok, h = pcall(ct.NewTimer, wait, function() local okT, eT = pcall(tick); if not okT and GW.NoteError then GW.NoteError("nudge", eT) end end)
        if ok then timerHandle = h or true; return nextDue end
    end
    -- Clients without NewTimer still need a cancellable one-shot:
    -- re-use one frame, with no OnUpdate at all when unscheduled.
    if not fallbackTimer and CreateFrame then
        fallbackTimer = CreateFrame("Frame", nil, rawget(_G, "UIParent"))
        function fallbackTimer:Cancel()
            self:SetScript("OnUpdate", nil)
            self:Hide()
        end
    end
    if fallbackTimer then
        local elapsed = 0
        timerHandle = fallbackTimer
        GW.Compat.GuardedOnUpdate(fallbackTimer, function(self, dt)
            elapsed = elapsed + (GW.Compat.Num(dt) or 0)
            if elapsed >= wait then
                self:Cancel()
                tick()
            end
        end)
        fallbackTimer:Show()
    else
        timerDue = nil
    end
    return nextDue
end

function Reminders.TimerDue() return timerDue end
function Reminders.HasTimer() return timerHandle ~= nil end

-- Login and every activity change: fire anything due, then one timer.
function Reminders.Start()
    if Reminders._started then return end
    Reminders._started = true
    if GW.Events and GW.Events.On then
        GW.Events.On("GW_ACTIVITIES", function() Reminders.Reschedule() end, "nudge")
        GW.Events.On("GW_REQUESTS", function() Reminders.Reschedule() end, "nudge")
        GW.Events.On("PLAYER_GUILD_UPDATE", function() Reminders.Reschedule() end, "nudge")
        -- The player event can precede refreshed guild information.
        GW.Events.On("GUILD_ROSTER_UPDATE", function()
            if reminderGuild() ~= scheduledGuild then Reminders.Reschedule() end
        end, "nudge")
    end
    -- Requests that ended while we were away are marked first.
    if GW.Data and GW.Data.Requests and GW.Data.Requests.Sweep then pcall(GW.Data.Requests.Sweep) end
    pcall(Reminders.FireDue)
    Reminders.Reschedule()
end

function Reminders._ResetNudges()
    cancelTimer()
    Reminders._shown = 0
    if GW.Storage and GW.Storage.char then GW.Storage.char.nudged = {} end
end
