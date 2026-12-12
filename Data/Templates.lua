-- Guild Gate — ready-made activity templates (0.1.0-alpha.36).
-- A template prefills the New Activity editor: title, type, size,
-- level range, roles needed, where and a short note. Players can save
-- their own (kept on this account, up to Templates.MAX_OWN).
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Templates = {}
GW.Data.Templates = Templates

Templates.MAX_OWN = 20

local function needs(t, h, d) return { tank = t, healer = h, damage = d } end

-- id, title, kind, size, levels, needs, where, note. Group sizes and
-- roles are sensible defaults for a guild run, not rules.
Templates.BUILTIN = {
    { id = "rfc", title = "Ragefire Chasm", kind = "runs", size = 5, levelMin = 13, levelMax = 18, needs = needs(1, 1, 3), where = "Orgrimmar" },
    { id = "dm", title = "Deadmines", kind = "runs", size = 5, levelMin = 17, levelMax = 26, needs = needs(1, 1, 3), where = "Westfall" },
    { id = "wc", title = "Wailing Caverns", kind = "runs", size = 5, levelMin = 17, levelMax = 24, needs = needs(1, 1, 3), where = "The Barrens" },
    { id = "sfk", title = "Shadowfang Keep", kind = "runs", size = 5, levelMin = 22, levelMax = 30, needs = needs(1, 1, 3), where = "Silverpine Forest" },
    { id = "stocks", title = "The Stockade", kind = "runs", size = 5, levelMin = 22, levelMax = 30, needs = needs(1, 1, 3), where = "Stormwind" },
    { id = "bfd", title = "Blackfathom Deeps", kind = "runs", size = 5, levelMin = 24, levelMax = 32, needs = needs(1, 1, 3), where = "Ashenvale" },
    { id = "gnomer", title = "Gnomeregan", kind = "runs", size = 5, levelMin = 29, levelMax = 38, needs = needs(1, 1, 3), where = "Dun Morogh" },
    { id = "rfk", title = "Razorfen Kraul", kind = "runs", size = 5, levelMin = 29, levelMax = 38, needs = needs(1, 1, 3), where = "The Barrens" },
    { id = "sm", title = "Scarlet Monastery", kind = "runs", size = 5, levelMin = 30, levelMax = 45, needs = needs(1, 1, 3), where = "Tirisfal Glades" },
    { id = "ulda", title = "Uldaman", kind = "runs", size = 5, levelMin = 41, levelMax = 51, needs = needs(1, 1, 3), where = "Badlands" },
    { id = "zf", title = "Zul'Farrak", kind = "runs", size = 5, levelMin = 42, levelMax = 54, needs = needs(1, 1, 3), where = "Tanaris" },
    { id = "mara", title = "Maraudon", kind = "runs", size = 5, levelMin = 46, levelMax = 55, needs = needs(1, 1, 3), where = "Desolace" },
    { id = "st", title = "Sunken Temple", kind = "runs", size = 5, levelMin = 50, levelMax = 60, needs = needs(1, 1, 3), where = "Swamp of Sorrows" },
    { id = "brd", title = "Blackrock Depths", kind = "runs", size = 5, levelMin = 52, levelMax = 60, needs = needs(1, 1, 3), where = "Blackrock Mountain" },
    { id = "dmaul", title = "Dire Maul", kind = "runs", size = 5, levelMin = 55, levelMax = 60, needs = needs(1, 1, 3), where = "Feralas" },
    { id = "strat", title = "Stratholme", kind = "runs", size = 5, levelMin = 58, levelMax = 60, needs = needs(1, 1, 3), where = "Eastern Plaguelands" },
    { id = "scholo", title = "Scholomance", kind = "runs", size = 5, levelMin = 58, levelMax = 60, needs = needs(1, 1, 3), where = "Western Plaguelands" },
    { id = "ubrs", title = "Upper Blackrock Spire", kind = "runs", size = 10, levelMin = 58, levelMax = 60, needs = needs(2, 3, 5), where = "Blackrock Mountain" },
    { id = "zg", title = "Zul'Gurub", kind = "runs", size = 20, levelMin = 60, levelMax = 60, needs = needs(2, 5, 13), where = "Stranglethorn Vale" },
    { id = "aq20", title = "Ruins of Ahn'Qiraj", kind = "runs", size = 20, levelMin = 60, levelMax = 60, needs = needs(2, 5, 13), where = "Silithus" },
    { id = "ony", title = "Onyxia's Lair", kind = "runs", size = 40, levelMin = 60, levelMax = 60, needs = needs(3, 9, 28), where = "Dustwallow Marsh" },
    { id = "mc", title = "Molten Core", kind = "runs", size = 40, levelMin = 60, levelMax = 60, needs = needs(4, 10, 26), where = "Blackrock Mountain" },
    { id = "bwl", title = "Blackwing Lair", kind = "runs", size = 40, levelMin = 60, levelMax = 60, needs = needs(4, 11, 25), where = "Blackrock Mountain" },
    { id = "wboss", title = "World boss", kind = "events", size = 40, levelMin = 60, levelMax = 60, needs = needs(3, 9, 28), where = "", note = "Azuregos, Kazzak or a dragon — meet up and wait for the spawn." },
    { id = "wsg", title = "Warsong Gulch premade", kind = "events", size = 10, levelMin = 10, levelMax = 60, needs = needs(0, 3, 7), where = "Battlemaster" },
    { id = "ab", title = "Arathi Basin premade", kind = "events", size = 15, levelMin = 20, levelMax = 60, needs = needs(0, 4, 11), where = "Battlemaster" },
    { id = "wpvp", title = "World PvP", kind = "events", size = 40, needs = needs(0, 8, 32), where = "Tarren Mill" },
    { id = "fish", title = "Fishing contest", kind = "social", where = "Booty Bay", note = "Bring a pole and some bait. Biggest catch wins." },
    { id = "level", title = "Leveling group", kind = "social", size = 5, needs = needs(1, 1, 3), where = "" },
    { id = "meet", title = "Guild meeting", kind = "social", where = "Guild hall", note = "Plans for the week, then questions." },
    { id = "photo", title = "Guild photo", kind = "social", where = "Capital city gates", note = "Wear your tabard." },
    { id = "party", title = "Guild party", kind = "social", where = "Goldshire Inn" },
}

