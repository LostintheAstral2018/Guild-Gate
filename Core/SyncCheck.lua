-- Guild Gate — built-in sharing check (0.1.0-alpha.34).
-- Run from Settings ("Check sharing") or with /gg check. It does three
-- things, in plain words for the player:
--   1. Ping: asks every online guildmate who runs Guild Gate to answer
--      with their version  (1|P|nonce|version  ->  1|p|nonce|version).
--   2. Test post: sends a realistic test message with a checksum
--      (1|T|nonce|text|sum  ->  1|t|nonce|sum-as-received).
--   3. Waits a few seconds, then reports who answered, their version,
--      and whether the test post round-tripped: sent (the client took
--      it), echoed (the game delivered it back to us), confirmed (a
--      guildmate got it intact).
-- Nothing is stored, nothing runs unless the player asks, and answers
-- are rate-limited so a check cannot flood the guild channel.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Check = {}
GW.SyncCheck = Check

Check.WAIT = 8          -- seconds to collect answers
Check.ANSWER_GAP = 10   -- answer one check per sender per 10 s
Check.ANSWER_CAP = 6    -- and at most 6 answers per minute overall

local L = GW.L or {}
local run = nil         -- the current or last check
local answered = {}     -- sender -> time we last answered their check
local answerTimes = {}

local function now()
    if time then return time() end
    return 0
end

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function me()
    return GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName() or nil
end

local function notify()
    -- The panel sets Check.OnChange while it is open; nothing listens
    -- while it is closed.
    if type(Check.OnChange) == "function" then pcall(Check.OnChange) end
end

