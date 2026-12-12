-- Guild Gate — guild-scoped help requests.
-- A member posts a request; others offer help; the author approves
-- or denies each offer, and can close the request. Officers may close
-- stale requests. Sync shares these with other Guild Gate users.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Requests = {}
GW.Data = GW.Data or {}
GW.Data.Requests = Requests

local CATS = {
    dungeon = true, crafting = true, learning = true,
    group = true, other = true,
    loot = true, -- 0.1.0-alpha.37
}
local STATES = {
    open = true, ["help-offered"] = true, arranged = true,
    closed = true, cancelled = true, expired = true,
}

-- 0.1.0-alpha.37: requests end on their own after a chosen time.
Requests.EXPIRY = {
    { id = "1d", secs = 86400 },
    { id = "3d", secs = 3 * 86400 },
    { id = "1w", secs = 7 * 86400 },
    { id = "2w", secs = 14 * 86400 },
}
Requests.MAX_LIFE = 15 * 86400

local function now()
    -- 0.1.0-alpha.37: realm time (GW.Time), the same clock Reminders
    -- and other guildmates use for request end times.
    if GW.Time and GW.Time.Now then return GW.Time.Now() end
    if time then return time() end
    return 0
end

local function playerName()
    if GW.Compat and GW.Compat.GetPlayerName then
        return GW.Compat.GetPlayerName()
    end
    return nil
end

local function samePlayer(a, b)
    if GW.Permissions and GW.Permissions.SameIdentity then return GW.Permissions.SameIdentity(a, b) end
    if GW.Data and GW.Data.Activities and GW.Data.Activities.SamePlayer then
        return GW.Data.Activities.SamePlayer(a, b)
    end
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return string.lower(a) == string.lower(b)
end

local function bucket()
    if GW.Storage and GW.Storage.GuildBucket then
        return GW.Storage.GuildBucket()
    end
    return nil
end

local function notify()
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_REQUESTS")
    end
end

local function cleanText(s, maxLen)
    if type(s) ~= "string" then return "" end
    s = s:gsub("[%c]", " ")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    maxLen = maxLen or 160
    if #s > maxLen then s = s:sub(1, maxLen) end
    return s
end

local function newId()
    local t = now()
    local n = 0
    if GetTime then
        local ok, v = pcall(GetTime)
        if ok and type(v) == "number" then n = v end
    end
    local p = playerName() or "R"
    p = p:gsub("[^%w]", ""):sub(1, 3)
    if p == "" then p = "R" end
    local id = string.format("R%s%05X%02d", p, t % 0xFFFFF, math.floor((n * 53) % 100))
    -- 0.1.0-alpha.37: two requests in the same second (a craft request
    -- right after a loot one) must not share an id.
    local b = bucket and bucket()
    if b and b.requests and b.requests[id] then
        local k = 1
        while b.requests[id .. string.char(96 + k)] and k < 26 do k = k + 1 end
        id = id .. string.char(96 + k)
    end
    return id
end

local function copy(req)
    if type(req) ~= "table" then return nil end
    local offers, i = {}, 1
    if type(req.offers) == "table" then
        for i = 1, #req.offers do
            local o = req.offers[i]
            if type(o) == "table" then
                offers[i] = { name = o.name, state = o.state or "offered" }
            elseif type(o) == "string" then
                offers[i] = { name = o, state = "offered" }
            end
        end
    end
    return {
        id = req.id,
        rev = req.rev or 1,
        category = req.category or "other",
        title = req.title or "",
        description = req.description or "",
        window = req.window or "",
        author = req.author or "",
        state = req.state or "open",
        offers = offers,
        accepted = req.accepted,
        created = req.created or 0,
        updated = req.updated or 0,
        source = req.source or "local",
        expires = req.expires,
        target = req.target,
    }
end

function Requests.ExpirySeconds(id)
    local i
    for i = 1, #Requests.EXPIRY do
        if Requests.EXPIRY[i].id == id then return Requests.EXPIRY[i].secs end
    end
    return 3 * 86400
end

