-- Guild Gate — welcome greeter card and starter tips (0.1.0-alpha.38).
-- Officers write a short welcome note and up to five tips. It is shared
-- with every Guild Gate user in the guild (op "H", in parts) and only
-- accepted from an officer. A new member sees the card once, when Guild
-- Gate notices they have just joined (the game's "has joined the guild"
-- line about them, or a guild appearing during the session). Everyone
-- else can get a small prompt to say welcome in guild chat; nothing is
-- ever said without a press. Join days are recorded from this release
-- onward, never guessed for the past.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local W = {}
GW.Data = GW.Data or {}
GW.Data.Welcome = W

W.MAX_MSG = 240
W.MAX_TIP = 90
W.MAX_TIPS = 5
W.MAX_PARTS = 6
W.MAX_JOINS = 200
W.SHOW_DELAY = 8      -- seconds after a join, so the guild's card can arrive
W.GREET_COOLDOWN = 600

local function L() return GW.L or {} end

local function now()
    if GW.Time and GW.Time.Now then return GW.Time.Now() end
    if time then return time() end
    return 0
end

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function secret(v)
    if GW.Compat and GW.Compat.IsSecret then return GW.Compat.IsSecret(v) end
    return false
end

local function playerName()
    if GW.Compat and GW.Compat.GetPlayerName then return GW.Compat.GetPlayerName() end
    return nil
end

local function samePlayer(a, b)
    if GW.Data and GW.Data.Activities and GW.Data.Activities.SamePlayer then
        return GW.Data.Activities.SamePlayer(a, b)
    end
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return string.lower(a) == string.lower(b)
end

local function inGuild()
    return GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild() and true or false
end

local pending = {}
local stagingGuild
local function bucket()
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil, nil end
    local b, key = GW.Storage.GuildBucket()
    key = key or (GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey())
    if key ~= stagingGuild then
        pending = {}
        stagingGuild = key
    end
    if b then
        b.welcome = b.welcome or { rev = 0 }
        b.joins = b.joins or {}
    end
    return b, key
end

local function charState()
    if GW.Storage and GW.Storage.Init then GW.Storage.Init() end
    local ch = GW.Storage and GW.Storage.char
    if not ch then return nil end
    ch.welcome = ch.welcome or { seen = {} }
    ch.welcome.seen = ch.welcome.seen or {}
    return ch.welcome
end

local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_WELCOME") end
end

local function validName(n)
    n = plain(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c|]")
end

-- Cut to at most max bytes without splitting a UTF-8 character.
local function cut(s, max)
    if #s <= max then return s end
    local i = max
    while i > 0 do
        local c = string.byte(s, i + 1)
        if not c or c < 0x80 or c >= 0xC0 then break end
        i = i - 1
    end
    return s:sub(1, i)
end