-- Small, stable checksum (Adler-style) of a plain string.
function Check.Sum(s)
    s = plain(s)
    if type(s) ~= "string" then return "0" end
    local a, b, i = 1, 0, 1
    for i = 1, #s do
        a = (a + string.byte(s, i)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%x", b * 65536 + a)
end

local function newNonce()
    local n = me() or "x"
    local h, i = 0, 1
    for i = 1, #n do h = (h * 31 + string.byte(n, i)) % 1000003 end
    local r = (math.random and math.random(1, 99999)) or 1
    return string.format("%x%x%x", now() % 1048576, h % 4096, r)
end

Check.TEST_TEXT = "Guild Gate sharing check: if you can read this, sharing works. Pipes | slashes \\ and accents é ü ok."

-- Answer someone else's ping or test post, politely and slowly.
local function mayAnswer(sender, nonce, kind)
    sender = plain(sender)
    if type(sender) ~= "string" or sender == "" then return false end
    local t = now()
    local last = answered[sender]
    if last and (t - last.at) < Check.ANSWER_GAP then
        -- One pong and one checksum per nonce. T may arrive before P;
        -- duplicate T packets must not cause an answer flood.
        if last.nonce ~= nonce or last[kind] then return false end
        last[kind] = true
        return true
    end
    local recent, k = {}, nil
    for k = 1, #answerTimes do
        if t - answerTimes[k] < 60 then recent[#recent + 1] = answerTimes[k] end
    end
    answerTimes = recent
    if #answerTimes >= Check.ANSWER_CAP then return false end
    -- Only keep recent senders: no growing session-long nonce map.
    for k, last in pairs(answered) do
        if t - last.at >= 60 then answered[k] = nil end
    end
    answered[sender] = { at = t, nonce = nonce, [kind] = true }
    answerTimes[#answerTimes + 1] = t
    return true
end

local function jitter()
    local n = me() or "z"
    local h, i = 0, 1
    for i = 1, #n do h = h + string.byte(n, i) end
    return 0.3 + (h % 10) * 0.15
end

local function reply(fields)
    local function go()
        if GW.Sync and GW.Sync.SendReply then GW.Sync.SendReply(fields) end
    end
    local open = GW.Shell and GW.Shell.IsShown and GW.Shell.IsShown()
    if open and GW.Compat and GW.Compat.After then
        GW.Compat.After(jitter(), go)
    else
        go()
    end
end

local function peerRow(name)
    if not run then return nil end
    local r = run.peers[name]
    if not r then
        r = { name = name }
        run.peers[name] = r
        run.order[#run.order + 1] = name
    end
    return r
end

-- Wire handlers (registered with Sync). isSelf = our own echo.
local function onPing(p, sender, isSelf)
    local nonce = plain(p[3])
    if type(nonce) ~= "string" or nonce == "" then return false, "bad" end
    if isSelf then
        if run and run.nonce == nonce then run.echoPing = true; notify() end
        return true, "self"
    end
    if GW.Sync and GW.Sync.NotePeerVersion then GW.Sync.NotePeerVersion(sender, p[4]) end
    if not mayAnswer(sender, nonce, "ping") then return true, "rate" end
    reply({ GW.Sync.PROTO, "p", nonce, GW.VERSION or "" })
    return true, "answered"
end

local function onPong(p, sender, isSelf)
    if isSelf or not run or run.done then return true, "ignored" end
    sender = plain(sender)
    if type(sender) ~= "string" or sender == "" then return false, "sender" end
    if plain(p[3]) ~= run.nonce then return true, "stale" end
    local r = peerRow(sender)
    r.version = plain(p[4]) or ""
    r.answered = true
    if GW.Sync and GW.Sync.NotePeerVersion then GW.Sync.NotePeerVersion(sender, r.version) end
    notify()
    return true, "pong"
end

local function onTest(p, sender, isSelf)
    local nonce = plain(p[3])
    if type(nonce) ~= "string" or nonce == "" then return false, "bad" end
    if isSelf then
        if run and run.nonce == nonce then run.echoTest = true; notify() end
        return true, "self"
    end
    -- Accept one test per sender/nonce (also when T arrives before P).
    sender = plain(sender)
    if not mayAnswer(sender, nonce, "test") then return true, "rate" end
    reply({ GW.Sync.PROTO, "t", nonce, Check.Sum(p[4] or "") })
    return true, "answered"
end

local function onTestAck(p, sender, isSelf)
    if isSelf or not run or run.done then return true, "ignored" end
    sender = plain(sender)
    if type(sender) ~= "string" or sender == "" then return false, "sender" end
    if plain(p[3]) ~= run.nonce then return true, "stale" end
    local r = peerRow(sender)
    r.received = true
    r.confirmed = (plain(p[4]) == run.sum)
    if not r.answered then r.answered = true end
    notify()
    return true, "ack"
end

local function onSent(msg)
    if not (run and run.nonce and type(msg) == "string") then return end
    if msg:find("|P|" .. run.nonce, 1, true) then run.sentPing = true end
    if msg:find("|T|" .. run.nonce, 1, true) then run.sentTest = true end
    local was = run.sent
    run.sent = (run.sentPing and run.sentTest) and true or false
    if run.sent and not was then notify() end
end

function Check.Init()
    if GW.Sync then GW.Sync.OnSent = onSent end
    if Check._init then return end
    Check._init = true
    if GW.Sync and GW.Sync.RegisterOp then
        GW.Sync.RegisterOp("P", onPing)
        GW.Sync.RegisterOp("p", onPong)
        GW.Sync.RegisterOp("T", onTest)
        GW.Sync.RegisterOp("t", onTestAck)
    end
end

-- Start a check. opts.manual = do not schedule the finish (tests).
function Check.Start(opts)
    opts = opts or {}
    Check.Init()
    if run and not run.done then return false, "running" end
    local nonce = newNonce()
    run = {
        nonce = nonce, started = now(), peers = {}, order = {},
        sum = Check.Sum(Check.TEST_TEXT), done = false,
    }
    local inGuild = GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()
    if not inGuild then
        run.problem = "no-guild"
        Check.Finish()
        return false, "no-guild"
    end
    local st = GW.Sync and GW.Sync.Status and GW.Sync.Status()
    if st == "unavailable" then
        run.problem = "unavailable"
        Check.Finish()
        return false, "unavailable"
    end
    local ok1 = GW.Sync.SendRaw({ GW.Sync.PROTO, "P", nonce, GW.VERSION or "" })
    local ok2 = GW.Sync.SendRaw({ GW.Sync.PROTO, "T", nonce, Check.TEST_TEXT, run.sum })
    -- Queued now; "sent" flips when the game actually accepts both
    -- (Sync.OnSent below), which can be a moment later when busy.
    run.queued = (ok1 and ok2) and true or false
    if not run.queued then
        run.problem = "send"
        Check.Finish()
        return false, "send"
    end
    notify()
    if not opts.manual and GW.Compat and GW.Compat.After then
        local mine = run
        GW.Compat.After(Check.WAIT, function()
            if run == mine and not mine.done then Check.Finish() end
        end)
    end
    return true
end

function Check.IsRunning()
    return run ~= nil and not run.done
end

function Check.Last()
    return run
end

-- Older Guild Gate users (before alpha.34) share but cannot answer.
local function olderPeers()
    local n = (GW.Sync and GW.Sync.PeerCount and GW.Sync.PeerCount()) or 0
    local answeredN = run and #run.order or 0
    if n > answeredN then return n - answeredN end
    return 0
end

-- verdict: "pass", "partial" (answers but not all confirmed), "fail",
-- "alone" (nothing wrong found, nobody to test with).
function Check.Result()
    if not run then return nil end
    local res = { lines = {}, peers = {} }
    local confirmed, garbled, answers = 0, 0, 0
    local i
    for i = 1, #run.order do
        local r = run.peers[run.order[i]]
        answers = answers + 1
        if r.confirmed then confirmed = confirmed + 1
        elseif r.received then garbled = garbled + 1 end
        local cmp = GW.Sync.CompareVersions and GW.Sync.CompareVersions(r.version, GW.VERSION)
        res.peers[#res.peers + 1] = {
            name = r.name, version = (r.version ~= "" and r.version) or "?",
            confirmed = r.confirmed and true or false,
            received = r.received and true or false,
            newer = cmp == 1, older = cmp == -1,
        }
    end
    res.answers, res.confirmed, res.garbled = answers, confirmed, garbled
    res.sent = run.sent and true or false
    res.echo = (run.echoPing or run.echoTest) and true or false
    res.older = olderPeers()
    if run.problem == "no-guild" then
        res.verdict = "fail"
        res.headline = L.CHECK_NO_GUILD or "You're not in a guild, so there is no one to share with."
    elseif run.problem == "unavailable" then
        res.verdict = "fail"
        res.headline = L.CHECK_UNAVAILABLE or "This game client won't send addon messages, so Guild Gate can't share."
    elseif run.problem == "send" then
        res.verdict = "fail"
        res.headline = L.CHECK_SEND_FAIL or "Guild Gate couldn't send the check. Wait a moment and run it again."
    elseif run.problem == "cancelled" then
        res.verdict = "fail"
        res.headline = L.CHECK_CANCELLED or "The check stopped because the Guild Gate window closed. Open it and run the check again."
    elseif not run.done then
        res.verdict = "running"
        res.headline = L.CHECK_RUNNING or "Checking... asking guildmates who run Guild Gate to answer."
    elseif not run.sent and answers == 0 then
        res.verdict = "fail"
        res.headline = L.CHECK_NOT_SENT or "The game never sent the check (it may be busy or limiting chat). Wait a minute and run it again."
    elseif confirmed > 0 and confirmed == answers and garbled == 0 then
        res.verdict = "pass"
        res.headline = GW.Plural(confirmed, "CHECK_PASS1", "CHECK_PASS", "Sharing works. %d guildmate answered and got the test post intact.", "Sharing works. %d guildmates answered and got the test post intact.")
    elseif confirmed > 0 or garbled > 0 or answers > 0 then
        res.verdict = "partial"
        res.headline = L.CHECK_PARTIAL or "Some guildmates answered, but not every test post came back intact. Run the check again."
    else
        res.verdict = "alone"
        res.headline = L.CHECK_ALONE or "Nobody answered yet. Ask a guildmate with an up-to-date Guild Gate to come online, then try again."
    end
    local function line(label, ok, text)
        res.lines[#res.lines + 1] = { label = label, ok = ok, text = text }
    end
    if run.problem ~= "no-guild" and run.problem ~= "unavailable" and run.problem ~= "cancelled" then
        local sentState = res.sent or ((run.done or not run.queued) and false or nil)
        line(L.CHECK_STEP_SENT or "Sent", sentState,
            (res.sent and (L.CHECK_SENT_YES or "The game accepted the ping and the test post."))
            or (sentState == nil and (L.CHECK_SENT_WAIT or "Waiting for the game's chat limits..."))
            or (L.CHECK_SENT_NO or "The game did not accept them."))
        if res.sent then
            line(L.CHECK_STEP_ECHO or "Delivered", res.echo and true or nil,
                res.echo and (L.CHECK_ECHO_YES or "The game delivered them to the guild channel and back to you.")
                or (L.CHECK_ECHO_NO or "No echo from the game yet. This is normal on some clients."))
            line(L.CHECK_STEP_CONFIRM or "Confirmed", (confirmed > 0) and true or ((run.done and answers > 0) and false or nil),
                (answers == 0) and (L.CHECK_CONFIRM_NONE or "No guildmate has answered yet.")
                or string.format((answers == 1) and (L.CHECK_CONFIRM1_FMT or "%d of %d answering guildmate got the test post intact.") or (L.CHECK_CONFIRM_FMT or "%d of %d answering guildmates got the test post intact."), confirmed, answers))
        end
        if res.older > 0 then
            line(L.CHECK_STEP_OLDER or "Older versions", nil,
                GW.Plural(res.older, "CHECK_OLDER1_FMT", "CHECK_OLDER_FMT", "%d guildmate shared with you recently but runs an older Guild Gate that can't answer this check.", "%d guildmates shared with you recently but run an older Guild Gate that can't answer this check."))
        end
    end
    return res
end

function Check.Finish()
    if not run or run.done then return end
    run.done = true
    notify()
    local res = Check.Result()
    if GW.Print and res then
        GW.Print((L.CHECK_CHAT_PREFIX or "Sharing check: ") .. res.headline)
        local i
        for i = 1, #res.peers do
            local pr = res.peers[i]
            GW.Print(string.format("  %s — %s — %s", pr.name, pr.version,
                pr.confirmed and (L.CHECK_PEER_OK or "test post confirmed")
                or (pr.received and (L.CHECK_PEER_BAD or "test post came back damaged"))
                or (L.CHECK_PEER_PING or "answered the ping only")))
        end
    end
end

-- The window closed mid-check: stop quietly (no timers keep running
-- work for a hidden window).
function Check.Cancel()
    if run and not run.done then
        run.done = true
        run.problem = "cancelled"
        notify()
    end
end

function Check._Reset()
    run = nil
    answered = {}
    answerTimes = {}
end