function Requests.DefaultExpiry(category)
    if GW.Data.GuildRules and GW.Data.GuildRules.Get().rev > 0 then
        local max = GW.Data.GuildRules.MaxRequestSecs()
        local wanted = (category == "dungeon" or category == "group") and "1d" or (category == "loot" and "1w" or "3d")
        if Requests.ExpirySeconds(wanted) > max then return GW.Data.GuildRules.Get().reqMax end
    end
    if category == "dungeon" or category == "group" then return "1d" end
    if category == "loot" then return "1w" end
    return "3d"
end

-- An end time from the wire or a caller: a whole number of seconds,
-- not in the far past, at most about two weeks ahead. Anything else
-- means "no end time".
local function cleanExpires(v, created)
    if GW.Compat and GW.Compat.Plain then v = GW.Compat.Plain(v) end
    v = tonumber(v)
    if not v or v ~= v then return nil end
    v = math.floor(v)
    local t = now()
    local base = tonumber(created) or t
    if v < base - 60 or v < t - Requests.MAX_LIFE or v > t + Requests.MAX_LIFE then return nil end
    return v
end
Requests._CleanExpires = cleanExpires

local function cleanName(n)
    if GW.Compat and GW.Compat.Plain then n = GW.Compat.Plain(n) end
    if type(n) ~= "string" or n == "" or #n > 48 or n:find("[%c|]") then return nil end
    return n
end

function Requests.IsExpired(req, t)
    if type(req) ~= "table" then return false end
    if req.state == "expired" then return true end
    local e = tonumber(req.expires)
    return e ~= nil and (t or now()) >= e and req.state ~= "closed" and req.state ~= "cancelled"
end

-- The gentle reminder comes a while before the end: a tenth of the
-- request's life, at least an hour and at most six.
function Requests.RemindLead(req)
    local e, c = tonumber(req and req.expires), tonumber(req and req.created)
    if not e then return 3600 end
    local life = e - (c or (e - 86400))
    local lead = math.floor(life / 10)
    if lead < 3600 then lead = 3600 end
    if lead > 6 * 3600 then lead = 6 * 3600 end
    return lead
end

-- "ends in 3 days", "ends in 5 hours", "ends in 20 minutes".
function Requests.EndsText(req, t)
    local e = tonumber(req and req.expires)
    if not e then return nil end
    local L = GW.L or {}
    local left = e - (t or now())
    if left <= 0 then return L.REQ_ENDED or "ended" end
    local P = GW.Plural or function(n, _, _, a, b) return string.format(n == 1 and a or b, n) end
    if left >= 86400 then
        return P(math.floor(left / 86400), "REQ_ENDS_DAY1", "REQ_ENDS_DAYS", "ends in %d day", "ends in %d days")
    end
    if left >= 3600 then
        return P(math.floor(left / 3600), "REQ_ENDS_HOUR1", "REQ_ENDS_HOURS", "ends in %d hour", "ends in %d hours")
    end
    return P(math.max(1, math.floor(left / 60)), "REQ_ENDS_MIN1", "REQ_ENDS_MINS", "ends in %d minute", "ends in %d minutes")
end

function Requests.Get(id)
    local b = bucket()
    if not b or type(id) ~= "string" then return nil end
    if b.requests[id] then return copy(b.requests[id]) end
    return nil
end

