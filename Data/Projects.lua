-- Guild Hall projects are an officer-maintained, guild-visible checklist.
local ADDON, GW = ...
local P = { MAX_TITLE = 42, MAX_GOAL = 56, MAX_STEP = 36, MAX_STEPS = 3, MAX_RECORDS = 60 }
GW.Data.Projects = P

local OP, MAX_REV = "a", 2147483647
local serial = 0

local function board()
    local b, guild = GW.Storage.GuildBucket()
    if not b then return nil, nil end
    if type(b.projects) ~= "table" then b.projects = {} end
    return b.projects, guild
end

function P.CanManage()
    return GW.Identity.GuildKey() ~= nil and GW.Permissions.IsOfficer() == true
end

local function integer(value, min, max)
    local n = tonumber(value)
    if n and n >= min and n <= max and n == math.floor(n) then return n end
end

local function validId(id)
    return type(id) == "string" and #id == 20 and id:match("^[0-9A-F]+$")
end

local function clean(value, limit)
    value = GW.Compat.Plain(value)
    if type(value) ~= "string" or #value > limit then return nil end
    -- Use the same plain-text treatment as other shared Guild Hall content.
    return GW.Data.Welcome.Clean(value, limit)
end

local function validate(title, goal, labels)
    title, goal = clean(title, P.MAX_TITLE), clean(goal, P.MAX_GOAL)
    if not title or title == "" then return nil, "title" end
    if not goal then return nil, "goal" end
    if type(labels) ~= "table" then return nil, "milestones" end
    local steps, seen = {}, {}
    for i = 1, P.MAX_STEPS do
        local label = clean(labels[i] or "", P.MAX_STEP)
        if not label then return nil, "step" end
        if label ~= "" then
            local key = label:lower()
            if seen[key] then return nil, "duplicate" end
            seen[key] = true
            steps[#steps + 1] = { label = label, done = false }
        end
    end
    if #steps == 0 then return nil, "milestones" end
    return { title = title, goal = goal, steps = steps }
end

function P.Message(rec)
    local fields = { 1, OP, rec.id, rec.rev, rec.archived and "x" or "o", 0,
        rec.title, rec.goal, "", "", "" }
    for i, step in ipairs(rec.steps) do
        fields[8 + i] = step.label
        if step.done then fields[6] = fields[6] + 2 ^ (i - 1) end
    end
    return fields
end

-- Use the full record stamp to detect concurrent same-revision edits.
local function stamp(rec)
    return table.concat(P.Message(rec), "|", 4)
end

local function snapshot(rec)
    if not rec then return nil end
    local row = { id = rec.id, rev = rec.rev, title = rec.title, goal = rec.goal,
        archived = rec.archived, stamp = stamp(rec), steps = {}, completed = 0 }
    for i, step in ipairs(rec.steps) do
        row.steps[i] = { label = step.label, done = step.done }
        if step.done then row.completed = row.completed + 1 end
    end
    return row
end

local function list(records)
    local out = {}
    for _, rec in pairs(records or {}) do out[#out + 1] = rec end
    return out
end

function P.Get(id)
    local records = board()
    return snapshot(records and records[id])
end

function P.List(archived)
    local records = board()
    local out = {}
    for _, rec in pairs(records or {}) do
        if rec.archived == archived then out[#out + 1] = snapshot(rec) end
    end
    table.sort(out, function(a, b)
        if a.title == b.title then return a.id < b.id end
        return a.title < b.title
    end)
    return out
end

local function notify()
    GW.Events.Dispatch("GW_HALL")
end

local function publish(rec)
    local queued = GW.Sync.SendRaw(P.Message(rec)) == true
    notify()
    return true, rec.id, queued
end

local function canEdit(records, id, expected)
    local old = records[id]
    if not old or not expected or stamp(old) ~= expected or old.rev >= MAX_REV then return nil end
    return old
end

local function context(expectedGuild)
    if not P.CanManage() then return nil, "officer" end
    local records, guild = board()
    if not records or guild ~= expectedGuild then return nil, "guild" end
    return records
end

function P.Save(guild, id, expected, title, goal, labels)
    local records, reason = context(guild)
    if not records then return false, reason end
    local old = id and canEdit(records, id, expected)
    if id and (not old or old.archived) then return false, "changed" end
    local rec, why = validate(title, goal, labels)
    if not rec then return false, why end
    local done = {}
    if old then
        for _, step in ipairs(old.steps) do done[step.label] = step.done end
    else
        if #list(records) >= P.MAX_RECORDS then return false, "limit" end
        local t = math.floor(GW.Time.Now())
        repeat
            serial = (serial + 1) % 65536
            id = string.format("%08X%08X%04X", t, math.random(0, 0xFFFFFFF), serial)
        until not records[id]
    end
    for _, step in ipairs(rec.steps) do step.done = done[step.label] == true end
    rec.id, rec.rev, rec.archived = id, old and old.rev + 1 or 1, false
    records[id] = rec
    return publish(rec)
end

function P.SetProgress(guild, id, expected, index, done)
    local records, reason = context(guild)
    if not records then return false, reason end
    local rec = canEdit(records, id, expected)
    local step = rec and rec.steps[index]
    if not step or rec.archived or step.done == done or type(done) ~= "boolean" then return false, "changed" end
    step.done, rec.rev = done, rec.rev + 1
    return publish(rec)
end

function P.SetArchived(guild, id, expected, archived)
    local records, reason = context(guild)
    if not records then return false, reason end
    local rec = canEdit(records, id, expected)
    if not rec or rec.archived == archived or type(archived) ~= "boolean" then return false, "changed" end
    rec.archived, rec.rev = archived, rec.rev + 1
    return publish(rec)
end

function P.Messages()
    local records = board()
    local rows = list(records)
    table.sort(rows, function(a, b) return a.id < b.id end)
    local out = {}
    for i, rec in ipairs(rows) do out[i] = P.Message(rec) end
    return out
end

function P.ApplyRemote(fields, sender)
    if not GW.Permissions.IsOfficerName(sender) then return false, "denied" end
    local id, rev, state, mask = fields[3], integer(fields[4], 1, MAX_REV),
        fields[5], integer(fields[6], 0, 7)
    if #fields ~= 11 or not validId(id) or not rev or not mask or (state ~= "o" and state ~= "x") then
        return false, "fields"
    end
    local rec = validate(fields[7], fields[8], { fields[9], fields[10], fields[11] })
    if not rec or mask >= 2 ^ #rec.steps or rec.title ~= fields[7] or rec.goal ~= fields[8] then
        return false, "fields"
    end
    for i = 1, P.MAX_STEPS do
        local step = rec.steps[i]
        if (step and step.label or "") ~= fields[8 + i] then return false, "fields" end
        if step then step.done = math.floor(mask / 2 ^ (i - 1)) % 2 == 1 end
    end
    rec.id, rec.rev, rec.archived = id, rev, state == "x"
    local records = board()
    if not records then return false, "guild" end
    local old = records[id]
    -- A tie can occur when two officers edit simultaneously. The same
    -- payload wins on each peer, independent of arrival order.
    if old and (old.rev > rev or (old.rev == rev and stamp(old) >= stamp(rec))) then return true, "older" end
    if not old and #list(records) >= P.MAX_RECORDS then return false, "limit" end
    records[id] = rec
    notify()
    return true
end
