-- Guild Gate — crafting directory (0.1.0-alpha.37).
-- Who in the guild can craft what. Each Guild Gate user shares their
-- own professions (skill and a recipe count, op "F") and, in parts,
-- their recipe names (op "Y"). Recipes are read only when the player
-- opens their own profession window: Guild Gate never opens one, and
-- never touches the game's profession UI. A recipe list is accepted
-- only when it matches the fingerprint its owner announced, so nobody
-- can put words in someone else's recipe book.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Craft = {}
GW.Data = GW.Data or {}
GW.Data.Crafting = Craft

Craft.MAX_RECIPES = 400
Craft.MAX_PARTS = 160
Craft.CHUNK = 190

-- English profession names (the client's skill lines) -> key.
Craft.PROFS = {
    { key = "alchemy",        name = "Alchemy",        crafts = true },
    { key = "blacksmithing",  name = "Blacksmithing",  crafts = true },
    { key = "enchanting",     name = "Enchanting",     crafts = true },
    { key = "engineering",    name = "Engineering",    crafts = true },
    { key = "leatherworking", name = "Leatherworking", crafts = true },
    { key = "tailoring",      name = "Tailoring",      crafts = true },
    { key = "jewelcrafting",  name = "Jewelcrafting",  crafts = true },
    { key = "inscription",    name = "Inscription",    crafts = true },
    { key = "cooking",        name = "Cooking",        crafts = true },
    { key = "firstaid",       name = "First Aid",      crafts = true },
    { key = "mining",         name = "Mining",         crafts = true },
    { key = "herbalism",      name = "Herbalism" },
    { key = "skinning",       name = "Skinning" },
    { key = "fishing",        name = "Fishing" },
}
local BY_KEY, BY_NAME = {}, {}
do
    local i
    for i = 1, #Craft.PROFS do
        local p = Craft.PROFS[i]
        BY_KEY[p.key] = p
        BY_NAME[string.lower(p.name)] = p
    end
    BY_NAME["smelting"] = BY_KEY.mining
end

local function now()
    -- 0.1.0-alpha.37: realm time (GW.Time), the same clock Reminders
    -- and other guildmates use for request end times.
    if GW.Time and GW.Time.Now then return GW.Time.Now() end
    if time then return time() end
    return 0
end

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function isSecret(v)
    return GW.Compat and GW.Compat.IsSecret and GW.Compat.IsSecret(v) or false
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

local chunkBuf, answered, asked = {}, {}, {}
local stagingGuild
local function bucket()
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil end
    local b, key = GW.Storage.GuildBucket()
    key = key or (GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey())
    if key ~= stagingGuild then
        chunkBuf, answered, asked = {}, {}, {}
        stagingGuild = key
    end
    if b then b.crafters = b.crafters or {} end
    return b
end

local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_CRAFTING") end
end

local function validName(n)
    n = plain(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c|]")
end

function Craft.Prof(key) return BY_KEY[key or ""] end
function Craft.ProfKey(name)
    name = plain(name)
    if type(name) ~= "string" then return nil end
    local p = BY_NAME[string.lower(name)]
    return p and p.key or nil
end
function Craft.ProfLabel(key)
    local p = BY_KEY[key or ""]
    local L = GW.L or {}
    return (p and (L["PROF_" .. string.upper(p.key)] or p.name)) or tostring(key or "")
end

function Craft.CleanRecipe(s)
    s = plain(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("[%c|%^~,:\\]", " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if #s > 48 then s = s:sub(1, 48) end
    return s
end

-- 24-bit fingerprint of a sorted recipe list (exact in Lua 5.1 doubles).
function Craft.Hash(list)
    local h, i, j = 5381, nil, nil
    for i = 1, #list do
        local s = list[i]
        for j = 1, #s do h = (h * 33 + string.byte(s, j)) % 16777216 end
        h = (h * 33 + 10) % 16777216
    end
    return string.format("%06x", h)
end

local function sortedUnique(list)
    local seen, out, i = {}, {}, nil
    for i = 1, #list do
        local s = list[i]
        if s ~= "" and not seen[string.lower(s)] then
            seen[string.lower(s)] = true
            out[#out + 1] = s
        end
    end
    table.sort(out, function(a, b) return string.lower(a) < string.lower(b) end)
    while #out > Craft.MAX_RECIPES do table.remove(out) end
    return out
end
Craft._SortedUnique = sortedUnique

local function record(name, create)
    local b = bucket()
    if not b or not validName(name) then return nil end
    local k = string.lower(name)
    local r = b.crafters[k]
    if not r and create then
        r = { name = name, rev = 0, updated = 0, profs = {} }
        b.crafters[k] = r
    end
    return r
end
Craft._Record = record

-- ------------------------------------------------------------ own data

local function mine(create)
    local me = playerName()
    return me and record(me, create) or nil
end

local function bumpAndShare(r, profKeys)
    r.rev = (tonumber(r.rev) or 0) + 1
    r.updated = now()
    notify()
    if GW.Sync and GW.Sync.BroadcastCrafting then pcall(GW.Sync.BroadcastCrafting, profKeys) end
end

-- Skill lines: which professions, and their skill. Cheap (about 20 lines).
function Craft.ScanSkills()
    if not (GetNumSkillLines and GetSkillLineInfo) then return false end
    local ok, n = pcall(GetNumSkillLines)
    if not ok or type(n) ~= "number" or isSecret(n) then return false end
    local seen, changed = {}, false
    local r = mine(true)
    if not r then return false end
    local i
    for i = 1, math.min(n, 80) do
        local ok2, name, header, _, rank, _, _, maxRank = pcall(GetSkillLineInfo, i)
        if ok2 and not isSecret(header) and not header and not isSecret(name) and not isSecret(rank) then
            local key = Craft.ProfKey(name)
            rank, maxRank = tonumber(plain(rank)), tonumber(plain(maxRank))
            if key and rank then
                seen[key] = true
                local p = r.profs[key]
                if not p then
                    p = { skill = 0, max = 0, count = 0, hash = Craft.Hash({}), recipes = {} }
                    r.profs[key] = p
                    changed = true
                end
                if p.skill ~= rank or p.max ~= (maxRank or 0) then
                    p.skill, p.max = rank, maxRank or 0
                    changed = true
                end
            end
        end
    end
    -- A profession you no longer have (unlearned) is dropped. Only when
    -- the scan saw at least one profession, so a collapsed header or an
    -- unready list never wipes the record.
    if next(seen) then
        local k
        for k in pairs(r.profs) do
            if not seen[k] then r.profs[k] = nil; changed = true end
        end
    end
    if changed then bumpAndShare(r, {}) end
    return changed
end

-- Merge a recipe list read from the player's own open profession window.
-- A union, so a search filter or collapsed header in that window can
-- never make recipes disappear.
function Craft.MergeOwn(profName, rank, maxRank, names)
    local key = Craft.ProfKey(profName)
    if not key or type(names) ~= "table" then return false end
    local r = mine(true)
    if not r then return false end
    local p = r.profs[key]
    if not p then
        p = { skill = 0, max = 0, count = 0, hash = Craft.Hash({}), recipes = {} }
        r.profs[key] = p
    end
    local all, i = {}, nil
    for i = 1, #(p.recipes or {}) do all[#all + 1] = p.recipes[i] end
    for i = 1, #names do
        local s = Craft.CleanRecipe(names[i])
        if s ~= "" then all[#all + 1] = s end
    end
    local list = sortedUnique(all)
    local h = Craft.Hash(list)
    rank, maxRank = tonumber(plain(rank)), tonumber(plain(maxRank))
    local changed = h ~= p.hash
    if rank and rank ~= p.skill then p.skill = rank; changed = true end
    if maxRank and maxRank ~= p.max then p.max = maxRank; changed = true end
    if not changed then return false end
    p.recipes, p.hash, p.count, p.rhash = list, h, #list, h
    bumpAndShare(r, { key })
    return true
end

local function scanTradeSkill()
    if not (GetTradeSkillLine and GetNumTradeSkills and GetTradeSkillInfo) then return false end
    -- A linked/guild profession book is not mine: never attribute it to me.
    for _, fn in ipairs({ IsTradeSkillLinked, IsTradeSkillGuild }) do
        if type(fn) == "function" then
            local ok, linked = pcall(fn)
            if ok and (isSecret(linked) or linked) then return false end
        end
    end
    local ok, name, rank, maxRank = pcall(GetTradeSkillLine)
    if not ok or isSecret(name) then return false end
    local okN, n = pcall(GetNumTradeSkills)
    if not okN or type(n) ~= "number" or isSecret(n) then return false end
    local names, i = {}, nil
    for i = 1, math.min(n, 600) do
        local ok2, rn, kind = pcall(GetTradeSkillInfo, i)
        if ok2 and not isSecret(kind) and kind ~= "header" and kind ~= "subheader" and not isSecret(rn) and type(rn) == "string" then
            names[#names + 1] = rn
        end
    end
    return Craft.MergeOwn(name, rank, maxRank, names)
end

local function scanCraft()
    -- Enchanting on classic clients uses the separate Craft window.
    local getLine = GetCraftDisplaySkillLine or GetCraftSkillLine
    if not (getLine and GetNumCrafts and GetCraftInfo) then return false end
    local ok, name, rank, maxRank = pcall(getLine)
    if not ok or isSecret(name) then return false end
    local okN, n = pcall(GetNumCrafts)
    if not okN or type(n) ~= "number" or isSecret(n) then return false end
    local names, i = {}, nil
    for i = 1, math.min(n, 600) do
        local ok2, rn, _, kind = pcall(GetCraftInfo, i)
        if ok2 and not isSecret(kind) and kind ~= "header" and not isSecret(rn) and type(rn) == "string" then
            names[#names + 1] = rn
        end
    end
    return Craft.MergeOwn(name, rank, maxRank, names)
end

local pendingScan = {}
local function deferScan(kind, delay)
    if pendingScan[kind] then return end
    pendingScan[kind] = true
    local function run()
        pendingScan[kind] = nil
        local fn = (kind == "trade" and scanTradeSkill) or (kind == "craft" and scanCraft) or Craft.ScanSkills
        pcall(fn)
    end
    if GW.Compat and GW.Compat.After then GW.Compat.After(delay, run) else run() end
end
Craft._ScanTradeSkill, Craft._ScanCraft = scanTradeSkill, scanCraft

-- The events fire only when the player opens (or changes) their own
-- profession window, or learns a skill. One deferred read each.
function Craft.Init()
    if Craft._inited or not (GW.Events and GW.Events.On) then return end
    Craft._inited = true
    GW.Events.On("TRADE_SKILL_SHOW", function() deferScan("trade", 0.5) end, "crafting")
    GW.Events.On("TRADE_SKILL_UPDATE", function() deferScan("trade", 1) end, "crafting")
    GW.Events.On("CRAFT_SHOW", function() deferScan("craft", 0.5) end, "crafting")
    GW.Events.On("CRAFT_UPDATE", function() deferScan("craft", 1) end, "crafting")
    GW.Events.On("SKILL_LINES_CHANGED", function() deferScan("skills", 3) end, "crafting")
    deferScan("skills", 0)
end

-- ------------------------------------------------------------ wire

-- F body: "key:skill:max:count:hash,..."
function Craft.SummaryFields(name)
    local r = record(name or playerName() or "", false)
    if not r then return nil end
    local parts, k, p = {}, nil, nil
    local keys = {}
    for k in pairs(r.profs) do keys[#keys + 1] = k end
    table.sort(keys)
    local i
    for i = 1, #keys do
        p = r.profs[keys[i]]
        parts[#parts + 1] = string.format("%s:%d:%d:%d:%s", keys[i], p.skill or 0, p.max or 0, p.count or 0, p.hash or "")
    end
    return { 1, "F", r.name, r.rev or 0, table.concat(parts, ",") }
end

-- Y parts for one profession of a crafter we hold a full list for.
function Craft.ChunkFields(name, key)
    local r = record(name or "", false)
    local p = r and r.profs[key or ""]
    if not p or type(p.recipes) ~= "table" or p.rhash ~= p.hash then return {} end
    local chunks, cur, i = {}, "", nil
    -- Room left after "1|Y|name|key|hash|nn|nn|" in a 255-byte message.
    local room = math.min(Craft.CHUNK, 255 - (#r.name + #key + 6 + 18))
    for i = 1, #p.recipes do
        local s = p.recipes[i]
        if cur ~= "" and #cur + 1 + #s > room then
            chunks[#chunks + 1] = cur
            cur = s
        else
            cur = (cur == "") and s or (cur .. "^" .. s)
        end
    end
    chunks[#chunks + 1] = cur
    local out, n = {}, math.min(#chunks, Craft.MAX_PARTS)
    for i = 1, n do out[i] = { 1, "Y", r.name, key, p.hash, i, n, chunks[i] } end
    return out
end

local function intOk(v, lo, hi)
    v = tonumber(plain(v))
    return v and v == math.floor(v) and v >= lo and v <= hi and v or nil
end

function Craft.ApplySummary(p, sender)
    sender = plain(sender)
    local owner = plain(p[3])
    if not validName(owner) or not validName(sender) then return false, "bad" end
    if not samePlayer(owner, sender) then return false, "denied" end
    local rev = intOk(p[4], 1, 1e9)
    if not rev then return false, "bad" end
    local r = record(owner, false)
    if r and (tonumber(r.rev) or 0) >= rev then return true, "older" end
    r = record(owner, true)
    if not r then return false, "no-guild" end
    local profs, entry = {}, nil
    for entry in string.gmatch(plain(p[5]) or "", "[^,]+") do
        local k, sk, mx, ct, h = entry:match("^(%l+):(%d+):(%d+):(%d+):(%x*)$")
        if k and BY_KEY[k] then
            local old = r.profs[k] or {}
            local np = {
                skill = math.min(tonumber(sk) or 0, 1000), max = math.min(tonumber(mx) or 0, 1000),
                count = math.min(tonumber(ct) or 0, Craft.MAX_RECIPES), hash = h:sub(1, 6),
                recipes = old.recipes, rhash = old.rhash,
            }
            profs[k] = np
        end
    end
    r.profs, r.rev, r.updated, r.name = profs, rev, now(), owner
    notify()
    return true
end




function Craft.ApplyChunk(p, sender)
    local owner, key, hash = plain(p[3]), plain(p[4]), plain(p[5])
    if not validName(owner) or not BY_KEY[key or ""] or type(hash) ~= "string" or not hash:match("^%x%x%x%x%x%x$") then
        return false, "bad"
    end
    local part, parts = intOk(p[6], 1, Craft.MAX_PARTS), intOk(p[7], 1, Craft.MAX_PARTS)
    if not part or not parts or part > parts then return false, "bad" end
    local r = record(owner, false)
    local pr = r and r.profs[key]
    -- Only lists the owner announced, and only ones we do not have yet.
    if not pr or pr.hash ~= hash then return false, "missing" end
    local bk = string.lower(owner) .. "\n" .. key .. "\n" .. hash
    answered[bk] = now()
    if pr.rhash == hash then return true, "have" end
    local buf = chunkBuf[bk]
    if not buf or buf.parts ~= parts then
        buf = { parts = parts, got = {}, n = 0 }
        chunkBuf[bk] = buf
    end
    if not buf.got[part] then
        local list, s = {}, nil
        for s in string.gmatch(plain(p[8]) or "", "[^%^]+") do
            local c = Craft.CleanRecipe(s)
            if c ~= "" then list[#list + 1] = c end
        end
        buf.got[part] = list
        buf.n = buf.n + 1
    end
    if buf.n < buf.parts then return true, "part" end
    chunkBuf[bk] = nil
    local all, i, j = {}, nil, nil
    for i = 1, buf.parts do for j = 1, #buf.got[i] do all[#all + 1] = buf.got[i][j] end end
    local list = sortedUnique(all)
    if Craft.Hash(list) ~= hash then return false, "hash" end
    pr.recipes, pr.rhash, pr.count = list, hash, #list
    notify()
    return true
end

-- A guildmate asks for a recipe list ("Z"). Answer when we hold it:
-- the owner always, anyone else only when the owner has not been heard
-- from lately. One answer per list per two minutes, from anyone.
function Craft.ShouldAnswer(owner, key, hash, ownerRecent, cursor)
    local r = record(owner or "", false)
    local pr = r and r.profs[key or ""]
    if not pr or pr.hash ~= hash or pr.rhash ~= hash then return false end
    local bk = string.lower(owner) .. "\n" .. key .. "\n" .. hash .. ":" .. tostring(cursor or 1)
    if answered[bk] and now() - answered[bk] < 120 then return false end
    local me = playerName()
    if not samePlayer(owner, me) and ownerRecent then return false end
    answered[bk] = now()
    return true
end

-- Lists we know exist (from a summary) but do not hold yet.

function Craft.Missing(limit)
    local b = bucket()
    local out = {}
    if not b then return out end
    local t = now()
    local k, r
    for k, r in pairs(b.crafters) do
        if type(r) == "table" and type(r.profs) == "table" and not samePlayer(r.name, playerName()) then
            local pk, pr
            for pk, pr in pairs(r.profs) do
                if (pr.count or 0) > 0 and pr.hash and pr.rhash ~= pr.hash then
                    local ak = k .. "\n" .. pk .. "\n" .. pr.hash
                    if true then
                        local buf = chunkBuf[ak]
                        local cursor = 1
                        if buf then
                            while buf.got[cursor] and cursor < buf.parts do cursor = cursor + 1 end
                        end
                        -- Each pull asks for at most twelve parts. The
                        -- next batch has its own dedupe/throttle key.
                        local askKey = ak .. ":" .. cursor
                        if not asked[askKey] or t - asked[askKey] >= 120 then
                            out[#out + 1] = { owner = r.name, key = pk, hash = pr.hash, ak = askKey, cursor = cursor }
                        end
                    end
                end
            end
        end
    end
    table.sort(out, function(x, y) return x.ak < y.ak end)
    while #out > (limit or 2) do table.remove(out) end
    local i
    for i = 1, #out do asked[out[i].ak] = t end
    return out
end

-- ------------------------------------------------------------ queries

local function onlineMap()
    local map = {}
    if GW.Data and GW.Data.Members and GW.Data.Members.All then
        local ok, list = pcall(GW.Data.Members.All)
        if ok and type(list) == "table" then
            local i
            for i = 1, #list do
                local m = list[i]
                if type(m) == "table" and type(m.name) == "string" then
                    map[string.lower(m.name)] = m.online and true or false
                    local short = m.name:match("^([^-]+)")
                    if short then map[string.lower(short)] = m.online and true or false end
                end
            end
        end
    end
    return map
end

-- Every crafter of a profession: { name, skill, max, count, online }.
function Craft.Crafters(key)
    local b = bucket()
    local out = {}
    if not b then return out end
    local on = onlineMap()
    local _, r
    for _, r in pairs(b.crafters) do
        local p = type(r) == "table" and type(r.profs) == "table" and r.profs[key]
        if p then
            out[#out + 1] = { name = r.name, skill = p.skill or 0, max = p.max or 0, count = p.count or 0,
                known = p.rhash == p.hash, online = on[string.lower(r.name)] }
        end
    end
    table.sort(out, function(x, y)
        if x.skill ~= y.skill then return x.skill > y.skill end
        return string.lower(x.name) < string.lower(y.name)
    end)
    return out
end

-- Profession overview: { key, label, crafters = {...} } for professions
-- anyone has, crafting ones first.
function Craft.Overview()
    local out, i = {}, nil
    for i = 1, #Craft.PROFS do
        local p = Craft.PROFS[i]
        local list = Craft.Crafters(p.key)
        if #list > 0 then out[#out + 1] = { key = p.key, label = Craft.ProfLabel(p.key), crafters = list, crafts = p.crafts } end
    end
    return out
end

-- Search recipe names (plain substring, case-insensitive).
-- Returns { recipe, key, crafters = { {name, skill, online} } }, sorted.
function Craft.Search(query, profKey, limit)
    query = plain(query)
    if type(query) ~= "string" then query = "" end
    query = string.lower(query:gsub("^%s+", ""):gsub("%s+$", ""))
    local b = bucket()
    local out, index = {}, {}
    if not b or #query < 2 then return out end
    local on = onlineMap()
    local _, r
    for _, r in pairs(b.crafters) do
        if type(r) == "table" and type(r.profs) == "table" then
            local pk, pr
            for pk, pr in pairs(r.profs) do
                if (not profKey or profKey == pk) and type(pr.recipes) == "table" then
                    local i
                    for i = 1, #pr.recipes do
                        local s = pr.recipes[i]
                        if string.find(string.lower(s), query, 1, true) then
                            local k = pk .. "\n" .. string.lower(s)
                            local hit = index[k]
                            if not hit then
                                hit = { recipe = s, key = pk, crafters = {} }
                                index[k] = hit
                                out[#out + 1] = hit
                            end
                            hit.crafters[#hit.crafters + 1] = { name = r.name, skill = pr.skill or 0, online = on[string.lower(r.name)] }
                        end
                    end
                end
            end
        end
    end
    table.sort(out, function(x, y)
        local a, c = string.lower(x.recipe), string.lower(y.recipe)
        if a ~= c then return a < c end
        return x.key < y.key
    end)
    local i
    for i = 1, #out do
        table.sort(out[i].crafters, function(x, y)
            if (x.online and 1 or 0) ~= (y.online and 1 or 0) then return x.online and true or false end
            return string.lower(x.name) < string.lower(y.name)
        end)
    end
    limit = limit or 200
    while #out > limit do table.remove(out) end
    return out
end

function Craft.MyProfessions()
    local r = mine(false)
    local out = {}
    if not r then return out end
    local i
    for i = 1, #Craft.PROFS do
        local p = r.profs[Craft.PROFS[i].key]
        if p then out[#out + 1] = { key = Craft.PROFS[i].key, skill = p.skill or 0, max = p.max or 0, count = p.count or 0 } end
    end
    return out
end

-- "Request a craft": a crafting request naming the recipe (and crafter).
function Craft.RequestCraft(recipe, crafter, key)
    recipe = Craft.CleanRecipe(recipe)
    if recipe == "" then return nil, "title" end
    if not (GW.Data and GW.Data.Requests and GW.Data.Requests.Create) then return nil, "denied" end
    local L = GW.L or {}
    local title = string.format(L.CRAFT_REQ_TITLE or "Craft: %s", recipe)
    local desc
    if type(crafter) == "table" then
        local names, i = {}, nil
        for i = 1, math.min(#crafter, 3) do
            if validName(crafter[i]) then names[#names + 1] = plain(crafter[i]) end
        end
        if #names == 1 then
            crafter = names[1]
        else
            crafter = nil
            if #names > 1 then
                local last = table.remove(names)
                desc = string.format(L.CRAFT_REQ_DESC_ANY or "Could %s or %s craft %s for me? I can bring the materials.",
                    table.concat(names, ", "), last, recipe)
            end
        end
    end
    if desc then
        -- written above
    elseif validName(crafter) then
        desc = string.format(L.CRAFT_REQ_DESC_FOR or "Could %s craft %s for me? I can bring the materials.", crafter, recipe)
    else
        desc = string.format(L.CRAFT_REQ_DESC or "Looking for someone who can craft %s. I can bring the materials.", recipe)
    end
    local R = GW.Data.Requests
    return R.Create({
        title = title, category = "crafting", description = desc,
        target = validName(crafter) and crafter or nil,
        expiresIn = R.ExpirySeconds(R.DefaultExpiry("crafting")),
    })
end

function Craft._Reset()
    chunkBuf, answered, asked, pendingScan = {}, {}, {}, {}
end
