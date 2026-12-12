-- Guild Gate — raid and dungeon roster builder (0.1.0-alpha.36).
-- For one activity: who signed up (class, level, role), which group
-- slot each is in, who is on the bench, and whether the group is
-- balanced. Only the organizer or an officer may change it; everyone
-- else sees the same roster. Changes are shared with the guild over
-- the existing GWYS sync (op "G"), a few seconds after the last edit.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
GW.Data = GW.Data or {}
local Roster = {}
GW.Data.Roster = Roster

Roster.GROUP = 5
Roster.MAX_GROUPS = 8
Roster.FLUSH_DELAY = 2

local function A() return GW.Data.Activities end
local function L_() return GW.L or {} end
local function me() return GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName() end
local function same(a, b)
    if GW.Compat and GW.Compat.NamesEqual then return GW.Compat.NamesEqual(a, b) end
    return a == b
end
local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

-- Role a class most often fills when the player didn't pick one.
Roster.CLASS_ROLE = {
    WARRIOR = "tank", PALADIN = "healer", PRIEST = "healer", SHAMAN = "healer", DRUID = "healer",
    ROGUE = "damage", MAGE = "damage", WARLOCK = "damage", HUNTER = "damage",
    DEATHKNIGHT = "tank", MONK = "healer", DEMONHUNTER = "damage", EVOKER = "damage",
}

function Roster.DefaultRole(classFile)
    classFile = plain(classFile)
    if type(classFile) ~= "string" then return "damage" end
    return Roster.CLASS_ROLE[string.upper(classFile)] or "damage"
end

function Roster.Member(name)
    local M = GW.Data and GW.Data.Members
    if not (M and M.Get) then return nil end
    local ok, m = pcall(M.Get, name)
    if ok and type(m) == "table" then return m end
    return nil
end

function Roster.Groups(act)
    if type(act) ~= "table" then return 1 end
    local size = tonumber(act.size)
    if not size then
        local cap = tonumber(act.capacity) or 0
        size = (cap > 5) and cap or 5
    end
    local g = math.ceil(size / Roster.GROUP)
    if g < 1 then g = 1 end
    if g > Roster.MAX_GROUPS then g = Roster.MAX_GROUPS end
    return g
end

function Roster.Slots(act) return Roster.Groups(act) * Roster.GROUP end

local function directEdit(act)
    if type(act) ~= "table" or act.state == "cancelled" then return false end
    if same(act.author, me()) then return true end
    if GW.Permissions and GW.Permissions.IsOfficer then return GW.Permissions.IsOfficer() and true or false end
    return false
end

function Roster.CanEdit(act)
    if directEdit(act) then return true end
    return type(act) == "table" and GW.Data.Cohosts and GW.Data.Cohosts.CanAssist(act.id) or false
end

local function rosterOf(act, persist)
    local r = act.roster
    if type(r) ~= "table" then
        r = { rev = 0, slots = {}, bench = {} }
        if persist then act.roster = r end
        return r
    end
    r.slots = r.slots or {}
    r.bench = r.bench or {}
    return r
end

