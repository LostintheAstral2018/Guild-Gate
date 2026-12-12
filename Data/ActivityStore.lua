-- Guild Gate — local, guild-scoped activity store.
-- Create, cancel, sign up and withdraw. Sync (Core/Sync.lua) shares
-- these records with other Guild Gate users in the same guild.
-- Never invents rows; never sends private or officer notes.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Activities = {}
GW.Data = GW.Data or {}
GW.Data.Activities = Activities

local KINDS = { events = true, runs = true, social = true }

local function now()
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
    if GW.Compat and GW.Compat.NamesEqual then
        return GW.Compat.NamesEqual(a, b)
    end
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    local sa, sb = a, b
    if GW.Compat and GW.Compat.SplitQualifiedName then
        local _, xa = GW.Compat.SplitQualifiedName(a)
        local _, xb = GW.Compat.SplitQualifiedName(b)
        if xa then sa = xa end
        if xb then sb = xb end
    end
    return string.lower(sa) == string.lower(sb)
end

local function approvalKey(name)
    local compat = GW.Compat
    if type(name) ~= "string" or name == "" or name:find("[%c]") then return nil end
    -- Use the exact character and realm throughout the request lifecycle.
    -- UnitGUID can become available or disappear between send and reply.
    local short, realm = name:match("^([^%-]+)%-(.+)$")
    if not realm and compat then
        -- The normalized realm name is for wire identity. Keep separators
        -- in the local fallback so similarly named realms stay distinct.
        if compat.CallNamed then
            realm = compat.CallNamed("GetRealmName")
        elseif compat.GetRealmName then
            realm = compat.GetRealmName()
        end
    end
    if type(realm) ~= "string" or realm == "" or realm:find("[%c]") then return nil end
    return "name:" .. string.lower((short or name) .. "\031" .. realm)
end

local function ownApproval(act, name)
    local key = approvalKey(name)
    local requests = act and act._myApprovals
    return key and type(requests) == "table" and requests[key] or nil
end

local function bucket()
    if GW.Storage and GW.Storage.GuildBucket then
        return GW.Storage.GuildBucket()
    end
    return nil
end

local function seatWatch()
    if not (GW.Storage and GW.Storage.char) then return nil end
    GW.Storage.char.seatWatch = GW.Storage.char.seatWatch or {}
    return GW.Storage.char.seatWatch
end

local function L_() return GW.L or {} end

-- Tell this player when they move up from a waitlist. Only the
-- activities this player is waiting on are looked at.
local function checkSeats()
    local w = seatWatch()
    if not w or next(w) == nil then return end
    local b = GW.Storage and GW.Storage.GuildBucket and GW.Storage.GuildBucket()
    if not b then return end
    local id
    for id in pairs(w) do
        local act = b.activities[id]
        local seat = act and act.state ~= "cancelled" and not act.completedAt and Activities.SeatOf(act, playerName())
        if seat == "going" then
            w[id] = nil
            if GW.Print then
                GW.Print(string.format(L_().ACT_NOTICE_PROMOTED or "You're in: %s (moved up from the waitlist).", act.title or ""))
            end
            Activities._notices = (Activities._notices or 0) + 1
        elseif seat ~= "waitlist" then
            w[id] = nil
        end
    end
end

local function notify()
    pcall(checkSeats)
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_ACTIVITIES")
    end
    if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle._dirty then
        -- Chronicle writes itself.
    end
end

local function cleanText(s, maxLen)
    if GW.Compat and GW.Compat.Plain then s = GW.Compat.Plain(s) end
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
    local p = playerName() or "P"
    p = p:gsub("[^%w]", ""):sub(1, 3)
    if p == "" then p = "P" end
    local base = string.format("%s%05X%02d", p, t % 0xFFFFF, math.floor((n * 97) % 100))
    -- Two posts in the same second must not share an id.
    local b = bucket()
    local id, k = base, 0
    while b and b.activities and b.activities[id] and k < 99 do
        k = k + 1
        id = base .. string.format("%02d", k)
    end
    return id
end

local VALID_ROLES = { tank = true, healer = true, damage = true }

function Activities.NormalizeRole(role)
    if type(role) ~= "string" then return "" end
    role = string.lower(role)
    role = role:gsub("^%s+", ""):gsub("%s+$", "")
    if VALID_ROLES[role] then return role end
    return ""
end

function Activities.RoleLabel(role)
    role = Activities.NormalizeRole(role)
    local L = GW.L or {}
    if role == "tank" then return L.ROLE_TANK or "Tank" end
    if role == "healer" then return L.ROLE_HEALER or "Healer" end
    if role == "damage" then return L.ROLE_DAMAGE or "Damage" end
    return L.ROLE_ANY or "Any"
end

function Activities.SignupName(s)
    if type(s) == "table" then
        if type(s.name) == "string" then return s.name end
        return ""
    end
    if type(s) == "string" then
        local n = s:match("^([^:]+)")
        return n or s
    end
    return ""
end

function Activities.SignupRole(s)
    if type(s) == "table" then
        return Activities.NormalizeRole(s.role)
    end
    if type(s) == "string" then
        local r = s:match("^[^:]+:(.+)$")
        return Activities.NormalizeRole(r)
    end
    return ""
end

-- 0.1.0-alpha.36: a sign-up may be tentative and carry a short note.
function Activities.CleanNote(s)
    if GW.Compat and GW.Compat.Plain then s = GW.Compat.Plain(s) end
    if type(s) ~= "string" then return nil end
    -- Notes travel in comma lists and show as plain text (no codes).
    s = s:gsub("[%c]", " "):gsub("[,%^~]", ";"):gsub("[|\\]", "/"):gsub("^%s+", ""):gsub("%s+$", "")
    if #s > Activities.NOTE_MAX then s = s:sub(1, Activities.NOTE_MAX) end
    if s == "" then return nil end
    return s
end
Activities.NOTE_MAX = 40

function Activities.NormalizeStatus(st)
    if GW.Compat and GW.Compat.Plain then st = GW.Compat.Plain(st) end
    if st == "tentative" or st == "t" then return "tentative" end
    return nil
end

function Activities.ParseSignup(token)
    if type(token) == "table" then
        local n = Activities.SignupName(token)
        if n == "" then return nil end
        return { name = n, role = Activities.SignupRole(token),
            status = Activities.NormalizeStatus(token.status), note = Activities.CleanNote(token.note) }
    end
    if type(token) ~= "string" then return nil end
    token = token:gsub("^%s+", ""):gsub("%s+$", "")
    if token == "" then return nil end
    local n, r = token:match("^([^:]+):(.+)$")
    if n then
        return { name = n, role = Activities.NormalizeRole(r) }
    end
    return { name = token, role = "" }
end

function Activities.IsSigned(act, name)
    if type(act) ~= "table" or type(act.signups) ~= "table" then return false end
    name = name or playerName()
    if not name then return false end
    local i
    for i = 1, #act.signups do
        if samePlayer(Activities.SignupName(act.signups[i]), name) then
            return true
        end
    end
    return false
end

