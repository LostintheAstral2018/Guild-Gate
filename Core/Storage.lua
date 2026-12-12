-- Guild Gate — versioned SavedVariables.
-- Account preferences, a guild-scoped cache, and character-private
-- notes live in separate tables. A guild change never discloses the
-- previous guild's notes.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Storage = {}
GW.Storage = Storage

local ACCOUNT_DEFAULTS = {
    schema = 2,
    settings = {
        scale = 1,
        textScale = 1,
        reducedMotion = false,
        sound = true,
        reminders = true, -- quiet activity reminders; can be turned off
        -- 0.1.0-alpha.35: nudges at the real time (signed-up, timed activities)
        remindSoon = true, remindLead = 15, remindAtStart = true,
        remindAlert = true, remindSound = true,
        storyMode = true, -- 0.1.0-alpha.33: hide [spoiler] text in guild posts
        greeter = true, -- 0.1.0-alpha.38: offer to say welcome when someone joins
        replaceGuildKey = true, -- leftover; ignored from 0.1.0-alpha.17 (always on)
        point = "CENTER",
        x = 0,
        y = 0,
    },
}

local CHAR_DEFAULTS = {
    schema = 2,
    lastTab = "home",
    reminded = {
        -- [activityId] = "YYYY-MM-DD"  (once-a-day quiet reminder)
    },
    privateNotes = {
        -- [guildKey] = { [memberKey] = { text = "", updated = n } }
    },
    -- Local retention choice after a guild change is left for a later
    -- release; notes stay stored under their original guild key and
    -- are simply not shown for a different guild.
}

local function deepcopy(src)
    if type(src) ~= "table" then return src end
    local t = {}
    local k, v
    for k, v in pairs(src) do
        t[k] = deepcopy(v)
    end
    return t
end

local function fill(dst, defaults)
    if type(dst) ~= "table" then dst = {} end
    local k, v
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            dst[k] = fill(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

function Storage.Init()
    local acc = _G.GuildWaystationDB
    local ch  = _G.GuildWaystationCharDB
    if type(acc) ~= "table" then acc = {} end
    if type(ch)  ~= "table" then ch  = {} end
    if GW.Migrations and GW.Migrations.Run then
        acc, ch = GW.Migrations.Run(acc, ch)
    end
    acc = fill(acc, ACCOUNT_DEFAULTS)
    ch  = fill(ch, CHAR_DEFAULTS)
    acc.schema = acc.schema or GW.SCHEMA
    ch.schema  = ch.schema or GW.SCHEMA
    -- Window scale is retired: the frame is a single fixed size.
    -- Ignore any saved scale from an earlier alpha and pin it to 1.
    acc.settings = acc.settings or {}
    acc.settings.scale = 1
    acc.shared = acc.shared or {}
    _G.GuildWaystationDB = acc
    _G.GuildWaystationCharDB = ch
    Storage.account = acc
    Storage.char = ch
    return acc, ch
end

function Storage.Get(key, default)
    Storage.Init()
    local s = Storage.account and Storage.account.settings
    if not s then return default end
    if s[key] == nil then return default end
    return s[key]
end

function Storage.Set(key, value)
    Storage.Init()
    Storage.account.settings[key] = value
end

function Storage.ResetPersonalSettings()
    Storage.Init()
    -- Keep schema. Replace settings only. Private notes stay.
    local notes = Storage.char.privateNotes
    local last = Storage.char.lastTab
    Storage.account.settings = deepcopy(ACCOUNT_DEFAULTS.settings)
    Storage.char.lastTab = last or "home"
    Storage.char.privateNotes = notes
    return Storage.account.settings
end

function Storage.GetLastTab()
    Storage.Init()
    return Storage.char.lastTab or "home"
end

function Storage.SetLastTab(id)
    Storage.Init()
    if Storage.char.lastTab == id then return end
    Storage.char.lastTab = id
end

local function memberKey(member)
    local function plain(v)
        if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
        return v
    end
    if type(member) == "string" then
        member = plain(member)
        if type(member) ~= "string" or member == "" then return nil end
        return member
    end
    if type(member) ~= "table" then return nil end
    local guid = plain(member.guid)
    if type(guid) == "string" and guid ~= "" then
        return "guid:" .. guid
    end
    local name = plain(member.name)
    if type(name) == "string" and name ~= "" then
        return "name:" .. name
    end
    return nil
end

function Storage.GetPrivateNote(guildKey, member)
    Storage.Init()
    if type(guildKey) ~= "string" or guildKey == "" then return "" end
    local mk = memberKey(member)
    if not mk then return "" end
    local g = Storage.char.privateNotes[guildKey]
    if not g or not g[mk] then return "" end
    return tostring(g[mk].text or "")
end

function Storage.SetPrivateNote(guildKey, member, text)
    Storage.Init()
    if type(guildKey) ~= "string" or guildKey == "" then return false end
    local mk = memberKey(member)
    if not mk then return false end
    Storage.char.privateNotes[guildKey] = Storage.char.privateNotes[guildKey] or {}
    Storage.char.privateNotes[guildKey][mk] = {
        text = tostring(text or ""),
        updated = (time and time()) or 0,
        -- Display name is stored only as a local label, not a sharing key.
        label = (type(member) == "table" and member.name) or tostring(member),
    }
    return true
end

function Storage.Defaults()
    return deepcopy(ACCOUNT_DEFAULTS), deepcopy(CHAR_DEFAULTS)
end


-- Guild-scoped shared data (activities, requests, chronicle, peers).
-- Lives on the account SavedVariables so alts in the same guild see
-- the same local copy. A different guild's bucket is never shown.
function Storage.GuildBucket()
    Storage.Init()
    if not (GW.Identity and GW.Identity.GuildKey) then return nil, nil end
    local key = GW.Identity.GuildKey()
    if type(key) ~= "string" or key == "" then return nil, nil end
    Storage.account.shared = Storage.account.shared or {}
    local b = Storage.account.shared[key]
    if type(b) ~= "table" then
        b = { activities = {}, requests = {}, chronicle = {}, peers = {} }
        Storage.account.shared[key] = b
    end
    b.activities = b.activities or {}
    b.requests = b.requests or {}
    b.chronicle = b.chronicle or {}
    b.peers = b.peers or {}
    return b, key
end
