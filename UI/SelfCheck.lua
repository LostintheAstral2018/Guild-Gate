-- Guild Gate — guild tools self-check (0.1.0-alpha.34).
-- A short checklist the player can run from Settings or with /gg tools:
-- does every page build and refresh, is the guild readable, and does
-- Guild Gate read your rank's permissions the same way the game does
-- (officer vs member). Results are plain words: OK, Note, or Problem.
-- It only runs when asked, inside the open window.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local SelfCheck = {}
GW.SelfCheck = SelfCheck
local L = GW.L or {}

SelfCheck.PAGES = { "home", "members", "calendar", "activities", "requests", "chronicle", "officer", "settings" }

local function yes(v) return v and true or false end

local function lastErr()
    local db = rawget(_G, "GuildWaystationDB")
    local d = type(db) == "table" and db.diag or nil
    return type(d) == "table" and d.lastError or nil
end

local function pageLabel(id)
    local i
    for i = 1, #(GW.TABS or {}) do
        if GW.TABS[i].id == id then
            return L["NAV_" .. string.upper(id)] or GW.TABS[i].label or id
        end
    end
    return id
end

-- Returns { lines = { {label, state = "ok"|"note"|"problem", text} },
--           ok = n, notes = n, problems = n, headline = string }.
function SelfCheck.Run()
    local res = { lines = {} }
    local function add(label, state, text)
        res.lines[#res.lines + 1] = { label = label, state = state, text = text }
    end
    local Shell, P, Compat = GW.Shell, GW.Permissions, GW.Compat

    -- 1. Window and pages.
    local frame = Shell and Shell.GetFrame and Shell.GetFrame()
    if not frame and Shell and Shell.Create then
        pcall(Shell.Create)
        frame = Shell.GetFrame and Shell.GetFrame()
    end
    if not frame then
        add(L.SC_WINDOW or "Window", "problem", L.SC_WINDOW_BAD or "The Guild Gate window could not be built. Type /gg caps and send Scott the result.")
    else
        local back = (Shell.CurrentTab and Shell.CurrentTab()) or "home"
        local isOfficer = yes(P and P.IsOfficer and P.IsOfficer())
        local good = {}
        res.pages = {}
        local i
        for i = 1, #SelfCheck.PAGES do
            local id = SelfCheck.PAGES[i]
            local label = pageLabel(id)
            local page = Shell.GetPage and Shell.GetPage(id)
            local state, text = "ok", L.SC_PAGE_OK or "Loads and refreshes."
            if not page then
                state, text = "problem", L.SC_PAGE_MISSING or "This page was not built."
            else
                local before = lastErr()
                local ok = pcall(Shell.ShowTab, id)
                local after = lastErr()
                local landed = Shell.CurrentTab and Shell.CurrentTab()
                if not ok or (after ~= nil and after ~= before) then
                    state, text = "problem", L.SC_PAGE_ERROR or "This page hit an error while loading. /gg caps shows the details."
                elseif id == "officer" and not isOfficer then
                    if landed == "officer" then
                        state, text = "problem", L.SC_OFFICER_LEAK or "The Officer page opened for a rank without officer powers."
                    else
                        text = L.SC_OFFICER_HIDDEN or "Hidden, as it should be for your rank."
                    end
                elseif landed ~= id then
                    state, text = "problem", L.SC_PAGE_NOSHOW or "This page would not open."
                end
            end
            res.pages[#res.pages + 1] = { id = id, label = label, state = state, text = text }
            if state == "problem" then
                add(label, "problem", text)
            elseif not (id == "officer" and not isOfficer) then
                good[#good + 1] = label
            end
        end
        -- All good pages fold into one line so the list stays short.
        if #good > 0 then
            local txt = string.format(L.SC_PAGES_FMT or "%d load and refresh: %s.", #good, table.concat(good, ", "))
            table.insert(res.lines, 1, { label = L.SC_PAGES or "Pages", state = "ok", text = txt })
        end
        pcall(Shell.ShowTab, back)
    end

    -- 2. Guild readable.
    local inGuild = Compat and Compat.IsInGuild and Compat.IsInGuild()
    if not inGuild then
        add(L.SC_GUILD or "Guild", "note", L.SC_NO_GUILD or "You're not in a guild. Pages load, but there is no roster or permissions to check.")
    else
        local ctx = GW.Identity and GW.Identity.Context and GW.Identity.Context() or {}
        local total = tonumber(ctx.memberTotal) or 0
        local online = tonumber(ctx.memberOnline) or 0
        if total > 0 then
            add(L.SC_ROSTER or "Roster", "ok", string.format(L.SC_ROSTER_OK or "Read %d members, %d online.", total, online))
        else
            add(L.SC_ROSTER or "Roster", "note", L.SC_ROSTER_WAIT or "The game has not sent the roster yet. Wait a few seconds and run this again.")
        end

        -- 3. Permissions, as the game reports them.
        local snap = (P and P.Snapshot and P.Snapshot()) or {}
        local isOfficer = yes(P and P.IsOfficer and P.IsOfficer())
        local rankWord
        if snap.isGuildLeader then rankWord = L.SC_RANK_GM or "guild master"
        elseif isOfficer then rankWord = L.SC_RANK_OFFICER or "officer"
        else rankWord = L.SC_RANK_MEMBER or "member" end
        add(L.SC_RANK or "Your rank", "ok", string.format(L.SC_RANK_FMT or "Guild Gate reads you as a %s.", rankWord))
        local can, cannot = {}, {}
        local list = {
            { "guildInvite", L.SC_P_INVITE or "invite" },
            { "editMOTD", L.SC_P_MOTD or "edit the guild message" },
            { "promote", L.SC_P_PROMOTE or "promote" },
            { "demote", L.SC_P_DEMOTE or "demote" },
            { "remove", L.SC_P_REMOVE or "remove members" },
            { "viewOfficerNote", L.SC_P_ONOTE or "read officer notes" },
            { "editGuildInfo", L.SC_P_INFO or "edit guild information" },
        }
        local i
        for i = 1, #list do
            if snap[list[i][1]] then can[#can + 1] = list[i][2] else cannot[#cannot + 1] = list[i][2] end
        end
        add(L.SC_ALLOWED or "Allowed", "ok", (#can > 0) and table.concat(can, ", ") or (L.SC_NONE or "nothing beyond member basics"))
        if #cannot > 0 then
            add(L.SC_NOT_ALLOWED or "Not allowed", "ok", table.concat(cannot, ", "))
        end
        -- Tab visibility must match the officer reading.
        local btn = Shell and Shell.GetNavButton and Shell.GetNavButton("officer")
        if btn then
            local shown = yes(btn.IsShown and btn:IsShown())
            if shown == isOfficer then
                add(L.SC_OFFICER_TAB or "Officer tab", "ok", isOfficer and (L.SC_TAB_SHOWN or "Shown, because the game gives you officer powers.") or (L.SC_TAB_HIDDEN or "Hidden, because the game gives you no officer powers."))
            else
                add(L.SC_OFFICER_TAB or "Officer tab", "problem", L.SC_TAB_MISMATCH or "Does not match your permissions. Close and reopen Guild Gate; if it stays wrong, tell Scott.")
            end
        end
        -- Officer page buttons must follow the matching permission.
        local op = Shell and Shell.GetPage and Shell.GetPage("officer")
        if op and op.ui and isOfficer then
            local ui = op.ui
            local bad = false
            if ui.motdSave and yes(not ui.motdSave._disabled) ~= yes(snap.editMOTD) then bad = true end
            if ui.btnInvite and yes(not ui.btnInvite._disabled) ~= yes(snap.guildInvite) then bad = true end
            if ui.infoSave and yes(not ui.infoSave._disabled) ~= yes(snap.editGuildInfo) then bad = true end
            if bad then
                add(L.SC_OFFICER_BTNS or "Officer buttons", "problem", L.SC_BTNS_BAD or "Some Officer buttons don't match what the game allows.")
            else
                add(L.SC_OFFICER_BTNS or "Officer buttons", "ok", L.SC_BTNS_OK or "Each one is on or off exactly as the game allows.")
            end
        end
    end

    -- 4. Sharing status (no messages sent; that is the sharing check).
    if GW.Sync and GW.Sync.StatusText then
        local st = GW.Sync.Status and GW.Sync.Status()
        add(L.SC_SHARING or "Sharing", (st == "unavailable") and "problem" or "note", GW.Sync.StatusText())
    end

    local ok, notes, problems, k = 0, 0, 0, nil
    for k = 1, #res.lines do
        local s = res.lines[k].state
        if s == "ok" then ok = ok + 1 elseif s == "note" then notes = notes + 1 else problems = problems + 1 end
    end
    res.ok, res.notes, res.problems = ok, notes, problems
    if problems == 0 then
        res.verdict = "pass"
        res.headline = L.SC_PASS or "Guild tools check passed. Every page loads and your permissions are read correctly."
    else
        res.verdict = "fail"
        res.headline = GW.Plural(problems, "SC_FAIL1", "SC_FAIL", "Guild tools check found %d problem. The line marked Problem says what to do.", "Guild tools check found %d problems. The lines marked Problem say what to do.")
    end
    return res
end

function SelfCheck.PrintResult(res)
    if not (res and GW.Print) then return end
    GW.Print((L.SC_CHAT_PREFIX or "Guild tools check: ") .. res.headline)
    local i
    for i = 1, #res.lines do
        local ln = res.lines[i]
        local word = (ln.state == "ok" and (L.SC_OK or "OK")) or (ln.state == "note" and (L.SC_NOTE or "Note")) or (L.SC_PROBLEM or "Problem")
        GW.Print(string.format("  %s — %s: %s", word, ln.label, ln.text))
    end
end