-- Plain text: no colour, link or texture codes, no control characters,
-- none of the wire separators (| ^ ~ \), single spaces, trimmed.
function W.Clean(s, max)
    s = plain(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H[^|]*|h", ""):gsub("|h", ""):gsub("|T[^|]*|t", "")
    s = s:gsub("[%c|%^~\\]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    s = cut(s, max or W.MAX_MSG):gsub("%s+$", "")
    return s
end

function W.DefaultTips()
    local out, i = {}, nil
    local fb = {
        "Type /gg to open Guild Gate. The Calendar shows this week's runs in your own time.",
        "Sign up for an activity and you'll get a nudge before it starts.",
        "Need a hand? Post a request and guildmates can offer to help.",
        "Crafts & Loot shows who can craft what. Open your profession window once to share yours.",
        "List the drops you want in My wishlist so raid leaders can see them.",
    }
    for i = 1, 5 do out[i] = L()["WEL_TIP_" .. i] or fb[i] end
    return out
end

-- The card to show: the officers' note and tips (when written), plus
-- Guild Gate's own starter tips, at most six tips in all.
function W.Card(draft)
    local b = bucket()
    local w = draft or (b and b.welcome) or { rev = 0 }
    local guild = (GW.Compat and GW.Compat.GetGuildName and GW.Compat.GetGuildName()) or (L().WEL_YOUR_GUILD or "the guild")
    local card = {
        title = string.format(L().WEL_TITLE_FMT or "Welcome to %s!", guild),
        guild = guild,
        custom = (tonumber(w.rev) or 0) > 0 and ((w.msg or "") ~= "" or #(w.tips or {}) > 0),
        msg = (w.msg and w.msg ~= "") and w.msg or (L().WEL_DEFAULT_MSG or "We're glad you're here. Say hello in guild chat, and ask if you need anything."),
        by = w.by, at = w.at, rev = tonumber(w.rev) or 0,
        tips = {},
    }
    local i
    for i = 1, #(w.tips or {}) do
        if #card.tips < 6 then card.tips[#card.tips + 1] = { text = w.tips[i], officer = true } end
    end
    -- 0.1.0-alpha.39: point new members at the officers' checklist.
    local Ob = GW.Data and GW.Data.Onboarding
    if not draft and Ob and Ob.Has and Ob.Has() and not (Ob.Hidden and Ob.Hidden()) and #card.tips < 6 then
        card.tips[#card.tips + 1] = { text = L().HALL_NUDGE or "New here? Your officers posted a short getting-started list in Guild Hall.", hall = true }
    end
    local d = W.DefaultTips()
    for i = 1, #d do
        if #card.tips < 6 then card.tips[#card.tips + 1] = { text = d[i] } end
    end
    return card
end

function W.Raw()
    local b = bucket()
    return b and b.welcome or nil
end

local function payload(w)
    local parts = { w.msg or "" }
    local i
    for i = 1, #(w.tips or {}) do parts[#parts + 1] = w.tips[i] end
    return table.concat(parts, "^")
end

local function store(msg, tips, rev, by, at)
    local b = bucket()
    if not b then return false end
    b.welcome = { rev = rev, by = by, at = at, msg = msg, tips = tips }
    notify()
    return true
end

-- Officers only. An empty note and no tips means "use the default".
function W.Save(msg, tips)
    if not inGuild() then return false, "no-guild" end
    if not (GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()) then
        return false, L().WEL_ONLY_OFFICERS or "Only officers can change the welcome card."
    end
    msg = W.Clean(msg, W.MAX_MSG)
    local clean, i = {}, nil
    for i = 1, #(tips or {}) do
        local t = W.Clean(tips[i], W.MAX_TIP)
        if t ~= "" and #clean < W.MAX_TIPS then clean[#clean + 1] = t end
    end
    local b = bucket()
    if not b then return false, "no-guild" end
    local rev = math.max((tonumber(b.welcome.rev) or 0) + 1, math.floor(now()))
    store(msg, clean, rev, playerName(), now())
    if GW.Sync and GW.Sync.BroadcastWelcome then pcall(GW.Sync.BroadcastWelcome) end
    return true
end

-- Wire: { 1, "H", rev, by, part, parts, chunk } with chunk a slice of
-- "msg^tip^tip…". Each message fits in 255 bytes.
function W.Messages()
    local b = bucket()
    local w = b and b.welcome
    if not (w and (tonumber(w.rev) or 0) > 0 and validName(w.by)) then return {} end
    local s = payload(w)
    local room = math.min(200, 255 - (#w.by + #tostring(w.rev) + 14))
    local chunks, pos = {}, 1
    repeat
        chunks[#chunks + 1] = s:sub(pos, pos + room - 1)
        pos = pos + room
    until pos > #s
    local out, i = {}, nil
    for i = 1, math.min(#chunks, W.MAX_PARTS) do
        out[i] = { 1, "H", w.rev, w.by, i, #chunks, chunks[i] }
    end
    return out
end



local function isOfficerSender(sender)
    if samePlayer(sender, playerName()) then
        return GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer() and true or false
    end
    return GW.Permissions and GW.Permissions.IsOfficerName and GW.Permissions.IsOfficerName(sender) and true or false
end

function W.ApplyRemote(p, sender)
    if secret(sender) or secret(p[4]) or secret(p[7]) then return false, "secret" end
    sender = plain(sender)
    if not validName(sender) then return false, "bad" end
    if not isOfficerSender(sender) then return false, "denied" end
    local by = plain(p[4])
    if not validName(by) then return false, "bad" end
    local rev, part, parts = tonumber(plain(p[3])), tonumber(plain(p[5])), tonumber(plain(p[6]))
    if not (rev and part and parts) then return false, "bad" end
    if rev ~= math.floor(rev) or part ~= math.floor(part) or parts ~= math.floor(parts) then return false, "bad" end
    if rev < 1 or rev > 2147483647 or parts < 1 or parts > W.MAX_PARTS or part < 1 or part > parts then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local cur = b.welcome
    local crev = tonumber(cur.rev) or 0
    if crev > rev then return true, "older" end
    if crev == rev then
        -- Same revision from two officers: the same winner everywhere.
        if not validName(cur.by) or string.lower(cur.by) >= string.lower(by) then return true, "older" end
    end
    local k = string.lower(sender) .. "\n" .. string.lower(by) .. "\n" .. rev
    -- At most eight partial cards; no unbounded pending-map growth.
    local n = 0
    local kk
    for kk in pairs(pending) do n = n + 1 end
    if not pending[k] and n >= 8 then pending = {} end
    local buf = pending[k]
    if not buf or buf.parts ~= parts then
        buf = { parts = parts, got = {}, n = 0 }
        pending[k] = buf
    end
    if not buf.got[part] then
        local chunk = plain(p[7])
        if type(chunk) ~= "string" then chunk = "" end
        if #chunk > 220 then pending[k] = nil; return false, "size" end
        buf.got[part] = chunk
        buf.n = buf.n + 1
    end
    if buf.n < buf.parts then return true, "part" end
    pending[k] = nil
    local s = table.concat(buf.got, "", 1, buf.parts)
    local fields, f = {}, nil
    for f in string.gmatch(s .. "^", "([^%^]*)%^") do fields[#fields + 1] = f end
    local msg = W.Clean(fields[1] or "", W.MAX_MSG)
    local tips, i = {}, nil
    for i = 2, #fields do
        local t = W.Clean(fields[i], W.MAX_TIP)
        if t ~= "" and #tips < W.MAX_TIPS then tips[#tips + 1] = t end
    end
    store(msg, tips, rev, by, now())
    return true
end

-- Join days, recorded locally from this release onward.
function W.NoteJoin(name)
    name = plain(name)
    if not validName(name) then return false end
    local b = bucket()
    if not b then return false end
    local k = string.lower(name)
    if not b.joins[k] then
        b.joins[k] = { name = name, at = math.floor(now()) }
        local n, oldestK, oldestAt = 0, nil, nil
        local kk, v
        for kk, v in pairs(b.joins) do
            n = n + 1
            if type(v) == "table" and (not oldestAt or (tonumber(v.at) or 0) < oldestAt) then
                oldestK, oldestAt = kk, tonumber(v.at) or 0
            end
        end
        if n > W.MAX_JOINS and oldestK then b.joins[oldestK] = nil end
    end
    return true
end

function W.JoinedAt(name)
    local b = bucket()
    local r = b and type(name) == "string" and b.joins[string.lower(name)]
    return r and r.at or nil
end

-- "Name has joined the guild." -> "Name". Built from the game's own
-- format string when it has one.
local joinPattern
function W.ParseJoin(msg)
    if secret(msg) then return nil end
    msg = plain(msg)
    if type(msg) ~= "string" or msg == "" or #msg > 200 then return nil end
    if not joinPattern then
        local fmt = rawget(_G, "ERR_GUILD_JOIN_S")
        if type(fmt) ~= "string" or not fmt:find("%%s") then fmt = "%s has joined the guild." end
        local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)")
        joinPattern = "^" .. p .. "$"
    end
    local ok, name = pcall(string.match, msg, joinPattern)
    if not ok then return nil end
    if name then
        name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H[^|]*|h", ""):gsub("|h", "")
        name = name:gsub("^%[", ""):gsub("%]$", "")
    end
    if validName(name) then return name end
    return nil
end

function W._ResetPattern() joinPattern = nil end

-- Self join: show the card once per character per guild.
function W.Seen(key)
    local st = charState()
    return st and key and st.seen[key] and true or false
end

function W.MarkSeen(key)
    local st = charState()
    if st and key then st.seen[key] = math.floor(now()) end
    if st then st.pending = nil end
end

function W.Pending()
    local st = charState()
    return st and st.pending and true or false
end

function W.SetPending(on)
    local st = charState()
    if st then st.pending = on and math.floor(now()) or nil end
end

function W.GreetText(name)
    local guild = (GW.Compat and GW.Compat.GetGuildName and GW.Compat.GetGuildName()) or (L().WEL_YOUR_GUILD or "the guild")
    return W.Clean(string.format(L().WEL_GREET_FMT or "Welcome to %s, %s!", guild, name or ""), 200)
end

local greeted = {}
-- Only from the Say welcome button.
function W.SayWelcome(name)
    if GW.Compat and GW.Compat.InCombat and GW.Compat.InCombat() then return false, "combat" end
    name = plain(name)
    if not validName(name) then return false, "bad" end
    if not inGuild() then return false, "no-guild" end
    local k = string.lower(name)
    if greeted[k] and now() - greeted[k] < W.GREET_COOLDOWN then return false, "already" end
    if not (GW.Compat and GW.Compat.SendGuildChat) then return false, "unavailable" end
    local ok, why = GW.Compat.SendGuildChat(W.GreetText(name))
    if ok then greeted[k] = now() end
    return ok, why
end

function W._Reset()
    pending, greeted = {}, {}
    joinPattern = nil
end