-- Everyone on the sign-up list, with what the roster needs to know.
function Roster.Pool(act)
    local out = {}
    if type(act) ~= "table" then return out end
    local r = rosterOf(act)
    local seats = A().Seats(act)
    local slotOf, benched, k, v = {}, {}, nil, nil
    for k, v in pairs(r.slots) do if type(v) == "string" then slotOf[string.lower(v)] = tonumber(k) end end
    for k, v in ipairs(r.bench) do if type(v) == "string" then benched[string.lower(v)] = true end end
    local function key(n)
        n = string.lower(n or "")
        return n, (n:match("^([^%-]+)%-") or n)
    end
    local function add(list, seat)
        local i
        for i = 1, #list do
            local s = list[i]
            local m = Roster.Member(s.name)
            local cls = m and plain(m.classFile)
            local e = {
                name = s.name, chosenRole = s.role ~= "" and s.role or nil,
                role = (s.role ~= "" and s.role) or Roster.DefaultRole(cls),
                class = cls, className = m and plain(m.class), level = m and tonumber(plain(m.level)),
                online = m and m.online, status = s.status, note = s.note, seat = seat,
            }
            local full, short = key(s.name)
            e.slot = slotOf[full] or slotOf[short]
            if not e.slot then
                for k, v in pairs(r.slots) do if same(v, s.name) then e.slot = tonumber(k) end end
            end
            e.bench = benched[full] or benched[short] or nil
            if not e.bench then
                for k, v in ipairs(r.bench) do if same(v, s.name) then e.bench = true end end
            end
            out[#out + 1] = e
        end
    end
    add(seats.going, "going")
    add(seats.waitlist, "waitlist")
    add(seats.tentative, "tentative")
    return out
end

function Roster.Unplaced(act)
    local out, pool, i = {}, Roster.Pool(act), nil
    for i = 1, #pool do
        if not pool[i].slot and not pool[i].bench then out[#out + 1] = pool[i] end
    end
    return out
end

function Roster.Bench(act)
    local out, pool, i = {}, Roster.Pool(act), nil
    for i = 1, #pool do if pool[i].bench then out[#out + 1] = pool[i] end end
    return out
end

function Roster.At(act, slot, pool)
    local r = rosterOf(act)
    local n = r.slots[slot]
    if not n then return nil end
    pool = pool or Roster.Pool(act)
    local i
    for i = 1, #pool do if same(pool[i].name, n) then return pool[i] end end
    -- Placed before their sign-up reached us: still shown.
    return { name = n, role = "damage", seat = "unknown", slot = slot }
end

------------------------------------------------------------------------
-- Balance: role counts against what the activity needs, class mix,
-- and plain warnings ("No healer yet").
------------------------------------------------------------------------
function Roster.Balance(act)
    local res = { count = { tank = 0, healer = 0, damage = 0 }, classes = {}, warnings = {}, placed = 0 }
    if type(act) ~= "table" then return res end
    local pool = Roster.Pool(act)
    local any, i = false, nil
    for i = 1, #pool do if pool[i].slot then any = true end end
    res.fromSlots = any
    local L = L_()
    local list = {}
    for i = 1, #pool do
        local e = pool[i]
        if (any and e.slot) or (not any and e.seat == "going" and not e.bench) then list[#list + 1] = e end
    end
    res.placed = #list
    for i = 1, #list do
        local e = list[i]
        res.count[e.role] = (res.count[e.role] or 0) + 1
        if e.class then res.classes[e.class] = (res.classes[e.class] or 0) + 1 end
    end
    local need = act.needs or {}
    res.need = { tank = tonumber(need.tank) or 0, healer = tonumber(need.healer) or 0, damage = tonumber(need.damage) or 0 }
    local w = res.warnings
    local function warn(key, fallback, ...)
        w[#w + 1] = string.format(L[key] or fallback, ...)
    end
    local groupy = act.kind ~= "social" or act.size or act.needs
    if groupy and #list > 0 then
        if res.count.tank == 0 and (res.need.tank > 0 or not act.needs) then warn("ROSTER_W_NO_TANK", "No tank yet.") end
        if res.count.healer == 0 and (res.need.healer > 0 or not act.needs) then warn("ROSTER_W_NO_HEALER", "No healer yet.") end
    end
    local _, role
    for _, role in ipairs({ "tank", "healer", "damage" }) do
        local short = res.need[role] - res.count[role]
        if short > 0 and not (res.count[role] == 0 and role ~= "damage" and #list > 0) then
            -- 0.1.0-alpha.37: "Need 1 more healer." / "Need 2 more healers."
            local U = string.upper(role)
            local noun1 = (role == "damage") and "damage dealer" or role
            w[#w + 1] = GW.Plural(short, "ROSTER_W_NEED_" .. U, "ROSTER_W_NEED_" .. U .. "_PL",
                "Need %d more " .. noun1 .. ".", "Need %d more " .. noun1 .. "s.")
        end
    end
    -- Raids: each group of five wants a healer.
    local groups = Roster.Groups(act)
    if any and groups > 1 then
        local r = rosterOf(act)
        local g
        for g = 1, groups do
            local filled, heal, sIdx = 0, 0, nil
            for sIdx = (g - 1) * 5 + 1, g * 5 do
                local e = r.slots[sIdx] and Roster.At(act, sIdx, pool)
                if e then
                    filled = filled + 1
                    if e.role == "healer" then heal = heal + 1 end
                end
            end
            if filled >= 3 and heal == 0 then warn("ROSTER_W_GROUP_HEAL", "Group %d has no healer.", g) end
        end
    end
    local over = #list - Roster.Slots(act)
    if over > 0 then warn("ROSTER_W_OVER", "%d more than fit; bench someone.", over) end
    local lo, hi = act.levelMin, act.levelMax
    for i = 1, #list do
        local e = list[i]
        if e.level and ((lo and e.level < lo) or (hi and e.level > hi)) then
            warn("ROSTER_W_LEVEL", "%s is level %d (this is for %s).", e.name, e.level,
                (lo and hi and lo ~= hi) and (lo .. "–" .. hi) or tostring(lo or hi))
        end
        if e.status == "tentative" then warn("ROSTER_W_TENTATIVE", "%s is only tentative.", e.name) end
        if e.seat == "waitlist" then warn("ROSTER_W_WAITLIST", "%s is on the waitlist.", e.name) end
        if e.online == false then warn("ROSTER_W_OFFLINE", "%s is offline.", e.name) end
    end
    return res
end

------------------------------------------------------------------------
-- Editing (organizer / officers). Each change bumps the roster
-- revision; the guild hears the result once edits settle.
------------------------------------------------------------------------
local pendingFlush = {}
local flushScheduled = false

local function flush()
    flushScheduled = false
    local id
    for id in pairs(pendingFlush) do
        pendingFlush[id] = nil
        local act = A()._Raw(id)
        if act then Roster.Broadcast(act) end
    end
end

local function touched(act)
    local r = rosterOf(act)
    r.rev = (tonumber(r.rev) or 0) + 1
    r.by = me()
    act.roster = r
    pendingFlush[act.id] = true
    if not flushScheduled then
        flushScheduled = true
        if GW.Compat and GW.Compat.After then GW.Compat.After(Roster.FLUSH_DELAY, flush) else flush() end
    end
    if A()._Notify then A()._Notify() end
end

local function editable(id)
    local act = A()._Raw(id)
    if not act then return nil, "missing" end
    if not Roster.CanEdit(act) then return nil, "denied" end
    return act
end

local function remove(r, name)
    local prev, k, v
    for k, v in pairs(r.slots) do
        if same(v, name) then prev = k; r.slots[k] = nil end
    end
    local i
    for i = #r.bench, 1, -1 do if same(r.bench[i], name) then table.remove(r.bench, i) end end
    return prev
end

function Roster.Assign(id, name, slot)
    local act, why = editable(id)
    if not act then return false, why end
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > Roster.Slots(act) or math.floor(slot) ~= slot then return false, "slot" end
    if not A().IsSigned(act, name) then return false, "not-signed" end
    if not directEdit(act) then return GW.Data.Cohosts.SendRosterCommand(act, "assign", name, slot) end
    local r = rosterOf(act)
    local occupant = r.slots[slot]
    if occupant and same(occupant, name) then return true, "same" end
    local prev = remove(r, name)
    r.slots[slot] = name
    if occupant then
        -- Swap: the one who was there takes the old place (or goes back to the list).
        if prev then r.slots[prev] = occupant end
    end
    act.roster = r
    touched(act)
    return true
end

function Roster.ToBench(id, name)
    local act, why = editable(id)
    if not act then return false, why end
    if not directEdit(act) then return GW.Data.Cohosts.SendRosterCommand(act, "bench", name) end
    if not A().IsSigned(act, name) then return false, "not-signed" end
    local r = rosterOf(act)
    remove(r, name)
    r.bench[#r.bench + 1] = name
    act.roster = r
    touched(act)
    return true
end

function Roster.Unassign(id, name)
    local act, why = editable(id)
    if not act then return false, why end
    if not directEdit(act) then return GW.Data.Cohosts.SendRosterCommand(act, "unassign", name) end
    local r = rosterOf(act)
    remove(r, name)
    act.roster = r
    touched(act)
    return true
end

function Roster.Clear(id)
    local act, why = editable(id)
    if not act then return false, why end
    if not directEdit(act) then return GW.Data.Cohosts.SendRosterCommand(act, "clear") end
    local r = rosterOf(act)
    r.slots, r.bench = {}, {}
    act.roster = r
    touched(act)
    return true
end

-- Fill empty slots from the list: confirmed players first, tanks and
-- healers spread one per group, then damage. Waitlisted and tentative
-- players are placed only if room is left; nobody is benched.
function Roster.AutoFill(id)
    local act, why = editable(id)
    if not act then return false, why end
    if not directEdit(act) then return GW.Data.Cohosts.SendRosterCommand(act, "fill") end
    local r = rosterOf(act, true)
    local groups, slots = Roster.Groups(act), Roster.Slots(act)
    local all = Roster.Pool(act)
    local pool, roleAt = {}, {}
    local i
    for i = 1, #all do
        local e = all[i]
        if e.slot then roleAt[e.slot] = e.role
        elseif not e.bench then pool[#pool + 1] = e end
    end
    local k
    for k in pairs(r.slots) do if not roleAt[k] then roleAt[k] = "damage" end end
    local order = { going = 1, waitlist = 2, tentative = 3 }
    local rank = { tank = 1, healer = 2, damage = 3 }
    table.sort(pool, function(x, y)
        local ox, oy = order[x.seat] or 4, order[y.seat] or 4
        if ox ~= oy then return ox < oy end
        local rx, ry = rank[x.role] or 3, rank[y.role] or 3
        if rx ~= ry then return rx < ry end
        return (x.name or "") < (y.name or "")
    end)
    local function free(g)
        local sIdx
        for sIdx = (g - 1) * 5 + 1, g * 5 do if not r.slots[sIdx] then return sIdx end end
        return nil
    end
    local function roleIn(g, role)
        local n, sIdx = 0, nil
        for sIdx = (g - 1) * 5 + 1, g * 5 do
            if r.slots[sIdx] and roleAt[sIdx] == role then n = n + 1 end
        end
        return n
    end
    local placed = 0
    for i = 1, #pool do
        local e = pool[i]
        local target
        if e.role ~= "damage" then
            -- The group with the fewest of this role that has room.
            local best, bestN, g = nil, 99, nil
            for g = 1, groups do
                local f = free(g)
                if f then
                    local n = roleIn(g, e.role)
                    if n < bestN then best, bestN = f, n end
                end
            end
            target = best
        else
            local sIdx
            for sIdx = 1, slots do if not r.slots[sIdx] then target = sIdx; break end end
        end
        if target then
            r.slots[target] = e.name
            roleAt[target] = e.role
            placed = placed + 1
        end
    end
    act.roster = r
    if placed > 0 then touched(act) end
    return true, placed
end

------------------------------------------------------------------------
-- Wire: 1|G|id|rev|part|parts|by|1:Name,2:Name,b:Name
------------------------------------------------------------------------
Roster.CHUNK = 180

function Roster.Messages(act)
    if type(act) ~= "table" or type(act.roster) ~= "table" then return {} end
    local r = rosterOf(act)
    local entries, k, v = {}, nil, nil
    local keys = {}
    for k in pairs(r.slots) do keys[#keys + 1] = tonumber(k) end
    table.sort(keys)
    for _, k in ipairs(keys) do entries[#entries + 1] = k .. ":" .. r.slots[k] end
    for _, v in ipairs(r.bench) do entries[#entries + 1] = "b:" .. v end
    local chunks, cur = {}, {}
    local len = 0
    for _, v in ipairs(entries) do
        if len + #v + 1 > Roster.CHUNK and #cur > 0 then
            chunks[#chunks + 1] = table.concat(cur, ",")
            cur, len = {}, 0
        end
        cur[#cur + 1] = v
        len = len + #v + 1
    end
    chunks[#chunks + 1] = table.concat(cur, ",")
    local out, i = {}, nil
    for i = 1, #chunks do
        out[i] = { GW.Sync and GW.Sync.PROTO or 1, "G", act.id, tonumber(r.rev) or 0, i, #chunks, r.by or "", chunks[i] }
    end
    return out
end

function Roster.Broadcast(act)
    if not (GW.Sync and GW.Sync.SendRaw) then return 0 end
    local list, n, i = Roster.Messages(act), 0, nil
    for i = 1, #list do
        if GW.Sync.SendRaw(list[i]) then n = n + 1 end
    end
    return n
end

local function int(v, lo, hi)
    v = tonumber(plain(v))
    if not v or v ~= v or math.floor(v) ~= v or v < lo or v > hi then return nil end
    return v
end

-- Buffer a whole roster before replacing saved slots. Wire format stays unchanged.
local rosterParts, rosterGuild = {}, nil
local ROSTER_TTL, ROSTER_PENDING, ROSTER_BYTES = 120, 16, 4096
local function stageClock() return (time and time()) or 0 end
local function stageGuild()
    local key = GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey()
    if not key and GW.Storage and GW.Storage.GuildBucket then local _,k=GW.Storage.GuildBucket();key=k end
    if key ~= rosterGuild then rosterParts={};rosterGuild=key end
    local t=stageClock()
    for k,v in pairs(rosterParts) do if t-v.at>=ROSTER_TTL then rosterParts[k]=nil end end
    return key
end
function Roster.ApplyRemote(p, sender)
    if not stageGuild() then return false, "no-guild" end
    sender = plain(sender)
    local id, payload = plain(p[3]), plain(p[8])
    local rev, part, parts = int(p[4], 1, 1000000), int(p[5], 1, 16), int(p[6], 1, 16)
    if type(id) ~= "string" or type(sender) ~= "string" or not (rev and part and parts) or part > parts
        or type(payload) ~= "string" or #payload>255 then return false, "bad" end
    local act = A()._Raw(id)
    if not act then return false, "missing" end
    local ok = same(act.author, sender)
    if not ok and GW.Permissions and GW.Permissions.IsOfficerName then ok = GW.Permissions.IsOfficerName(sender) and true or false end
    if not ok then return false, "denied" end
    local old=rosterOf(act);local have=tonumber(old.rev) or 0
    if rev<have then return true,"older" end
    if rev==have and old.by then
        if same(old.by,sender) then return true,"duplicate" end
        if string.lower(sender)>=string.lower(tostring(old.by)) then return true,"conflict" end
    end
    local key=id.."\n"..string.lower(sender).."\n"..rev
    local buf=rosterParts[key]
    if not buf then
        local n=0;for _ in pairs(rosterParts) do n=n+1 end
        if n>=ROSTER_PENDING then return false,"parts-limit" end
        buf={at=stageClock(),parts={},total=parts,count=0,bytes=0};rosterParts[key]=buf
    elseif buf.total~=parts then rosterParts[key]=nil;return false,"parts-conflict" end
    if buf.parts[part] then
        if buf.parts[part]~=payload then rosterParts[key]=nil;return false,"parts-conflict" end
        return true,"part-duplicate"
    end
    if buf.bytes+#payload>ROSTER_BYTES then rosterParts[key]=nil;return false,"parts-limit" end
    buf.parts[part]=payload;buf.count=buf.count+1;buf.bytes=buf.bytes+#payload
    if buf.count<parts then return true,"part" end
    rosterParts[key]=nil
    local r={rev=rev,slots={},bench={},by=sender}
    local maxSlot=Roster.Slots(act);local names={};local entries=0
    for i=1,parts do
        local raw=buf.parts[i]
        if raw~="" and (raw:sub(1,1)=="," or raw:sub(-1)=="," or raw:find(",,",1,true)) then return false,"bad-entry" end
        for token in string.gmatch(raw,"[^,]+") do
            local k,n=token:match("^([^:]+):(.+)$")
            if not k or not n or #n>48 or n:find("[%c|]") then return false,"bad-entry" end
            local nk=GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(n) or string.lower(n)
            if not nk or names[nk] then return false,"duplicate-member" end
            names[nk]=true;entries=entries+1
            if entries>200 then return false,"entries-limit" end
            if k=="b" then r.bench[#r.bench+1]=n
            else
                local slot=int(k,1,maxSlot)
                if not slot or r.slots[slot] then return false,"bad-slot" end
                r.slots[slot]=n
            end
        end
    end
    act.roster=r
    if A()._Notify then A()._Notify() end
    return true
end

function Roster._Flush() flush() end
function Roster._Pending() return flushScheduled end