local function L_() return GW.L or {} end

local function store()
    if not (GW.Storage and GW.Storage.Init) then return nil end
    GW.Storage.Init()
    local acc = GW.Storage.account
    if type(acc) ~= "table" then return nil end
    acc.templates = acc.templates or {}
    return acc.templates
end

local function copyT(t, own)
    if type(t) ~= "table" then return nil end
    local A = GW.Data and GW.Data.Activities
    local n = t.needs
    return {
        id = t.id, title = t.title or "", kind = t.kind or "events",
        size = A and A.CleanSize(t.size) or nil,
        levelMin = A and A.CleanLevel(t.levelMin) or nil,
        levelMax = A and A.CleanLevel(t.levelMax) or nil,
        needs = A and A.CleanNeeds(n) or nil,
        where = t.where or "", note = t.note or "", own = own and true or nil,
    }
end

function Templates.Builtin()
    local out, i = {}, nil
    for i = 1, #Templates.BUILTIN do out[i] = copyT(Templates.BUILTIN[i], false) end
    return out
end

function Templates.Own()
    local s, out = store(), {}
    if not s then return out end
    local i
    for i = 1, #s do
        if type(s[i]) == "table" then out[#out + 1] = copyT(s[i], true) end
    end
    return out
end

-- Own first (most recent first), then the ready-made ones.
function Templates.All()
    local out = Templates.Own()
    local b, i = Templates.Builtin(), nil
    for i = 1, #b do out[#out + 1] = b[i] end
    return out
end

function Templates.Get(id)
    local list, i = Templates.All(), nil
    for i = 1, #list do if list[i].id == id then return list[i] end end
    return nil
end

local function clean(s, n)
    if GW.Compat and GW.Compat.Plain then s = GW.Compat.Plain(s) end
    if type(s) ~= "string" then return "" end
    s = s:gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if #s > n then s = s:sub(1, n) end
    return s
end

-- Save the editor's fields as a template (same title replaces).
function Templates.Save(f)
    if GW.Data.GuildRules and not GW.Data.GuildRules.CanSaveTemplates() then return nil, "officer" end
    local s = store()
    if not s then return nil, "storage" end
    f = f or {}
    local title = clean(f.title, 60)
    if title == "" then return nil, "title" end
    local A = GW.Data and GW.Data.Activities
    local rec = {
        -- Same title (ignoring case and spacing) replaces; any letters,
        -- accented ones included, keep titles apart.
        id = "own:" .. (string.lower(title):gsub("%s+", " ")),
        title = title,
        kind = (f.kind == "runs" or f.kind == "social") and f.kind or "events",
        size = A and A.CleanSize(f.size) or nil,
        levelMin = A and A.CleanLevel(f.levelMin) or nil,
        levelMax = A and A.CleanLevel(f.levelMax) or nil,
        needs = A and A.CleanNeeds(f.needs) or nil,
        where = clean(f.where, 40),
        note = clean(f.description or f.note, 180),
    }
    local i
    for i = #s, 1, -1 do
        if type(s[i]) == "table" and s[i].id == rec.id then table.remove(s, i) end
    end
    table.insert(s, 1, rec)
    while #s > Templates.MAX_OWN do table.remove(s) end
    return copyT(rec, true)
end

function Templates.Delete(id)
    local s = store()
    if not s or type(id) ~= "string" then return false end
    local i
    for i = #s, 1, -1 do
        if type(s[i]) == "table" and s[i].id == id then table.remove(s, i); return true end
    end
    return false
end

-- A short line: "5-man · Lv 17–26 · 1 tank, 1 healer, 3 damage".
function Templates.Summary(t)
    if type(t) ~= "table" then return "" end
    local L = L_()
    local parts = {}
    if t.size then
        parts[#parts + 1] = string.format(t.size > 5 and (L.TPL_RAID or "%d-player raid") or (L.TPL_PARTY or "%d-player group"), t.size)
    end
    if t.levelMin or t.levelMax then
        if t.levelMin and t.levelMax and t.levelMin ~= t.levelMax then
            parts[#parts + 1] = string.format(L.TPL_LEVELS or "Lv %d–%d", t.levelMin, t.levelMax)
        else
            parts[#parts + 1] = string.format(L.TPL_LEVEL or "Lv %d", t.levelMin or t.levelMax)
        end
    end
    if t.needs then
        -- 0.1.0-alpha.37: "1 tank, 3 healers, 26 damage".
        parts[#parts + 1] = GW.Plural(t.needs.tank or 0, "TPL_TANK1", "TPL_TANKS", "%d tank", "%d tanks")
            .. ", " .. GW.Plural(t.needs.healer or 0, "TPL_HEALER1", "TPL_HEALERS", "%d healer", "%d healers")
            .. ", " .. string.format(L.TPL_DAMAGE or "%d damage", t.needs.damage or 0)
    end
    return table.concat(parts, "  ·  ")
end