function Requests.Query(opts)
    opts = opts or {}
    local b = bucket()
    local out = {}
    if not b then return out end
    local id, req
    for id, req in pairs(b.requests) do
        if type(req) == "table" and type(req.id) == "string" then
            local ok = true
            local st = req.state or "open"
            if not opts.includeClosed and (st == "closed" or st == "cancelled" or st == "expired") then
                ok = false
            end
            -- Past its end time: gone from the list even before the
            -- sweep marks it, so nobody offers help on a stale request.
            if ok and not opts.includeClosed and Requests.IsExpired(req) then ok = false end
            if ok and opts.mine then
                if not samePlayer(req.author, playerName()) then ok = false end
            end
            if ok then out[#out + 1] = copy(req) end
        end
    end
    table.sort(out, function(a, c)
        local ua, uc = tonumber(a.updated) or 0, tonumber(c.updated) or 0
        if ua ~= uc then return ua > uc end
        return (a.title or "") < (c.title or "")
    end)
    return out
end

function Requests.Open()
    return Requests.Query({})
end

function Requests.CanCreate()
    return GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()
end

function Requests.IsAuthor(req)
    return type(req) == "table" and samePlayer(req.author, playerName())
end

function Requests.CanModerate(req)
    if Requests.IsAuthor(req) then return true end
    -- Officers (not MOTD/invite alone) may close or decide.
    if GW.Permissions and GW.Permissions.IsOfficer then
        return GW.Permissions.IsOfficer()
    end
    return false
end

local function findOffer(req, name)
    if type(req.offers) ~= "table" then return nil, 0 end
    local i
    for i = 1, #req.offers do
        local o = req.offers[i]
        local n = type(o) == "table" and o.name or o
        if samePlayer(n, name) then return o, i end
    end
    return nil, 0
end

function Requests.HasOffer(req, name)
    local o = findOffer(req, name or playerName())
    return o ~= nil
end

function Requests.GetOffer(req, name)
    return findOffer(req, name or playerName())
end

function Requests.FirstPending(req)
    if type(req) ~= "table" or type(req.offers) ~= "table" then return nil end
    local i
    for i = 1, #req.offers do
        local o = req.offers[i]
        if type(o) == "table" and (o.state or "offered") == "offered" then
            return o
        end
    end
    return nil
end

function Requests.Create(fields, opts)
    opts = opts or {}
    if not opts.remote and not Requests.CanCreate() then
        return nil, "denied"
    end
    local b = bucket()
    if not b then return nil, "no-guild" end
    fields = fields or {}
    local title = cleanText(fields.title, 60)
    if title == "" then return nil, "title" end
    local cat = fields.category or "other"
    if not CATS[cat] then cat = "other" end
    local created = tonumber(fields.created) or now()
    local expires = cleanExpires(fields.expires, created)
    if not expires and tonumber(fields.expiresIn) then
        local secs = math.floor(tonumber(fields.expiresIn))
        if secs >= 3600 and secs <= Requests.MAX_LIFE then expires = created + secs end
    end
    if not opts.remote and GW.Data.GuildRules and GW.Data.GuildRules.Get().rev > 0 then
        local max = GW.Data.GuildRules.MaxRequestSecs()
        expires = math.min(expires or (created + max), created + max)
    end
    local state = fields.state or "open"
    if not STATES[state] then state = "open" end
    local req = {
        expires = expires,
        target = cleanName(fields.target),
        id = cleanText(fields.id or newId(), 24),
        rev = tonumber(fields.rev) or 1,
        category = cat,
        title = title,
        description = cleanText(fields.description, 180),
        window = cleanText(fields.window, 40),
        author = cleanText(fields.author or playerName() or "", 40),
        state = state,
        offers = {},
        accepted = fields.accepted,
        created = created,
        updated = tonumber(fields.updated) or now(),
        source = opts.remote and "sync" or "local",
    }
    if type(fields.offers) == "table" then
        local i
        for i = 1, #fields.offers do
            local o = fields.offers[i]
            if type(o) == "table" and o.name then
                req.offers[#req.offers + 1] = { name = cleanText(o.name, 40), state = o.state or "offered" }
            elseif type(o) == "string" then
                req.offers[#req.offers + 1] = { name = cleanText(o, 40), state = "offered" }
            end
        end
    end
    local existing = b.requests[req.id]
    if existing then
        local have, incoming = tonumber(existing.rev) or 0, tonumber(req.rev) or 0
        if have > incoming then
            return copy(existing), "older"
        end
        if have == incoming then
            return copy(existing), "dup"
        end
    end
    b.requests[req.id] = req
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "request-created",
                text = req.title,
                author = req.author,
                source = req.source,
                entity = req.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastRequest then
            GW.Sync.BroadcastRequest(req, "R")
        end
    end
    return copy(req)
end

function Requests.Offer(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local req = b.requests[id]
    if not req then return false, "missing" end
    if req.state ~= "open" and req.state ~= "help-offered" then
        return false, "closed"
    end
    if Requests.IsExpired(req) then return false, "closed" end
    local name = opts.name or playerName()
    if not (GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(name)) then return false, "name" end
    if opts.remote and opts.sender and not samePlayer(name, opts.sender) then
        return false, "denied"
    end
    if samePlayer(req.author, name) then return false, "author" end
    if req._withdrawn then req._withdrawn[GW.Permissions.PlayerKey(name)] = nil end
    if findOffer(req, name) then return true, "already" end
    req.offers = req.offers or {}
    req.offers[#req.offers + 1] = { name = name, state = "offered" }
    req.state = "help-offered"
    req.rev = (tonumber(req.rev) or 1) + 1
    req.updated = now()
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "request-offer",
                text = (name .. " offered help on " .. (req.title or "")),
                author = name,
                source = opts.remote and "sync" or "local",
                entity = req.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastOffer then
            GW.Sync.BroadcastOffer(req.id, name, "O")
        end
    end
    return true
end

function Requests.WithdrawOffer(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local req = b.requests[id]
    if not req then return false, "missing" end
    if req.state == "closed" then return false, "closed" end
    local name = opts.name or playerName()
    if not (GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(name)) then return false, "name" end
    -- Only the offerer may withdraw their own offer. A remote
    -- message must come from that same person.
    if opts.remote and opts.sender and not samePlayer(name, opts.sender) then
        return false, "denied"
    end
    if not opts.remote and not samePlayer(name, playerName()) then
        return false, "denied"
    end
    req._withdrawn = req._withdrawn or {}
    req._withdrawn[GW.Permissions.PlayerKey(name)] = true
    local o, idx = findOffer(req, name)
    if not o then return false, "no-offer" end
    table.remove(req.offers, idx)
    if req.accepted and samePlayer(req.accepted, name) then
        req.accepted = nil
    end
    if req.state ~= "closed" then
        local pending, accepted, i = 0, false, 1
        for i = 1, #(req.offers or {}) do
            local st = req.offers[i].state or "offered"
            if st == "accepted" then
                accepted = true
            elseif st == "offered" then
                pending = pending + 1
            end
        end
        if accepted then
            req.state = "arranged"
        elseif pending > 0 then
            req.state = "help-offered"
        else
            req.state = "open"
        end
    end
    req.rev = (tonumber(req.rev) or 1) + 1
    req.updated = now()
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "request-withdraw",
                text = (name .. " withdrew an offer on " .. (req.title or "")),
                author = name,
                source = opts.remote and "sync" or "local",
                entity = req.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastOffer then
            GW.Sync.BroadcastOffer(req.id, name, "U")
        end
    end
    return true
end

function Requests.Decide(id, name, accept, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local req = b.requests[id]
    if not req then return false, "missing" end
    if req.state == "closed" or Requests.IsExpired(req) then return false, "closed" end
    if not opts.remote and not Requests.CanModerate(req) then
        return false, "denied"
    end
    -- Remote decide must come from the author, or from a sender who is
    -- an officer on our roster. The local player's own flags are not
    -- a substitute for the sender's.
    if opts.remote and opts.sender and not samePlayer(opts.sender, req.author) then
        local officer = GW.Permissions and GW.Permissions.IsOfficerName
            and GW.Permissions.IsOfficerName(opts.sender)
        if not officer then
            return false, "denied"
        end
    end
    local o = findOffer(req, name)
    if not o then return false, "no-offer" end
    if type(o) ~= "table" then return false, "no-offer" end
    local desired = accept and "accepted" or "denied"
    if o.state == desired then return true, "already" end
    o.state = desired
    if accept then
        req.accepted = name
        req.state = "arranged"
    end
    req.rev = (tonumber(req.rev) or 1) + 1
    req.updated = now()
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = accept and "request-accepted" or "request-denied",
                text = ((accept and "Accepted " or "Declined ") .. tostring(name) .. " for " .. (req.title or "")),
                author = playerName() or req.author,
                source = opts.remote and "sync" or "local",
                entity = req.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastOffer then
            GW.Sync.BroadcastOffer(req.id, name, accept and "A" or "D")
        end
    end
    return true
end

function Requests.Approve(id, name, opts)
    return Requests.Decide(id, name, true, opts)
end

function Requests.Deny(id, name, opts)
    return Requests.Decide(id, name, false, opts)
end

function Requests.Close(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local req = b.requests[id]
    if not req then return false, "missing" end
    if not opts.remote and not Requests.CanModerate(req) then
        return false, "denied"
    end
    if opts.remote then
        local who = opts.sender
        local allowed = who and samePlayer(who, req.author)
        if not allowed and who and GW.Permissions and GW.Permissions.IsOfficerName then
            allowed = GW.Permissions.IsOfficerName(who) and true or false
        end
        if not allowed then
            return false, "denied"
        end
    end
    req._cacheRelay, req._snapshotSender, req._snapshotRev = nil, nil, nil
    req.state = "closed"
    req.rev = (tonumber(req.rev) or 1) + 1
    req.updated = now()
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "request-closed",
                text = req.title,
                author = playerName() or req.author,
                source = opts.remote and "sync" or "local",
                entity = req.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastRequest then
            GW.Sync.BroadcastRequest(req, "K")
        end
    end
    return true
end

function Requests.ApplyRemote(rec, sender)
    if type(rec) ~= "table" or type(rec.id) ~= "string" then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local existing = b.requests[rec.id]
    local authority = GW.Permissions and GW.Permissions.SnapshotAuthority and GW.Permissions.SnapshotAuthority(rec, sender, existing)
    if not authority then return false, "denied" end
    if #rec.id == 0 or #rec.id > 24 or rec.id:find("[|\n\r]") then return false, "bad" end
    if not existing then
        rec.source = "sync"
        local r, err = Requests.Create(rec, { remote = true })
        if r then
            local saved = b.requests[rec.id]
            saved._cacheRelay = authority == "cache" and sender or nil
            saved._snapshotSender, saved._snapshotRev = sender, tonumber(rec.rev)
        end
        return r ~= nil, err
    end
    local incomingRev = tonumber(rec.rev) or 0
    local localRev = tonumber(existing.rev) or 0
    if not existing._cacheRelay and incomingRev <= localRev then
        return true, incomingRev < localRev and "older" or "dup"
    end
    existing._cacheRelay = nil
    existing._snapshotSender, existing._snapshotRev = sender, incomingRev
    -- Merge offers.
    if type(rec.offers) == "table" then
        local i
        for i = 1, #rec.offers do
            local o = rec.offers[i]
            local n = type(o) == "table" and o.name or o
            local st = type(o) == "table" and o.state or "offered"
            if n and GW.Permissions.PlayerKey(n) and not (existing._withdrawn and existing._withdrawn[GW.Permissions.PlayerKey(n)]) and not findOffer(existing, n) then
                existing.offers = existing.offers or {}
                existing.offers[#existing.offers + 1] = { name = cleanText(n, 40), state = st }
            elseif n then
                local have = findOffer(existing, n)
                if type(have) == "table" and st and st ~= "offered" then
                    have.state = st
                end
            end
        end
    end
    -- Higher revision is authoritative: drop offers the snapshot no
    -- longer has (a withdrawn offer, for example).
    if type(rec.offers) == "table" and type(existing.offers) == "table" then
        local j
        for j = #existing.offers, 1, -1 do
            local have = existing.offers[j]
            local n = have and have.name
            local found, i = false, 1
            for i = 1, #rec.offers do
                local o = rec.offers[i]
                local on = type(o) == "table" and o.name or o
                if n and on and samePlayer(n, on) then
                    found = true
                    break
                end
            end
            if not found then
                table.remove(existing.offers, j)
            end
        end
    end
    if rec.title then existing.title = cleanText(rec.title, 60) end
    if rec.description then existing.description = cleanText(rec.description, 180) end
    if rec.window then existing.window = cleanText(rec.window, 40) end
    if rec.category and CATS[rec.category] then existing.category = rec.category end
    if rec.state and STATES[rec.state] then existing.state = rec.state end
    -- 0.1.0-alpha.37: absent (an older Guild Gate) leaves ours alone;
    -- false (present but empty or junk) clears it.
    if rec.expires ~= nil then existing.expires = cleanExpires(rec.expires, existing.created) end
    if rec.target ~= nil then existing.target = cleanName(rec.target) end
    existing.accepted = rec.accepted
    if existing.accepted and existing._withdrawn and existing._withdrawn[GW.Permissions.PlayerKey(existing.accepted)] then existing.accepted = nil end
    existing.rev = incomingRev
    existing.updated = tonumber(rec.updated) or now()
    existing.source = "sync"
    notify()
    return true
end

-- ------------------------------------------------------------------
-- 0.1.0-alpha.37: request expiry. Nothing polls: Reminders keeps one
-- timer for the next due moment (activity nudge, request reminder or
-- request end) and calls OnDue.

local function stateFromOffers(req)
    local pending, accepted, i = 0, false, 1
    for i = 1, #(req.offers or {}) do
        local st = req.offers[i].state or "offered"
        if st == "accepted" then accepted = true elseif st == "offered" then pending = pending + 1 end
    end
    if accepted then return "arranged" end
    if pending > 0 then return "help-offered" end
    return "open"
end

-- Mark every request past its end time as expired. The author's client
-- also shares the change (so older Guild Gates drop it too). Returns
-- how many ended.
function Requests.Sweep(t)
    local b = bucket()
    if not b then return 0 end
    t = t or now()
    local me, n = playerName(), 0
    local _, req
    for _, req in pairs(b.requests) do
        if type(req) == "table" and req.state ~= "expired" and req.state ~= "closed" and req.state ~= "cancelled"
            and tonumber(req.expires) and t >= tonumber(req.expires) then
            req.state = "expired"
            req.updated = t
            n = n + 1
            if samePlayer(req.author, me) then
                req.rev = (tonumber(req.rev) or 1) + 1
                if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
                    GW.Data.Chronicle.Append({ kind = "request-expired", text = req.title, author = me, source = "local", entity = req.id })
                end
                if GW.Sync and GW.Sync.BroadcastRequest then GW.Sync.BroadcastRequest(req, "R") end
            end
        end
    end
    if n > 0 then notify() end
    return n
end

-- The author keeps a request going for longer (or brings back one that
-- just ended). secs is one of the EXPIRY choices.
function Requests.Extend(id, secs)
    local b = bucket()
    if not b then return false, "no-guild" end
    local req = b.requests[id or ""]
    if not req then return false, "missing" end
    if not Requests.IsAuthor(req) then return false, "denied" end
    if req.state == "closed" or req.state == "cancelled" then return false, "closed" end
    secs = math.floor(tonumber(secs) or 0)
    if secs < 3600 or secs > 14 * 86400 then return false, "bad" end
    local t = now()
    local base = math.max(t, tonumber(req.expires) or t)
    local e = base + secs
    local max = 14 * 86400
    if GW.Data.GuildRules then max = GW.Data.GuildRules.MaxRequestSecs() end
    if e > t + max then e = t + max end
    if e <= base then return false, "expiry-limit" end
    req.expires = e
    req.created = math.max(tonumber(req.created) or t, e - 14 * 86400)
    if req.state == "expired" then req.state = stateFromOffers(req) end
    req.rev = (tonumber(req.rev) or 1) + 1
    req.updated = t
    notify()
    if GW.Sync and GW.Sync.BroadcastRequest then GW.Sync.BroadcastRequest(req, "R") end
    return true
end

-- Due moments for Reminders: { due, kind = "req-remind" | "req-end", req }.
-- Reminders only for my own requests; ends for every live request.
function Requests.TimedItems(withReminders)
    local out = {}
    local b = bucket()
    if not b then return out end
    local me = playerName()
    local _, req
    for _, req in pairs(b.requests) do
        local e = type(req) == "table" and tonumber(req.expires)
        if e and req.state ~= "expired" and req.state ~= "closed" and req.state ~= "cancelled" then
            out[#out + 1] = { due = e, kind = "req-end", req = copy(req) }
            if withReminders and samePlayer(req.author, me) then
                out[#out + 1] = { due = e - Requests.RemindLead(req), kind = "req-remind", req = copy(req) }
            end
        end
    end
    return out
end

function Requests.OnDue(item)
    if type(item) ~= "table" or type(item.req) ~= "table" then return false end
    if item.kind == "req-end" then
        return Requests.Sweep() > 0
    end
    if item.kind == "req-remind" then
        local cur = Requests.Get(item.req.id)
        if not cur or Requests.IsExpired(cur) or cur.state == "closed" or cur.state == "cancelled" then return false end
        local L = GW.L or {}
        local title = cur.title or ""
        if GW.Story and GW.Story.Show then title = GW.Story.Show(title) end
        local ends = Requests.EndsText(cur) or ""
        if GW.Print then
            GW.Print(string.format(L.REQ_REMIND or "Your request \"%s\" %s. Extend it on the Requests page if you still need it, or let it end on its own.", title, ends))
        end
        return true
    end
    return false
end
