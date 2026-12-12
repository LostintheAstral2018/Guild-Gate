-- Guild Gate — loot wishlist (0.1.0-alpha.37).
-- Each member lists the drops they want, per raid or dungeon (and boss
-- when known), with how much they want it. Lists are shared with other
-- Guild Gate users in the guild (op "L", in parts), shown on the
-- roster of an activity for that instance and in the boss loot view.
-- A member's list can only be changed by that member: a remote list is
-- accepted only from its owner.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Wish = {}
GW.Data = GW.Data or {}
GW.Data.Wishlist = Wish

Wish.MAX_ITEMS = 30
Wish.MAX_PARTS = 30
Wish.PRIO = { 1, 2, 3 }

local function L() return GW.L or {} end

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

local pending = {}
local stagingGuild
local function bucket()
    if not (GW.Storage and GW.Storage.GuildBucket) then return nil end
    local b, key = GW.Storage.GuildBucket()
    key = key or (GW.Identity and GW.Identity.GuildKey and GW.Identity.GuildKey())
    if key ~= stagingGuild then
        pending = {}
        stagingGuild = key
    end
    if b then b.wishlists = b.wishlists or {} end
    return b
end

local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch("GW_WISHLIST") end
end

-- Item names: plain text, no control characters, none of the wire
-- separators (| ^ ~), at most 60 characters.
function Wish.CleanItem(s)
    s = plain(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H[^|]*|h", ""):gsub("|h", "")
    s = s:gsub("[%c|%^~\\]", " "):gsub("^[%s%[]+", ""):gsub("[%s%]]+$", ""):gsub("%s+", " ")
    if #s > 60 then s = s:sub(1, 60) end
    return s
end

local function validName(n)
    n = plain(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c|]")
end

local function key(name) return string.lower(name) end

local function cleanEntry(e)
    if type(e) ~= "table" then return nil end
    local inst = plain(e.inst)
    if type(inst) ~= "string" or not (GW.Data.Loot and GW.Data.Loot.Get(inst)) then return nil end
    local item = Wish.CleanItem(e.item)
    if item == "" then return nil end
    local boss = math.floor(tonumber(e.boss) or 0)
    if boss < 0 or boss > 20 or (boss > 0 and not GW.Data.Loot.Boss(inst, boss)) then boss = 0 end
    if boss == 0 then boss = GW.Data.Loot.BossOf(inst, item) or 0 end
    local prio = math.floor(tonumber(e.prio) or 2)
    if prio < 1 then prio = 1 elseif prio > 3 then prio = 3 end
    return { inst = inst, boss = boss, item = item, prio = prio }
end

function Wish.PrioLabel(p)
    p = tonumber(p) or 2
    if p >= 3 then return L().WISH_PRIO3 or "Top pick" end
    if p == 2 then return L().WISH_PRIO2 or "Wanted" end
    return L().WISH_PRIO1 or "Nice to have"
end

local function record(name, create)
    local b = bucket()
    if not b or not validName(name) then return nil end
    local r = b.wishlists[key(name)]
    if not r and create then
        r = { name = name, rev = 0, updated = 0, items = {} }
        b.wishlists[key(name)] = r
    end
    return r
end

local function copyItems(list)
    local out, i = {}, nil
    for i = 1, #(list or {}) do
        local e = list[i]
        out[i] = { inst = e.inst, boss = e.boss, item = e.item, prio = e.prio }
    end
    return out
end

function Wish.Mine()
    local me = playerName()
    local r = me and record(me, false)
    return r and copyItems(r.items) or {}
end

function Wish.Of(name)
    local r = record(name, false)
    return r and copyItems(r.items) or {}
end

local function changed(r)
    r.rev = (tonumber(r.rev) or 0) + 1
    r.updated = now()
    notify()
    if GW.Sync and GW.Sync.BroadcastWishlist then pcall(GW.Sync.BroadcastWishlist) end
end

function Wish.Add(fields)
    local me = playerName()
    if not me then return false, "name" end
    if not (GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()) then return false, "no-guild" end
    local e = cleanEntry(fields)
    if not e then return false, "item" end
    local r = record(me, true)
    if not r then return false, "no-guild" end
    local i
    for i = 1, #r.items do
        local have = r.items[i]
        if have.inst == e.inst and string.lower(have.item) == string.lower(e.item) then
            if have.prio == e.prio and have.boss == e.boss then return true, "already" end
            have.prio, have.boss = e.prio, e.boss
            changed(r)
            return true, "updated"
        end
    end
    if #r.items >= Wish.MAX_ITEMS then return false, "full" end
    r.items[#r.items + 1] = e
    changed(r)
    return true
end

function Wish.Remove(inst, item)
    local me = playerName()
    local r = me and record(me, false)
    if not r then return false, "missing" end
    local i
    for i = #r.items, 1, -1 do
        local have = r.items[i]
        if have.inst == inst and string.lower(have.item) == string.lower(tostring(item or "")) then
            table.remove(r.items, i)
            changed(r)
            return true
        end
    end
    return false, "missing"
end

-- Wire: entries "inst~boss~prio~item", joined by "^", cut into parts of
-- at most 190 characters (never mid-entry).
function Wish.Messages(name)
    name = name or playerName()
    local r = name and record(name, false)
    if not r then return {} end
    local chunks, cur = {}, ""
    -- Room left after "1|L|name|rev|n|n|" in a 255-byte message.
    local room = math.min(190, 255 - (#r.name + #tostring(r.rev or 0) + 16))
    local i
    for i = 1, #r.items do
        local e = r.items[i]
        local s = e.inst .. "~" .. tostring(e.boss or 0) .. "~" .. tostring(e.prio or 2) .. "~" .. e.item
        if cur ~= "" and #cur + 1 + #s > room then
            chunks[#chunks + 1] = cur
            cur = s
        else
            cur = (cur == "") and s or (cur .. "^" .. s)
        end
    end
    chunks[#chunks + 1] = cur
    local out, n = {}, math.min(#chunks, Wish.MAX_PARTS)
    for i = 1, n do
        out[i] = { 1, "L", r.name, r.rev or 0, i, n, chunks[i] }
    end
    return out
end



-- p = split message; sender = addon-channel sender.
function Wish.ApplyRemote(p, sender)
    sender = plain(sender)
    local owner = plain(p[3])
    if not validName(owner) or not validName(sender) then return false, "bad" end
    if not samePlayer(owner, sender) then return false, "denied" end
    local rev, part, parts = tonumber(plain(p[4])), tonumber(plain(p[5])), tonumber(plain(p[6]))
    if not (rev and part and parts) then return false, "bad" end
    if rev ~= math.floor(rev) or part ~= math.floor(part) or parts ~= math.floor(parts) then return false, "bad" end
    if rev < 1 or parts < 1 or parts > Wish.MAX_PARTS or part < 1 or part > parts then return false, "bad" end
    local r = record(owner, false)
    if r and (tonumber(r.rev) or 0) >= rev then return true, "older" end
    local k = key(owner)
    local buf = pending[k]
    if not buf or buf.rev ~= rev or buf.parts ~= parts then
        buf = { rev = rev, parts = parts, got = {}, n = 0 }
        pending[k] = buf
    end
    if not buf.got[part] then
        local list, entry = {}, nil
        for entry in string.gmatch(plain(p[7]) or "", "[^%^]+") do
            local inst, boss, prio, item = entry:match("^([^~]*)~([^~]*)~([^~]*)~(.*)$")
            local e = inst and cleanEntry({ inst = inst, boss = boss, prio = prio, item = item })
            if e then list[#list + 1] = e end
            if #list >= Wish.MAX_ITEMS then break end
        end
        buf.got[part] = list
        buf.n = buf.n + 1
    end
    if buf.n < buf.parts then return true, "part" end
    pending[k] = nil
    r = record(owner, true)
    if not r then return false, "no-guild" end
    local items, i, j = {}, nil, nil
    for i = 1, buf.parts do
        for j = 1, #buf.got[i] do
            if #items < Wish.MAX_ITEMS then items[#items + 1] = buf.got[i][j] end
        end
    end
    r.items, r.rev, r.updated, r.name = items, rev, now(), owner
    notify()
    return true
end

-- Every wish for an instance, optionally limited to some people.
-- Returns bosses in order: { name, items = { { item, curated, wanters = { {name, prio} } } } }
-- plus a last "Any boss" group for items with no known boss.
function Wish.ForInstance(instId, people)
    local inst = GW.Data.Loot and GW.Data.Loot.Get(instId)
    if not inst then return {} end
    local b = bucket()
    local groups, i = {}, nil
    for i = 1, #inst.bosses do
        local g = { name = inst.bosses[i].name, items = {}, idx = {} }
        local j
        for j = 1, #inst.bosses[i].items do
            local it = { item = inst.bosses[i].items[j], curated = true, wanters = {} }
            g.items[#g.items + 1] = it
            g.idx[string.lower(it.item)] = it
        end
        groups[i] = g
    end
    local any = { name = L().WISH_ANY_BOSS or "Any boss", items = {}, idx = {} }
    groups[#groups + 1] = any
    local allow
    if type(people) == "table" then
        allow = {}
        for i = 1, #people do if type(people[i]) == "string" then allow[string.lower(people[i])] = true end end
    end
    if b then
        local k, r
        for k, r in pairs(b.wishlists) do
            if type(r) == "table" and type(r.items) == "table" and (not allow or allow[k]) then
                for i = 1, #r.items do
                    local e = r.items[i]
                    if e.inst == instId then
                        local g = (e.boss and e.boss > 0 and groups[e.boss]) or any
                        local it = g.idx[string.lower(e.item)]
                        if not it then
                            it = { item = e.item, curated = false, wanters = {} }
                            g.items[#g.items + 1] = it
                            g.idx[string.lower(e.item)] = it
                        end
                        it.wanters[#it.wanters + 1] = { name = r.name, prio = e.prio }
                    end
                end
            end
        end
    end
    for i = 1, #groups do
        local j
        for j = 1, #groups[i].items do
            table.sort(groups[i].items[j].wanters, function(x, y)
                if x.prio ~= y.prio then return x.prio > y.prio end
                return string.lower(x.name) < string.lower(y.name)
            end)
        end
        groups[i].idx = nil
    end
    return groups
end

-- What one person wants from an instance: { {item, boss, prio} }.
function Wish.PersonWants(name, instId)
    local out = {}
    local r = record(name, false)
    if not r then return out end
    local i
    for i = 1, #r.items do
        local e = r.items[i]
        if e.inst == instId then
            out[#out + 1] = { item = e.item, boss = GW.Data.Loot.BossName(e.inst, e.boss), prio = e.prio }
        end
    end
    table.sort(out, function(x, y) if x.prio ~= y.prio then return x.prio > y.prio end return x.item < y.item end)
    return out
end

-- Lines for an activity's roster: wanted drops from its instance by the
-- people signed up (and placed). Returns inst (or nil), lines.
function Wish.ForActivity(act)
    local inst = GW.Data.Loot and GW.Data.Loot.ForActivity(act)
    if not inst then return nil, {} end
    local people, seen = {}, {}
    local function add(n)
        n = type(n) == "table" and n.name or n
        if type(n) == "string" and n ~= "" and not seen[string.lower(n)] then
            seen[string.lower(n)] = true
            people[#people + 1] = n
        end
    end
    add(act.author)
    local i
    for i = 1, #(act.signups or {}) do add(act.signups[i]) end
    if act.roster and type(act.roster.slots) == "table" then
        local _, v
        for _, v in pairs(act.roster.slots) do add(v) end
    end
    local groups = Wish.ForInstance(inst.id, people)
    local lines = {}
    for i = 1, #groups do
        local g = groups[i]
        local j
        for j = 1, #g.items do
            local it = g.items[j]
            if #it.wanters > 0 then
                lines[#lines + 1] = { boss = g.name, item = it.item, wanters = it.wanters }
            end
        end
    end
    return inst, lines
end

function Wish._ResetPending() pending = {} end
