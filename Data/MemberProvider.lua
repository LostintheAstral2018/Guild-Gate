-- Guild Gate — roster snapshot, search, sort and filters.
-- All data comes from the native guild roster. No invented members.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Members = {}
GW.Data.Members = Members

local cache = { list = nil, at = 0 }

function Members.Invalidate()
    cache.list = nil
end

function Members.All()
    if cache.list then return cache.list end
    local list = {}
    if not GW.Compat.IsInGuild() then
        cache.list = list
        return list
    end
    GW.Compat.EnsureOfflineVisible()
    local total = GW.Compat.GetNumMembers()
    local i
    for i = 1, total do
        local m = GW.Compat.GetMember(i)
        if m then
            list[#list + 1] = m
        end
    end
    cache.list = list
    return list
end

local function lower(s)
    if GW.Compat and GW.Compat.SafeLower then
        return GW.Compat.SafeLower(s)
    end
    if type(s) ~= "string" then return "" end
    return string.lower(s)
end

local function less(a, b)
    if GW.Compat and GW.Compat.SafeLess then
        return GW.Compat.SafeLess(a, b)
    end
    return a < b
end

local function rankMatch(memberRank, want)
    if GW.Compat and GW.Compat.SafeEqual then
        return GW.Compat.SafeEqual(memberRank, want)
    end
    return memberRank == want
end

local function haystack(m, includeOfficer)
    local parts = {
        m.name or "",
        m.shortName or "",
        m.realm or "",
        m.class or "",
        m.rank or "",
        m.zone or "",
        m.publicNote or "",
    }
    if includeOfficer then
        parts[#parts + 1] = m.officerNote or ""
    end
    return lower(table.concat(parts, "\n"))
end

local function hayFind(m, includeOfficer, search)
    local hay = haystack(m, includeOfficer)
    if GW.Compat and GW.Compat.SafeFind then
        return GW.Compat.SafeFind(hay, search, 1, true) ~= nil
    end
    if type(hay) ~= "string" then return false end
    return hay:find(search, 1, true) ~= nil
end


local function cmp(a, b, field)
    if field == "level" then
        local la, lb = tonumber(a.level) or 0, tonumber(b.level) or 0
        if la ~= lb then return la < lb end
        return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
    end
    if field == "rank" then
        local ra, rb = tonumber(a.rankIndex) or 99, tonumber(b.rankIndex) or 99
        if ra ~= rb then return ra < rb end
        return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
    end
    if field == "class" then
        local ca, cb = lower(a.class), lower(b.class)
        if ca ~= cb then return less(ca, cb) end
        return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
    end
    if field == "online" then
        -- Ascending: offline first. Default sortDir for Status is desc
        -- (online first).
        if (a.online and true or false) ~= (b.online and true or false) then
            return not a.online
        end
        return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
    end
    if field == "zone" then
        local za, zb = lower(a.zone or a.area), lower(b.zone or b.area)
        if za ~= zb then return less(za, zb) end
        return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
    end
    -- name
    return less(lower(a.shortName or a.name), lower(b.shortName or b.name))
end

function Members.Ranks()
    local seen, out = {}, {}
    local list = Members.All()
    local i
    for i = 1, #list do
        local r = list[i].rank
        if GW.Compat and GW.Compat.Plain then r = GW.Compat.Plain(r) end
        if type(r) == "string" and r ~= "" and not seen[r] then
            seen[r] = true
            out[#out + 1] = { name = r, index = list[i].rankIndex }
        end
    end
    table.sort(out, function(a, b)
        local ia, ib = tonumber(a.index) or 99, tonumber(b.index) or 99
        if ia ~= ib then return ia < ib end
        return less(lower(a.name), lower(b.name))
    end)
    return out
end

function Members.Query(opts)
    opts = opts or {}
    local search = lower(opts.search or "")
    local onlineOnly = opts.onlineOnly and true or false
    local rank = opts.rank  -- rank name, or nil for all
    local sort = opts.sort or "name"
    if sort == "icon" then sort = "class" end
    if sort == "status" then sort = "online" end
    local sortDir = opts.sortDir
    if sortDir ~= "asc" and sortDir ~= "desc" then
        if sort == "level" or sort == "online" then
            sortDir = "desc"
        else
            sortDir = "asc"
        end
    end
    local includeOfficer = GW.Permissions.CanViewOfficerNotes()
    local src = Members.All()
    local out = {}
    local i
    for i = 1, #src do
        local m = src[i]
        if onlineOnly and not m.online then
            -- skip
        elseif rank and rank ~= "" and not rankMatch(m.rank, rank) then
            -- skip
        elseif search ~= "" and not hayFind(m, includeOfficer, search) then
            -- skip
        else
            out[#out + 1] = m
        end
    end
    if sortDir == "desc" then
        table.sort(out, function(a, b) return cmp(b, a, sort) end)
    else
        table.sort(out, function(a, b) return cmp(a, b, sort) end)
    end
    return out
end

function Members.Get(key)
    if GW.Compat and GW.Compat.Plain then key = GW.Compat.Plain(key) end
    if key == nil or key == "" then return nil end
    local list = Members.All()
    local i
    local function match(m)
        if not m then return false end
        if GW.Compat and GW.Compat.SafeEqual and m.guid and GW.Compat.SafeEqual(m.guid, key) then
            return true
        end
        if (not (GW.Compat and GW.Compat.SafeEqual)) and m.guid and m.guid == key then
            return true
        end
        if GW.Compat and GW.Compat.NamesEqual then
            if GW.Compat.NamesEqual(m.name, key) or GW.Compat.NamesEqual(m.shortName, key) then
                return true
            end
            return false
        end
        if type(key) ~= "string" then return false end
        local k = lower(key)
        if m.name and lower(m.name) == k then return true end
        if m.shortName and lower(m.shortName) == k then return true end
        return false
    end
    for i = 1, #list do
        if match(list[i]) then return list[i] end
    end
    return nil
end

function Members.Count()
    local list = Members.All()
    local online, i = 0, 0
    for i = 1, #list do
        if list[i].online then online = online + 1 end
    end
    return #list, online
end
