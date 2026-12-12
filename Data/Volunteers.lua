-- Guild Hall volunteer profiles belong to the character that shares them.
local ADDON, GW = ...
local V = { TOPICS = { "Questing", "Dungeons", "Raids", "Crafting", "Mentoring", "Guild events" },
    MAX_AVAILABILITY = 56, MAX_LINKS = 3 }
GW.Data.Volunteers = V

local OP, MAX_REV = "n", 2147483647
local MAX_TOPICS = 2 ^ #V.TOPICS - 1
local function key(name)
    name = GW.Compat.Plain(name)
    if type(name) ~= "string" or name:find("[%c\\]") then return nil end
    return GW.Permissions.PlayerKey(name)
end

local function bucket()
    local b, guild = GW.Storage.GuildBucket()
    if not b then return nil, nil end
    if type(b.volunteers) ~= "table" then b.volunteers = {} end
    return b.volunteers, guild
end

local function integer(n, low, high)
    n = tonumber(GW.Compat.Plain(n))
    if n and n >= low and n <= high and n % 1 == 0 then return n end
end

local function topic(mask, i)
    return math.floor(mask / 2 ^ (i-1)) % 2 == 1
end

function V.TopicNames(mask)
    local names = {}
    for i, label in ipairs(V.TOPICS) do if topic(mask, i) then names[#names+1] = label end end
    return names
end

function V.HasTopic(mask, i)
    return topic(mask, i)
end

local function shape(owner, topics, availability, role, names, checkRoster)
    topics = integer(topics, 0, MAX_TOPICS)
    availability = GW.Compat.Plain(availability)
    if type(availability) ~= "string" or #availability > V.MAX_AVAILABILITY then return nil, "availability" end
    if (role ~= "n" and role ~= "m" and role ~= "a" and role ~= "x") or not topics then return nil, "fields" end
    if (role == "x") ~= (topics == 0) then return nil, "topics" end
    availability = GW.Data.Welcome.Clean(availability, V.MAX_AVAILABILITY)
    if role == "x" and availability ~= "" then return nil, "fields" end
    if type(names) ~= "table" then return nil, "links" end
    local links, seen = {}, {}
    for i = 1, V.MAX_LINKS do
        local name = GW.Compat.Plain(names[i]) or ""
        if name ~= "" then
            local nk = key(name)
            if not nk or nk == owner or seen[nk] or (checkRoster and not GW.Permissions.IsGuildMemberName(name)) then
                return nil, "links"
            end
            links[#links+1], seen[nk] = name, true
        end
    end
    if ((role == "x" or role == "n") and #links ~= 0) or (role == "a" and #links ~= 1)
        or (role == "m" and #links == 0) then return nil, "links" end
    return { topics = topics, availability = availability, role = role, links = links }
end

local function fields(row)
    return { 1, OP, row.rev, row.topics, row.availability, row.role,
        row.links[1] or "", row.links[2] or "", row.links[3] or "" }
end

local function stamp(row)
    return row and table.concat(fields(row), "|", 3) or ""
end

local function copy(row)
    if not row then return nil end
    local result = {
        name = row.name, rev = row.rev, topics = row.topics, availability = row.availability,
        role = row.role, links = {}, stamp = stamp(row),
    }
    for i, name in ipairs(row.links) do result.links[i] = name end
    return result
end

function V.Mine()
    local rows = bucket()
    local mine = key(GW.Compat.GetPlayerName())
    return copy(rows and mine and rows[mine])
end

function V.Get(name)
    local rows = bucket()
    local nk = key(name)
    local row = rows and nk and rows[nk]
    if row and row.role ~= "x" and GW.Permissions.IsGuildMemberName(row.name) then return copy(row) end
end

local function rosterKeys()
    local result = {}
    local mine = key(GW.Compat.GetPlayerName())
    if mine then result[mine] = true end
    for _, member in ipairs(GW.Data.Members.All()) do
        local rk = key(member.name)
        if rk then result[rk] = true end
    end
    return result
end

function V.List()
    local rows = bucket()
    local result = {}
    if not rows then return result end
    local roster = rosterKeys()
    for nk, row in pairs(rows) do
        if roster[nk] and row.role ~= "x" then result[#result+1] = copy(row) end
    end
    table.sort(result, function(a, b) return key(a.name) < key(b.name) end)
    return result
end

local function includes(row, owner)
    for _, name in ipairs(row.links) do if key(name) == owner then return true end end
    return false
end

function V.Links(name)
    local row = V.Get(name)
    local result = {}
    if not row or (row.role ~= "m" and row.role ~= "a") then return result end
    local opposite = row.role == "m" and "a" or "m"
    local nk = key(name)
    for _, linkedName in ipairs(row.links) do
        local peer = V.Get(linkedName)
        if peer and peer.role == opposite and includes(peer, nk) then result[#result+1] = peer.name end
    end
    return result
end

function V.Incoming()
    local rows = bucket()
    local mine = key(GW.Compat.GetPlayerName())
    local result = {}
    if not rows or not mine then return result end
    local roster = rosterKeys()
    local myRow = rows[mine]
    for nk, row in pairs(rows) do
        if roster[nk] and nk ~= mine and includes(row, mine) then
            local mutual = myRow and myRow.role ~= "x" and myRow.role ~= "n"
                and myRow.role ~= row.role and includes(myRow, nk)
            if not mutual then result[#result+1] = { name = row.name, role = row.role } end
        end
    end
    table.sort(result, function(a, b) return key(a.name) < key(b.name) end)
    return result
end

local function save(expectedGuild, expected, topics, availability, role, names)
    local rows, current = bucket()
    local name = GW.Compat.GetPlayerName()
    local owner = key(name)
    if not rows or not owner or current ~= expectedGuild then return false, "guild" end
    local old = rows[owner]
    if expected ~= stamp(old) then return false, "changed" end
    if role == "x" and (not old or old.role == "x") then return false, "changed" end
    local record, why = shape(owner, topics, availability, role, names, true)
    if not record then return false, why end
    local rev = math.max(math.floor(GW.Time.Now()), old and old.rev + 1 or 1)
    if rev > MAX_REV then return false, "revision" end
    record.name, record.rev = name, rev
    rows[owner] = record
    local queued = GW.Sync.SendRaw(fields(record)) == true
    GW.Events.Dispatch("GW_HALL")
    return true, queued
end

function V.Publish(guild, expected, topics, availability, role, links)
    if role == "x" then return false, "fields" end
    return save(guild, expected, topics, availability, role, links)
end

function V.Withdraw(guild, expected)
    return save(guild, expected, 0, "", "x", {})
end

function V.MyMessage()
    local row = V.Mine()
    if row then return fields(row) end
end

function V.ApplyRemote(packet, sender)
    local owner = key(sender)
    if not owner or not GW.Permissions.IsGuildMemberName(sender) then return false, "sender" end
    if owner == key(GW.Compat.GetPlayerName()) then return false, "self" end
    if #packet ~= 9 then return false, "fields" end
    local rev = integer(packet[3], 1, MAX_REV)
    if not rev or rev > GW.Time.Now() + 86400 then return false, "revision" end
    local row = shape(owner, packet[4], packet[5], packet[6], { packet[7], packet[8], packet[9] }, false)
    if not row or row.availability ~= packet[5] then return false, "fields" end
    for i = 1, V.MAX_LINKS do
        if (row.links[i] or "") ~= packet[6+i] then return false, "fields" end
    end
    local rows = bucket()
    if not rows then return false, "guild" end
    local old = rows[owner]
    row.name, row.rev = sender, rev
    if old then
        if old.rev > rev then return true, "older" end
        if old.rev == rev then
            -- A same-second withdrawal wins over a stale published copy.
            if old.role == "x" or (row.role ~= "x" and stamp(old) >= stamp(row)) then return true, "older" end
        end
    end
    rows[owner] = row
    GW.Events.Dispatch("GW_HALL")
    return true
end