function Activities.GetRole(act, name)
    if type(act) ~= "table" or type(act.signups) ~= "table" then return "" end
    name = name or playerName()
    if not name then return "" end
    local i
    for i = 1, #act.signups do
        if samePlayer(Activities.SignupName(act.signups[i]), name) then
            return Activities.SignupRole(act.signups[i])
        end
    end
    return ""
end

function Activities.FormatSignupList(act, maxn)
    maxn = tonumber(maxn) or 8
    if type(act) ~= "table" or type(act.signups) ~= "table" then return "" end
    local parts, i, more = {}, 1, 0
    for i = 1, #act.signups do
        local n = Activities.SignupName(act.signups[i])
        if n ~= "" then
            local r = Activities.SignupRole(act.signups[i])
            if r ~= "" then
                n = n .. " (" .. Activities.RoleLabel(r) .. ")"
            end
            if #parts < maxn then
                parts[#parts + 1] = n
            else
                more = more + 1
            end
        end
    end
    local s = table.concat(parts, ", ")
    if more > 0 then
        local L = GW.L or {}
        s = s .. string.format(L.ACT_SIGNUP_MORE or ", +%d more", more)
    end
    return s
end

-- 0.1.0-alpha.36: one seat list ("going", "waitlist", "tentative").
function Activities.FormatSeatList(act, seat, maxn)
    maxn = tonumber(maxn) or 10
    local list = Activities.Seats(act)[seat] or {}
    local parts, i = {}, nil
    for i = 1, math.min(#list, maxn) do
        local s = list[i]
        local n = s.name
        if s.role ~= "" then n = n .. " (" .. Activities.RoleLabel(s.role) .. ")" end
        if s.note then n = n .. " “" .. s.note .. "”" end
        parts[#parts + 1] = n
    end
    local out = table.concat(parts, ", ")
    if #list > maxn then out = out .. string.format((GW.L or {}).ACT_SIGNUP_MORE or ", +%d more", #list - maxn) end
    return out, #list
end

function Activities.SignedCount(act)
    if type(act) ~= "table" or type(act.signups) ~= "table" then return 0 end
    return #act.signups
end

-- Who has a seat. Sign-up order decides: the organizer and the first
-- `capacity` confirmed sign-ups are going; later confirmed ones wait
-- (and move up when someone withdraws); tentative ones hold no seat.
function Activities.Seats(act)
    local out = { going = {}, waitlist = {}, tentative = {} }
    if type(act) ~= "table" or type(act.signups) ~= "table" then return out end
    local cap = tonumber(act.capacity) or 0
    local i
    -- The organizer always has a seat.
    for i = 1, #act.signups do
        local s = Activities.ParseSignup(act.signups[i])
        if s and samePlayer(s.name, act.author) then
            out.going[1] = s
            break
        end
    end
    for i = 1, #act.signups do
        local s = Activities.ParseSignup(act.signups[i])
        if s and samePlayer(s.name, act.author) then
            -- counted above
        elseif s then
            if s.status == "tentative" then
                out.tentative[#out.tentative + 1] = s
            elseif cap > 0 and #out.going >= cap then
                out.waitlist[#out.waitlist + 1] = s
            else
                out.going[#out.going + 1] = s
            end
        end
    end
    return out
end

-- "going", "waitlist", "tentative" or nil (not signed up).
function Activities.SeatOf(act, name)
    name = name or playerName()
    if not name then return nil end
    local seats = Activities.Seats(act)
    local k, list
    for _, k in ipairs({ "going", "waitlist", "tentative" }) do
        list = seats[k]
        local i
        for i = 1, #list do
            if samePlayer(list[i].name, name) then return k, i, list[i] end
        end
    end
    return nil
end

function Activities.GoingCount(act)
    return #Activities.Seats(act).going
end

local function refreshState(act)
    if not act or act.state == "cancelled" then return act end
    local n = Activities.GoingCount(act)
    local cap = tonumber(act.capacity) or 0
    if cap > 0 and n >= cap then
        act.state = "full"
    else
        act.state = "open"
    end
    return act
end

local function startOf(v)
    if GW.Time and GW.Time.Sanitize then return GW.Time.Sanitize(v) end
    return nil
end

local function plainNum(v)
    if GW.Compat and GW.Compat.Plain then v = GW.Compat.Plain(v) end
    v = tonumber(v)
    if not v or v ~= v then return nil end
    return math.floor(v)
end

local function capOf(v, keep)
    v = plainNum(v)
    if not v then return keep or 0 end
    if v < 0 then return 0 end
    if v > 40 then return 40 end
    return v
end

-- Group sizes Guild Gate builds rosters for (5 per group).
Activities.SIZES = { 5, 10, 15, 20, 25, 40 }
local SIZE_OK = { [5] = true, [10] = true, [15] = true, [20] = true, [25] = true, [40] = true }
function Activities.CleanSize(v)
    v = plainNum(v)
    if v and SIZE_OK[v] then return v end
    return nil
end

Activities.LEVEL_MAX = 60
function Activities.CleanLevel(v)
    v = plainNum(v)
    if not v then return nil end
    if v < 1 then v = 1 end
    local maxL = Activities.LEVEL_MAX
    if type(GetMaxPlayerLevel) == "function" then
        local ok, m = pcall(GetMaxPlayerLevel)
        m = ok and plainNum(m)
        if m and m >= 60 and m <= 100 then maxL = m end
    end
    if v > maxL then v = maxL end
    return v
end

-- { tank = n, healer = n, damage = n } or nil.
function Activities.CleanNeeds(t)
    if type(t) ~= "table" then return nil end
    local out, any = {}, false
    local _, k
    for _, k in ipairs({ "tank", "healer", "damage" }) do
        local v = plainNum(t[k]) or 0
        if v < 0 then v = 0 end
        if v > 40 then v = 40 end
        out[k] = v
        if v > 0 then any = true end
    end
    if not any then return nil end
    return out
end

function Activities.CopyRoster(r)
    if type(r) ~= "table" then return nil end
    local out = { rev = tonumber(r.rev) or 0, by = r.by, slots = {}, bench = {} }
    local k, v
    for k, v in pairs(r.slots or {}) do
        k = tonumber(k)
        if k and type(v) == "string" then out.slots[k] = v end
    end
    for k, v in ipairs(r.bench or {}) do
        if type(v) == "string" then out.bench[#out.bench + 1] = v end
    end
    return out
end

local function copy(act)
    if type(act) ~= "table" then return nil end
    local request = act.approvalRequired and ownApproval(act, playerName())
    local s, i = {}, 1
    if type(act.signups) == "table" then
        local j = 1
        for i = 1, #act.signups do
            local s2 = Activities.ParseSignup(act.signups[i])
            if s2 and s2.name ~= "" then
                s[j] = s2
                j = j + 1
            end
        end
    end
    return {
        id = act.id,
        rev = act.rev or 1,
        kind = act.kind or "events",
        title = act.title or "",
        description = act.description or "",
        when = act.when or "",
        where = act.where or "",
        capacity = tonumber(act.capacity) or 0,
        author = act.author or "",
        state = act.state or "open",
        completedAt = startOf(act.completedAt),
        provisional = act._cacheRelay ~= nil,
        approvalRequired = act.approvalRequired == true,
        myApproval = request and request.state or nil,
        signups = s,
        created = act.created or 0,
        updated = act.updated or 0,
        source = act.source or "local",
        -- 0.1.0-alpha.35: realm epoch seconds when the time is known.
        -- whenLocal is that moment in this player's own local time.
        startAt = startOf(act.startAt),
        whenLocal = (startOf(act.startAt) and GW.Time and GW.Time.Format) and GW.Time.Format(act.startAt) or nil,
        -- 0.1.0-alpha.36: group shape and series.
        size = Activities.CleanSize(act.size),
        levelMin = Activities.CleanLevel(act.levelMin),
        levelMax = Activities.CleanLevel(act.levelMax),
        needs = Activities.CleanNeeds(act.needs),
        recur = (act.recur == "weekly") and "weekly" or nil,
        series = act.series,
        template = act.template,
        roster = Activities.CopyRoster(act.roster),
    }
end

function Activities.Get(id)
    local b = bucket()
    if not b or type(id) ~= "string" then return nil end
    local act = b.activities[id]
    if act then return copy(act) end
    return nil
end

local function withoutTime(act)
    return not startOf(act.startAt) and not startOf(act.completedAt)
end

local function recentlyUpdatedFirst(a, b)
    local ua, ub = tonumber(a.updated) or 0, tonumber(b.updated) or 0
    if ua ~= ub then return ua > ub end
    return (a.title or "") < (b.title or "")
end

function Activities.Query(opts)
    opts = opts or {}
    local b = bucket()
    local out, id, act = {}, nil, nil
    if not b then return out end
    local filter = opts.filter or "all"
    if type(filter) ~= "string" then filter = "all" end
    local me = opts.mine and playerName()
    if opts.mine and not me then return out end
    local since = opts.upcoming and ((GW.Time and GW.Time.Now and GW.Time.Now()) or now())
    for id, act in pairs(b.activities) do
        if type(act) == "table" and type(act.id) == "string" then
            local ok = true
            if not opts.includeCancelled and act.state == "cancelled" then
                ok = false
            end
            if ok and filter ~= "all" and act.kind ~= filter then
                ok = false
            end
            if ok and opts.unscheduled then ok = withoutTime(act) end
            if ok and since then
                local start = startOf(act.startAt)
                ok = not act.completedAt and (not start or start >= since)
            end
            if ok and opts.mine then
                local request = act.approvalRequired and ownApproval(act, me)
                ok = Activities.IsSigned(act, me) or samePlayer(act.author, me)
                    or (request and (request.state == "pending" or request.state == "withdrawing"))
            end
            if ok then out[#out + 1] = copy(act) end
        end
    end
    table.sort(out, function(a, c)
        if since then
            local first, second = a.startAt or math.huge, c.startAt or math.huge
            if first ~= second then return first < second end
        end
        return recentlyUpdatedFirst(a, c)
    end)
    return out
end

function Activities.Upcoming()
    return Activities.Query({ upcoming = true })
end

function Activities.CanCreate()
    if GW.Data.GuildRules and not GW.Data.GuildRules.CanPostActivities() then return false end
    if not (GW.Compat and GW.Compat.IsInGuild and GW.Compat.IsInGuild()) then
        return false
    end
    if GW.Permissions and GW.Permissions.CanOrganize then
        return GW.Permissions.CanOrganize()
    end
    return false
end

function Activities.CanCancel(act)
    if type(act) ~= "table" or act.completedAt then return false end
    if samePlayer(act.author, playerName()) then return true end
    -- Officers (not MOTD/invite alone) may cancel any activity.
    if GW.Permissions and GW.Permissions.IsOfficer then
        return GW.Permissions.IsOfficer()
    end
    return false
end

local function completionTime(act, value)
    local completedAt = startOf(value)
    local startAt = startOf(act.startAt)
    if act.state == "cancelled" or not completedAt or (startAt and completedAt < startAt) then return nil end
    return completedAt
end

local function recordCompletion(act, source)
    if GW.Data.Chronicle and GW.Data.Chronicle.Append then
        GW.Data.Chronicle.Append({
            t = act.completedAt,
            kind = "activity-completed",
            text = act.title,
            author = act.author,
            source = source,
            entity = act.id,
        })
    end
end

function Activities.CanComplete(act)
    return type(act) == "table" and not act._cacheRelay and not act.provisional and not act.completedAt
        and samePlayer(act.author, playerName())
        and completionTime(act, (GW.Time and GW.Time.Now and GW.Time.Now()) or now()) ~= nil
end

function Activities.Complete(id, expectedRevision)
    local b = bucket()
    local act = b and b.activities[id]
    if not act then return false, "missing" end
    if expectedRevision and expectedRevision ~= (tonumber(act.rev) or 1) then return false, "changed" end
    if not Activities.CanComplete(act) then return false, "denied" end
    act.completedAt = (GW.Time and GW.Time.Now and GW.Time.Now()) or now()
    act.rev = (tonumber(act.rev) or 1) + 1
    act.updated = now()
    recordCompletion(act, "local")
    notify()
    if GW.Sync and GW.Sync.BroadcastActivity then GW.Sync.BroadcastActivity(act, "C") end
    return true
end

-- Personal attendance is a self-report stored on this character. The
-- shared activity, officer roster and Chronicle do not read this record.
local function attendanceContext(id)
    local b, guild = bucket()
    local act = b and b.activities[id]
    if not (act and type(guild) == "string" and GW.Storage.char) then return end
    if act.provisional or act._cacheRelay or not completionTime(act, act.completedAt) then return end
    return guild, act
end

function Activities.MyAttendance(id)
    local guild = attendanceContext(id)
    if not guild then return nil end
    local records = GW.Storage.char.personalAttendance
    if type(records) ~= "table" then return false end
    return records[guild .. "\031" .. id] ~= nil
end

function Activities.SetMyAttendance(id, expectedGuild, present)
    local guild = attendanceContext(id)
    if not guild or guild ~= expectedGuild then return false end
    local char = GW.Storage.char
    local records = char.personalAttendance
    if type(records) ~= "table" then records = {}; char.personalAttendance = records end
    local key = guild .. "\031" .. id
    if not present then
        records[key] = nil
        return true
    end
    if records[key] then return true end
    records[key] = now()
    local keys = {}
    for k in pairs(records) do keys[#keys + 1] = k end
    if #keys > 250 then
        table.sort(keys, function(a, b)
            local at, bt = tonumber(records[a]) or 0, tonumber(records[b]) or 0
            if at == bt then return a < b end
            return at < bt
        end)
        local excess = #keys - 250
        for _, k in ipairs(keys) do
            if k ~= key then
                records[k] = nil
                excess = excess - 1
                if excess == 0 then break end
            end
        end
    end
    return true
end

function Activities.Create(fields, opts)
    opts = opts or {}
    if not opts.remote and not Activities.CanCreate() then
        return nil, "denied"
    end
    local b, key = bucket()
    if not b then return nil, "no-guild" end
    fields = fields or {}
    local title = cleanText(fields.title, 60)
    if title == "" then return nil, "title" end
    local kind = fields.kind or "events"
    if not KINDS[kind] then kind = "events" end
    local act = {
        id = cleanText(fields.id or newId(), 20),
        rev = tonumber(fields.rev) or 1,
        kind = kind,
        title = title,
        description = cleanText(fields.description, 180),
        when = cleanText(fields.when, 40),
        where = cleanText(fields.where, 40),
        capacity = capOf(fields.capacity),
        author = cleanText(fields.author or playerName() or "", 40),
        state = fields.state or "open",
        signups = {},
        created = tonumber(fields.created) or now(),
        updated = tonumber(fields.updated) or now(),
        source = opts.remote and "sync" or "local",
        approvalRequired = fields.approvalRequired == true,
        startAt = startOf(fields.startAt),
        size = Activities.CleanSize(fields.size),
        levelMin = Activities.CleanLevel(fields.levelMin),
        levelMax = Activities.CleanLevel(fields.levelMax),
        needs = Activities.CleanNeeds(fields.needs),
        recur = (fields.recur == "weekly") and "weekly" or nil,
        series = type(fields.series) == "string" and cleanText(fields.series, 20) or nil,
        template = type(fields.template) == "string" and cleanText(fields.template, 24) or nil,
    }
    if opts.remote then act.completedAt = completionTime(act, fields.completedAt) end
    if act.capacity < 0 then act.capacity = 0 end
    if act.capacity > 40 then act.capacity = 40 end
    if act.levelMin and act.levelMax and act.levelMin > act.levelMax then
        act.levelMin, act.levelMax = act.levelMax, act.levelMin
    end
    if act.recur and not act.series then act.series = act.id end
    if type(fields.signups) == "table" then
        local i
        for i = 1, #fields.signups do
            local s = Activities.ParseSignup(fields.signups[i])
            if s and s.name ~= "" then
                s.name = cleanText(s.name, 40)
                if s.name ~= "" and not Activities.IsSigned(act, s.name) then
                    act.signups[#act.signups + 1] = s
                end
            end
        end
    end
    -- Organizer is signed up.
    if act.author ~= "" and not Activities.IsSigned(act, act.author) then
        act.signups[#act.signups + 1] = { name = act.author, role = Activities.NormalizeRole(fields.authorRole) }
    end
    refreshState(act)
    -- Do not clobber a newer or equal revision we already have.
    local existing = b.activities[act.id]
    if existing then
        if (existing.approvalRequired == true) ~= act.approvalRequired then return nil, "approval-mode" end
        local have, incoming = tonumber(existing.rev) or 0, tonumber(act.rev) or 0
        if have > incoming then
            return copy(existing), "older"
        end
        if have == incoming then
            return copy(existing), "dup"
        end
    end
    b.activities[act.id] = act
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "activity-created",
                text = act.title,
                author = act.author,
                source = act.source,
                entity = act.id,
            })
        end
        if act.completedAt then recordCompletion(act, "sync") end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastActivity then
            GW.Sync.BroadcastActivity(act, "C")
        end
    end
    return copy(act)
end

function Activities.Cancel(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b or type(id) ~= "string" then return false, "missing" end
    local act = b.activities[id]
    if not act then return false, "missing" end
    if act.state == "cancelled" then return true end
    if act.completedAt then return false, "completed" end
    if not opts.remote and not Activities.CanCancel(act) then
        return false, "denied"
    end
    if opts.remote then
        -- Author, or a sender who is an officer on our roster.
        local who = opts.sender
        local allowed = who and samePlayer(act.author, who)
        if not allowed and who and GW.Permissions and GW.Permissions.IsOfficerName then
            allowed = GW.Permissions.IsOfficerName(who) and true or false
        end
        if not allowed then
            return false, "denied"
        end
    end
    if opts.rev and (tonumber(opts.rev) or 0) < (tonumber(act.rev) or 0) then
        return false, "older"
    end
    act._cacheRelay, act._snapshotSender, act._snapshotRev = nil, nil, nil
    act.state = "cancelled"
    act.rev = (tonumber(act.rev) or 1) + 1
    act.updated = now()
    local me = playerName()
    if opts.remote and me and Activities.IsSigned(act, me) and not samePlayer(act.author, me) and GW.Print then
        GW.Print(string.format(L_().ACT_NOTICE_CANCELLED or "Cancelled by the organizer: %s.", act.title or ""))
        Activities._notices = (Activities._notices or 0) + 1
    end
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "activity-cancelled",
                text = act.title,
                author = playerName() or act.author,
                source = opts.remote and "sync" or "local",
                entity = act.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastActivity then
            GW.Sync.BroadcastActivity(act, "X")
        end
    end
    return true
end

local function addSignup(act, name, role, status, note, setExtras)
    role = Activities.NormalizeRole(role)
    status = Activities.NormalizeStatus(status)
    note = Activities.CleanNote(note)
    act.signups = act.signups or {}
    local i
    for i = 1, #act.signups do
        if samePlayer(Activities.SignupName(act.signups[i]), name) then
            local cur = Activities.ParseSignup(act.signups[i]) or { name = name, role = "" }
            local changed = false
            if role ~= "" and cur.role ~= role then cur.role = role; changed = true end
            -- Status and note travel only with a 0.1.0-alpha.36+ join;
            -- an older join (setExtras false) leaves them alone.
            -- A full record (setExtras true) never rewrites someone's own
            -- status or note: it may be older than their last join.
            if setExtras == "join" then
                if cur.status ~= status then cur.status = status; changed = true end
                -- A join carries the note (empty clears it); a full
                -- record's note list can be cut short, so only a note
                -- it does carry is taken.
                if cur.note ~= note then cur.note = note; changed = true end
            end
            if changed then
                act.signups[i] = cur
                refreshState(act)
                act.updated = now()
                return true, "role"
            end
            return true, "already"
        end
    end
    act.signups[#act.signups + 1] = { name = name, role = role, status = status, note = note }
    refreshState(act)
    act.updated = now()
    -- Full activities keep a waitlist instead of turning people away.
    if Activities.SeatOf(act, name) == "waitlist" then return true, "waitlist" end
    return true
end

function Activities._SignupOf(act, name)
    if type(act) ~= "table" or type(act.signups) ~= "table" then return nil end
    local i
    for i = 1, #act.signups do
        if samePlayer(Activities.SignupName(act.signups[i]), name) then return act.signups[i] end
    end
    return nil
end

local function removeSignup(act, name)
    if type(act.signups) ~= "table" then return false end
    local i
    for i = #act.signups, 1, -1 do
        if samePlayer(Activities.SignupName(act.signups[i]), name) then
            table.remove(act.signups, i)
            -- Leaving the sign-ups also leaves the planned groups.
            local r = act.roster
            if type(r) == "table" then
                local k, v
                for k, v in pairs(r.slots or {}) do
                    if samePlayer(v, name) then r.slots[k] = nil end
                end
                for k = #(r.bench or {}), 1, -1 do
                    if samePlayer(r.bench[k], name) then table.remove(r.bench, k) end
                end
            end
            refreshState(act)
            act.updated = now()
            return true
        end
    end
    return false
end

local MAX_APPROVAL_SIGNUPS = 40

local function approvalOpen(act)
    return act and act.approvalRequired and not act.completedAt and act.state ~= "cancelled"
end

local function publishApproval(act)
    act.rev = (tonumber(act.rev) or 1) + 1
    act.updated = now()
    if GW.Sync then GW.Sync.BroadcastActivity(act, "C") end
end

local function requestApproval(act, opts, withdrawing)
    local key = approvalKey(playerName())
    if not key then return false, "name" end
    local requests = type(act._myApprovals) == "table" and act._myApprovals or {}
    local previousRequest = requests[key]
    -- Old saves have no requester identity. Use their sequence only.
    local legacy = act._myApproval
    local legacySequence = type(legacy) == "table" and tonumber(legacy.seq) or 0
    local previousSequence = tonumber(previousRequest and previousRequest.seq) or 0
    local lastSequence = tonumber(act._myApprovalSequence) or 0
    local seq = math.max(now() * 1000, legacySequence + 1, previousSequence + 1, lastSequence + 1)
    local rec = {
        seq = seq,
        action = withdrawing and "w" or "j",
        state = withdrawing and "withdrawing" or "pending",
        role = Activities.NormalizeRole(opts.role),
        status = Activities.NormalizeStatus(opts.status),
        note = Activities.CleanNote(opts.note),
    }
    if not GW.Sync or not GW.Sync.BroadcastApprovalRequest or not GW.Sync.BroadcastApprovalRequest(act.id, rec) then
        return false, "approval-sharing"
    end
    requests[key] = rec
    act._myApprovals = requests
    act._myApprovalSequence = seq
    notify()
    return true, rec.state
end

function Activities.MyApprovalRequest(id)
    local b = bucket()
    local act = b and b.activities[id]
    local r = ownApproval(act, playerName())
    if approvalOpen(act) and r and (r.state == "pending" or r.state == "withdrawing") then return r end
end

local function sendDecision(id, name, seq, decision)
    if GW.Sync and GW.Sync.BroadcastApprovalDecision then
        GW.Sync.BroadcastApprovalDecision(id, name, seq, decision)
    end
end

function Activities.ReceiveApprovalRequest(id, sender, seq, action, role, status, note)
    local b = bucket()
    local act = b and b.activities[id]
    if not act then return false, "missing" end
    local P = GW.Permissions
    local key = P and P.PlayerKey(sender)
    if not approvalOpen(act) or not samePlayer(act.author, playerName()) or not key
        or not P.IsGuildMemberName(sender) or samePlayer(sender, act.author)
        or not seq or seq < 1 or seq > 9007199254740991 or seq ~= math.floor(seq)
        or (action ~= "j" and action ~= "w") then return false, "denied" end
    local requests = act._approvalRequests or {}
    act._approvalRequests = requests
    local previous = requests[key]
    if previous and seq <= previous.seq then
        if seq == previous.seq then
            if previous.state == "approved" then
                if GW.Sync then GW.Sync.BroadcastActivity(act, "C") end
            elseif previous.state ~= "pending" then
                sendDecision(id, sender, seq, previous.state)
            end
        end
        return true, "duplicate"
    end
    local pending, total = 0, 0
    for _, req in pairs(requests) do
        total = total + 1
        if req.state == "pending" then pending = pending + 1 end
    end
    if not previous and total >= 200 then
        sendDecision(id, sender, seq, "full")
        return false, "approval-full"
    end
    local rec = {
        seq = seq, name = sender, at = previous and previous.state == "pending" and previous.at or now(),
        role = Activities.NormalizeRole(role), status = Activities.NormalizeStatus(status),
        note = Activities.CleanNote(note),
    }
    requests[key] = rec
    if action == "w" then
        rec.state = "withdrawn"
        if removeSignup(act, sender) then publishApproval(act) end
        sendDecision(id, sender, seq, rec.state)
    elseif Activities.IsSigned(act, sender) then
        rec.state = "approved"
        if GW.Sync then GW.Sync.BroadcastActivity(act, "C") end
    elseif pending >= MAX_APPROVAL_SIGNUPS and not (previous and previous.state == "pending") then
        rec.state = "full"
        sendDecision(id, sender, seq, rec.state)
    else
        rec.state = "pending"
    end
    notify()
    return true, rec.state
end

function Activities.ApprovalQueue(id)
    local b = bucket()
    local act = b and b.activities[id]
    local out = {}
    if not approvalOpen(act) or not samePlayer(act.author, playerName()) then return out end
    for _, req in pairs(act._approvalRequests or {}) do
        if req.state == "pending" then
            out[#out + 1] = {name=req.name, seq=req.seq, at=req.at, role=req.role, status=req.status, note=req.note}
        end
    end
    table.sort(out, function(a, b)
        return a.at < b.at or (a.at == b.at and a.name < b.name)
    end)
    return out
end

function Activities.DecideApproval(id, name, seq, approve)
    local b = bucket()
    local act = b and b.activities[id]
    local key = GW.Permissions.PlayerKey(name)
    local req = act and act._approvalRequests and act._approvalRequests[key]
    if not approvalOpen(act) or not samePlayer(act.author, playerName())
        or not req or req.state ~= "pending" or req.seq ~= seq
        or not GW.Permissions.IsGuildMemberName(req.name) then return false, "changed" end
    if approve and #act.signups >= MAX_APPROVAL_SIGNUPS then return false, "approval-full" end
    req.state = approve and "approved" or "declined"
    if approve then
        addSignup(act, req.name, req.role, req.status, req.note, "join")
        publishApproval(act)
    else
        sendDecision(id, req.name, seq, "declined")
    end
    notify()
    return true
end

function Activities.ApplyApprovalDecision(id, sender, target, seq, decision)
    local b = bucket()
    local act = b and b.activities[id]
    if not act then return false, "missing" end
    local r = ownApproval(act, playerName())
    if not act.approvalRequired or not r or r.seq ~= seq or not samePlayer(act.author, sender)
        or not samePlayer(target, playerName()) then return false, "denied" end
    if decision == "withdrawn" and r.state == "withdrawing" then
        r.state = "withdrawn"
        removeSignup(act, target)
    elseif (decision == "declined" or decision == "full") and r.state == "pending" then
        r.state = decision
    else
        return false, "stale"
    end
    notify()
    return true
end

local function setApprovalList(act, list)
    local new, seen = {}, {}
    for _, item in ipairs(list) do
        local s = Activities.ParseSignup(item)
        local key = s and GW.Permissions.PlayerKey(s.name)
        if not key or seen[key] then return false end
        seen[key] = true
        new[#new + 1] = s
    end
    if not seen[GW.Permissions.PlayerKey(act.author)] then return false end
    act.signups = new
    local me = playerName()
    local r = ownApproval(act, me)
    if r and r.state == "pending" and Activities.IsSigned(act, me) then
        r.state = "approved"
        if Activities.SeatOf(act, me) == "waitlist" then
            local watch = seatWatch()
            if watch then watch[act.id] = true end
        end
    end
    refreshState(act)
    return true
end

function Activities.MergeApprovalSignups(id, list, sender, rev, part, parts)
    local b = bucket()
    local act = b and b.activities[id]
    if not act then return false, "missing" end
    if not act.approvalRequired or not samePlayer(act.author, sender) then return false, "denied" end
    if (tonumber(act.rev) or 0) < (rev or 0) then return false, "missing" end
    local state = act._approvalParts
    if not state or rev ~= tonumber(act.rev) or rev ~= act._snapshotRev
        or not part or not parts or part ~= math.floor(part) or parts ~= math.floor(parts)
        or part < 1 or part > parts or parts > MAX_APPROVAL_SIGNUPS
        or #list == 0 then return false, "approval-parts" end
    if state.total and parts ~= state.total then return false, "approval-parts" end
    if state.parts[part] then return true, "duplicate" end
    if state.names + #list > state.count then return false, "approval-parts" end
    state.total, state.parts[part], state.names = parts, list, state.names + #list
    if state.names < state.count then return true, "partial" end
    local all = {}
    for i = 1, parts do
        if not state.parts[i] then return false, "approval-parts" end
        for _, entry in ipairs(state.parts[i]) do all[#all + 1] = entry end
    end
    act._approvalParts = nil
    if not setApprovalList(act, all) then return false, "approval-list" end
    notify()
    return true
end

function Activities.SignUp(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local act = b.activities[id]
    if not act then return false, "missing" end
    if act.state == "cancelled" then return false, "cancelled" end
    if act.completedAt then return false, "completed" end
    local name = opts.name or playerName()
    if not (GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(name)) then return false, "name" end
    -- A remote join must be the sender signing themselves.
    if opts.remote and opts.sender and not samePlayer(name, opts.sender) then
        return false, "denied"
    end
    if act.approvalRequired then
        if opts.remote or not samePlayer(name, playerName()) then return false, "denied" end
        if not samePlayer(act.author, name) then
            if Activities.IsSigned(act, name) then return false, "approval-already" end
            return requestApproval(act, opts, false)
        end
    end
    if act._withdrawn then act._withdrawn[GW.Permissions.PlayerKey(name)] = nil end
    act._directSignups = act._directSignups or {}
    act._directSignups[GW.Permissions.PlayerKey(name)] = true
    local role = Activities.NormalizeRole(opts.role)
    local extras = ((opts.status ~= nil) or (opts.note ~= nil) or opts.extras) and "join" or nil
    local ok, reason = addSignup(act, name, role, opts.status, opts.note, extras)
    if not ok then return false, reason end
    if reason == "already" then return true, "already" end
    if not opts.remote and Activities.SeatOf(act, name) == "waitlist" then
        local w = seatWatch()
        if w then w[act.id] = true end
    end
    if not opts.silent then
        if reason ~= "role" then
            if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
                GW.Data.Chronicle.Append({
                    kind = "activity-signup",
                    text = (name .. " signed up for " .. (act.title or "")),
                    author = name,
                    source = opts.remote and "sync" or "local",
                    entity = act.id,
                })
            end
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastJoin then
            local cur = Activities.ParseSignup(Activities._SignupOf(act, name)) or {}
            if act.approvalRequired then publishApproval(act)
            else GW.Sync.BroadcastJoin(act.id, name, "J", cur.role or role, cur.status, cur.note) end
        end
    end
    return true, reason
end

function Activities.Withdraw(id, opts)
    opts = opts or {}
    local b = bucket()
    if not b then return false, "no-guild" end
    local act = b.activities[id]
    if not act then return false, "missing" end
    if act.completedAt then return false, "completed" end
    local name = opts.name or playerName()
    if not (GW.Permissions and GW.Permissions.PlayerKey and GW.Permissions.PlayerKey(name)) then return false, "name" end
    if opts.remote and opts.sender and not samePlayer(name, opts.sender) then
        return false, "denied"
    end
    -- Organizer stays on the list; they cancel the activity instead.
    if samePlayer(act.author, name) and not opts.force then
        return false, "organizer"
    end
    if act.approvalRequired then
        if opts.remote or not samePlayer(name, playerName()) then return false, "denied" end
        local req = ownApproval(act, name)
        if not Activities.IsSigned(act, name) and not (req and (req.state == "pending" or req.state == "withdrawing")) then return false, "not-signed" end
        return requestApproval(act, opts, true)
    end
    act._withdrawn = act._withdrawn or {}
    act._withdrawn[GW.Permissions.PlayerKey(name)] = true
    if not removeSignup(act, name) then return false, "not-signed" end
    if not opts.silent then
        if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
            GW.Data.Chronicle.Append({
                kind = "activity-withdraw",
                text = (name .. " withdrew from " .. (act.title or "")),
                author = name,
                source = opts.remote and "sync" or "local",
                entity = act.id,
            })
        end
        notify()
        if not opts.remote and GW.Sync and GW.Sync.BroadcastJoin then
            GW.Sync.BroadcastJoin(act.id, name, "W")
        end
    end
    return true
end

-- Actual sender controls authority. A known guild peer may seed a missing
-- record as provisional offline cache; only author/officer updates it later.
-- Duplicate/stale snapshots never mutate participation. Direct withdrawals
-- persist until that member explicitly joins again.
function Activities.ApplyRemote(rec, sender)
    if type(rec) ~= "table" or type(rec.id) ~= "string" then return false, "bad" end
    local b = bucket()
    if not b then return false, "no-guild" end
    local existing = b.activities[rec.id]
    local authority = GW.Permissions and GW.Permissions.SnapshotAuthority and GW.Permissions.SnapshotAuthority(rec, sender, existing)
    if not authority then return false, "denied" end
    local approval = rec.approvalRequired == true
    if (existing and (existing.approvalRequired == true) ~= approval)
        or (approval and not samePlayer(sender, rec.author)) then return false, "approval-author" end
    if approval and (not rec.totalSignups or rec.totalSignups < 1 or rec.totalSignups > MAX_APPROVAL_SIGNUPS
        or rec.totalSignups ~= math.floor(rec.totalSignups) or #rec.signups > rec.totalSignups) then
        return false, "approval-list"
    end
    if rec.completedAt and not samePlayer(sender, rec.author) then
        if existing then return false, "completion-author" end
        rec.completedAt = nil
    end
    if #rec.id == 0 or #rec.id > 20 or rec.id:find("[|\n\r]") then return false, "bad" end
    if not existing then
        rec.source = "sync"
        local act, err = Activities.Create(rec, { remote = true })
        if act then
            local saved = b.activities[rec.id]
            saved._cacheRelay = authority == "cache" and sender or nil
            saved._snapshotSender, saved._snapshotRev = sender, tonumber(rec.rev)
            if approval and rec.totalSignups > #rec.signups then
                saved._approvalParts = { count=rec.totalSignups, parts={}, names=0 }
            end
        end
        return act ~= nil, err
    end
    if existing.completedAt then return true, "completed" end
    local incomingRev = tonumber(rec.rev) or 0
    local localRev = tonumber(existing.rev) or 0
    if not existing._cacheRelay and incomingRev <= localRev then
        return true, incomingRev < localRev and "older" or "dup"
    end
    existing._cacheRelay = nil
    existing._snapshotSender, existing._snapshotRev = sender, incomingRev
    -- Merge signups regardless of revision (joins can arrive out of order).
    local changed = false
    if not approval and type(rec.signups) == "table" then
        local i
        for i = 1, #rec.signups do
            local s = Activities.ParseSignup(rec.signups[i])
            if s and s.name ~= "" then
                s.name = cleanText(s.name, 40)
                if s.name ~= "" and not (existing._directSignups and existing._directSignups[GW.Permissions.PlayerKey(s.name)]) and not (existing._withdrawn and existing._withdrawn[GW.Permissions.PlayerKey(s.name)]) then
                    local ok, why = addSignup(existing, s.name, s.role, s.status, s.note, rec.extras)
                    if ok and why ~= "already" then
                        changed = true
                    end
                end
            end
        end
    end
    -- The organizer's list order is the seat order everyone uses
    -- (who is going and who waits), so take it from their records.
    if not approval and sender and samePlayer(sender, existing.author) and type(rec.signups) == "table" then
        local order, i = {}, nil
        for i = 1, #rec.signups do
            local s = Activities.ParseSignup(rec.signups[i])
            if s then order[string.lower(s.name)] = i end
        end
        local list = existing.signups or {}
        local function rank(x)
            local n = string.lower(Activities.SignupName(x) or "")
            return order[n] or 1000
        end
        local pos, ranks = {}, {}
        for i = 1, #list do
            local signup = list[i]
            pos[signup] = i
            ranks[signup] = rank(signup)
        end
        table.sort(list, function(x, y)
            local rx, ry = ranks[x], ranks[y]
            if rx ~= ry then return rx < ry end
            return pos[x] < pos[y]
        end)
        refreshState(existing)
    end
    local before = { title = existing.title, startAt = existing.startAt, where = existing.where, when = existing.when }
    if rec.title then existing.title = cleanText(rec.title, 60) end
    if rec.description then existing.description = cleanText(rec.description, 180) end
    if rec.when then existing.when = cleanText(rec.when, 40) end
    if rec.where then existing.where = cleanText(rec.where, 40) end
    if rec.kind and KINDS[rec.kind] then existing.kind = rec.kind end
    if rec.capacity ~= nil then existing.capacity = capOf(rec.capacity, existing.capacity) end
    -- The author's newer revision sets (or clears) the start time.
    if rec.startAt ~= nil then existing.startAt = startOf(rec.startAt) end
    -- 0.1.0-alpha.36 fields: absent (older peer) leaves ours alone.
    if rec.size ~= nil then existing.size = Activities.CleanSize(rec.size) end
    if rec.levelMin ~= nil then existing.levelMin = Activities.CleanLevel(rec.levelMin) end
    if rec.levelMax ~= nil then existing.levelMax = Activities.CleanLevel(rec.levelMax) end
    if rec.needs ~= nil then existing.needs = Activities.CleanNeeds(rec.needs) end
    if rec.recur ~= nil then existing.recur = (rec.recur == "weekly") and "weekly" or nil end
    if type(rec.series) == "string" and rec.series ~= "" then existing.series = cleanText(rec.series, 24) end
    -- Notice to people on the list when the organizer moves or renames it.
    local me = playerName()
    if me and Activities.IsSigned(existing, me) and not samePlayer(existing.author, me) and existing.state ~= "cancelled" then
        local moved = before.startAt ~= existing.startAt or (not existing.startAt and before.when ~= existing.when)
        local renamed = before.title ~= existing.title
        local placed = before.where ~= existing.where
        if (moved or renamed or placed) and GW.Print then
            local whenTxt = (existing.startAt and GW.Time and GW.Time.Format and GW.Time.Format(existing.startAt)) or existing.when or ""
            GW.Print(string.format(L_().ACT_NOTICE_CHANGED or "Changed by the organizer: %s — %s%s.", existing.title or "",
                whenTxt, (existing.where ~= "" and (", " .. existing.where)) or ""))
            Activities._notices = (Activities._notices or 0) + 1
        end
    end
    if rec.state == "cancelled" and existing.state ~= "cancelled" then
        existing.state = "cancelled"
        if me and Activities.IsSigned(existing, me) and not samePlayer(existing.author, me) and GW.Print then
            GW.Print(string.format(L_().ACT_NOTICE_CANCELLED or "Cancelled by the organizer: %s.", existing.title or ""))
            Activities._notices = (Activities._notices or 0) + 1
        end
    end
    if approval then
        existing._approvalParts = nil
        if rec.totalSignups == #rec.signups then setApprovalList(existing, rec.signups)
        else existing._approvalParts = {count=rec.totalSignups, parts={}, names=0} end
    end
    existing.completedAt = completionTime(existing, rec.completedAt)
    if existing.completedAt then recordCompletion(existing, "sync") end
    existing.rev = incomingRev
    existing.updated = tonumber(rec.updated) or now()
    existing.source = "sync"
    refreshState(existing)
    notify()
    return true
end

-- Activities with a known start inside [fromE, toE), soonest first.
function Activities.InRange(fromE, toE, opts)
    opts = opts or {}
    local out = {}
    local b = bucket()
    if not b then return out end

    -- Preserve Query's input order for calendar entries with tied times and titles.
    -- Sorting references avoids copying signup lists for off-screen activities.
    local records = {}
    for _, act in pairs(b.activities) do
        if type(act) == "table" and type(act.id) == "string"
            and (opts.includeCancelled or act.state ~= "cancelled") then
            records[#records + 1] = act
        end
    end
    table.sort(records, recentlyUpdatedFirst)
    for i = 1, #records do
        local act = records[i]
        local start = startOf(act.startAt)
        if start and start >= fromE and start < toE then out[#out + 1] = copy(act) end
    end
    table.sort(out, function(a, b)
        if a.startAt ~= b.startAt then return a.startAt < b.startAt end
        return (a.title or "") < (b.title or "")
    end)
    return out
end

function Activities.Unscheduled()
    local b = bucket()
    if not b then return 0 end
    local n = 0
    for _, act in pairs(b.activities) do
        if type(act) == "table" and type(act.id) == "string" and act.state ~= "cancelled" and withoutTime(act) then
            n = n + 1
        end
    end
    return n
end

-- Organizer edit (author only, like every other field change). A new
-- revision goes to the guild; people on the list get a notice.
function Activities.CanEdit(act)
    return type(act) == "table" and not act.completedAt and act.state ~= "cancelled" and samePlayer(act.author, playerName()) or false
end

function Activities.Update(id, fields)
    local b = bucket()
    if not b or type(id) ~= "string" then return nil, "missing" end
    local act = b.activities[id]
    if not act then return nil, "missing" end
    if not Activities.CanEdit(act) then return nil, "denied" end
    fields = fields or {}
    local title = fields.title ~= nil and cleanText(fields.title, 60) or act.title
    if title == "" then return nil, "title" end
    act.title = title
    if fields.kind and KINDS[fields.kind] then act.kind = fields.kind end
    if fields.description ~= nil then act.description = cleanText(fields.description, 180) end
    if fields.when ~= nil then act.when = cleanText(fields.when, 40) end
    if fields.where ~= nil then act.where = cleanText(fields.where, 40) end
    if fields.capacity ~= nil then
        local c = capOf(fields.capacity)
        if c < 0 then c = 0 end
        if c > 40 then c = 40 end
        act.capacity = c
    end
    if fields.startAt ~= nil then act.startAt = startOf(fields.startAt) end
    if fields.size ~= nil then act.size = Activities.CleanSize(fields.size) end
    if fields.levelMin ~= nil then act.levelMin = Activities.CleanLevel(fields.levelMin) end
    if fields.levelMax ~= nil then act.levelMax = Activities.CleanLevel(fields.levelMax) end
    if act.levelMin and act.levelMax and act.levelMin > act.levelMax then
        act.levelMin, act.levelMax = act.levelMax, act.levelMin
    end
    if fields.needs ~= nil then act.needs = Activities.CleanNeeds(fields.needs) end
    if fields.recur ~= nil then
        act.recur = (fields.recur == "weekly") and "weekly" or nil
        if act.recur and not act.series then act.series = act.id end
    end
    act.rev = (tonumber(act.rev) or 1) + 1
    act.updated = now()
    refreshState(act)
    if GW.Data and GW.Data.Chronicle and GW.Data.Chronicle.Append then
        GW.Data.Chronicle.Append({ kind = "activity-updated", text = act.title, author = act.author,
            source = "local", entity = act.id })
    end
    notify()
    if GW.Sync and GW.Sync.BroadcastActivity then GW.Sync.BroadcastActivity(act, "C") end
    return copy(act)
end

-- Fields for a copy in the editor (same shape, a week later if timed).
function Activities.DuplicateFields(id)
    local act = Activities.Get(id)
    if not act then return nil end
    local f = {
        title = act.title, kind = act.kind, where = act.where, description = act.description,
        capacity = act.capacity, size = act.size, levelMin = act.levelMin, levelMax = act.levelMax,
        needs = act.needs, template = act.template, approvalRequired = act.approvalRequired,
    }
    if act.startAt and GW.Time then
        local nowE = GW.Time.Now()
        local n, e = 0, act.startAt
        repeat
            n = n + 1
            e = Activities.WeekLater(act.startAt, n)
        until e > nowE or n > 520
        f.startAt = e
    else
        f.when = act.when
    end
    return f
end

-- Weekly series: when the organizer's run is over, the next week's
-- copy is posted (once; the id is fixed per week, so a second client
-- or a second pass can't double it). Only the organizer does this.
Activities.RECUR_AFTER = 3 * 3600
-- Same wall-clock time (the organizer's), n weeks on.
function Activities.WeekLater(t, weeks)
    weeks = weeks or 1
    local T = GW.Time
    if T and T.LocalParts and T.FromLocal and T.AddDays then
        local p = T.LocalParts(t)
        local day = T.AddDays(t, 7 * weeks)
        local q = T.LocalParts(day)
        local v = T.FromLocal(q.year, q.month, q.day, p.hour, p.min)
        if v then return v end
    end
    return t + 7 * 86400 * weeks
end

Activities._lastRoll = nil
function Activities.RollRecurring(nowE, force)
    local b = bucket()
    if not b then return 0 end
    nowE = nowE or (GW.Time and GW.Time.Now and GW.Time.Now()) or now()
    -- Cheap scan, but at most once a minute (called on login and when
    -- Activities or Calendar refresh).
    if not force and Activities._lastRoll and nowE - Activities._lastRoll < 60 then return 0 end
    Activities._lastRoll = nowE
    local me = playerName()
    if not me then return 0 end
    local made, id, act = 0, nil, nil
    local todo = {}
    for id, act in pairs(b.activities) do
        if type(act) == "table" and act.recur == "weekly" and act.startAt and act.state ~= "cancelled"
            and samePlayer(act.author, me) and act.startAt + Activities.RECUR_AFTER < nowE and not act.rolled then
            todo[#todo + 1] = act
        end
    end
    local i
    for i = 1, #todo do
        local a = todo[i]
        local series = a.series or a.id
        local nextAt, n = a.startAt, 0
        repeat
            n = n + 1
            nextAt = Activities.WeekLater(a.startAt, n)
        until nextAt + Activities.RECUR_AFTER >= nowE or n > 520
        -- Same id on every client and every login for that week.
        local nid = string.sub(series, 1, 15) .. "w" .. math.floor(nextAt / 604800)
        a.rolled = true
        if not b.activities[nid] then
            local made1 = Activities.Create({
                id = nid, author = me, title = a.title, kind = a.kind, description = a.description, where = a.where,
                capacity = a.capacity, size = a.size, levelMin = a.levelMin, levelMax = a.levelMax,
                needs = a.needs, recur = "weekly", series = series, template = a.template, startAt = nextAt,
                approvalRequired = a.approvalRequired,
                signups = { { name = me, role = Activities.GetRole(a, me) } },
                when = (GW.Time and GW.Time.Format and (GW.Time.Format(nextAt) .. " " .. GW.Time.ZoneLabel(nextAt))) or a.when,
            }, { remote = true })
            if made1 then
                made = made + 1
                local rec = b.activities[nid]
                if rec then
                    rec.source = "local"
                    if GW.Data.Chronicle and GW.Data.Chronicle.Append then
                        GW.Data.Chronicle.Append({ kind = "activity-created", text = rec.title, author = me, source = "local", entity = nid })
                    end
                    if GW.Sync and GW.Sync.BroadcastActivity then GW.Sync.BroadcastActivity(rec, "C") end
                end
            end
        end
    end
    if made > 0 then notify() end
    return made
end

-- Mutable record for the roster builder (Data/Roster.lua) only.
function Activities._Raw(id)
    local b = bucket()
    if not b or type(id) ~= "string" then return nil end
    return b.activities[id]
end
Activities._Notify = function() notify() end

function Activities.SamePlayer(a, b)
    return samePlayer(a, b)
end

-- 0.1.0-alpha.36: the rest of a long (raid) sign-up list, op "S".
-- Adds names we don't have; never rewrites someone's own sign-up.
function Activities.MergeSignups(id, list, sender, rev)
    local b = bucket()
    if not b then return false, "no-guild" end
    local act = b.activities[id]
    if not act then return false, "missing" end
    if act.approvalRequired then return false, "approval-author" end
    if type(list) ~= "table" then return false, "bad" end
    if not samePlayer(sender, act._snapshotSender) or tonumber(rev) ~= act._snapshotRev
        or tonumber(rev) ~= tonumber(act.rev) then return false, "denied" end
    if act.state == "cancelled" then return false, "cancelled" end
    local changed, i = false, nil
    for i = 1, #list do
        local s = list[i]
        local n = type(s) == "table" and cleanText(s.name, 40) or ""
        if n ~= "" and not n:find("[,|]") and GW.Permissions.PlayerKey(n)
            and not (act._withdrawn and act._withdrawn[GW.Permissions.PlayerKey(n)]) and not Activities.IsSigned(act, n) then
            local ok = addSignup(act, n, s.role, s.status, s.note, true)
            if ok then changed = true end
        end
    end
    if changed then notify() end
    return true, changed and "merged" or "dup"
end
