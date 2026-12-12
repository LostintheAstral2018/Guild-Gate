-- Portable personal preferences. The code contains only allowlisted
-- booleans and integers, and never reads guild or character data.
local _, GW = ...
local Transfer = { MAX_BYTES = 512 }
GW.PreferencesTransfer = Transfer
local HEADER = "GG-PREFS/1"
local FIELDS = {
    { key="textScale", label="Text size", kind="percent", default=1 },
    { key="sound", label="Interface sounds", default=true },
    { key="reminders", label="Signed-up activity reminders", default=true },
    { key="remindSoon", label="Advance reminder", default=true },
    { key="remindLead", label="Advance reminder time", kind="minutes", default=15 },
    { key="remindAtStart", label="Start reminder", default=true },
    { key="remindAlert", label="Show an on-screen alert", default=true },
    { key="remindSound", label="Play the alert sound", default=true },
    { key="storyMode", label="Spoiler-free story mode", default=true },
    { key="greeter", label="Welcome greeter", default=true },
}
local BY_KEY = {}
for _, field in ipairs(FIELDS) do BY_KEY[field.key] = field end
local LEADS = { [5]=true, [10]=true, [15]=true, [30]=true, [60]=true }

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function decode(field, bytes)
    if not bytes then return nil end
    if not field.kind then
        if bytes == "0" then return false end
        if bytes == "1" then return true end
    elseif #bytes <= 3 and bytes:match("^[1-9]%d*$") then
        local n = tonumber(bytes)
        if field.kind == "percent" and n >= 80 and n <= 130 and n % 5 == 0 then return n / 100 end
        if field.kind == "minutes" and LEADS[n] then return n end
    end
end

local function current(field)
    local v = plain(GW.Storage.Get(field.key, field.default))
    if not field.kind then return v ~= false end
    local n = tonumber(v) or field.default
    if n ~= n then return field.default end
    if field.kind == "percent" then
        return math.max(80, math.min(130, math.floor(n * 20 + 0.5) * 5)) / 100
    end
    return LEADS[n] and n or field.default
end

local function encode(field, value, human)
    if field.kind == "percent" then return string.format("%d%s", math.floor(value * 100 + 0.5), human and "%" or "") end
    if field.kind == "minutes" then return string.format("%d%s", value, human and " min" or "") end
    if human then return value and "On" or "Off" end
    return value and "1" or "0"
end

function Transfer.Export()
    local parts = {HEADER}
    for _, field in ipairs(FIELDS) do
        parts[#parts+1] = field.key .. "=" .. encode(field, current(field), false)
    end
    return table.concat(parts, ";")
end

local function parse(text)
    text = plain(text)
    if type(text) ~= "string" or #text > Transfer.MAX_BYTES then return nil, "size" end
    text = text:match("^%s*(.-)%s*$")
    local header, body = text:match("^([^;]+);(.+)$")
    if not header or header ~= HEADER then return nil, "version" end
    if body:sub(1, 1) == ";" or body:sub(-1) == ";" or body:find(";;", 1, true) then return nil, "invalid" end
    local values = {}
    for piece in body:gmatch("[^;]+") do
        local key, bytes = piece:match("^([A-Za-z]+)=(%d+)$")
        local field = BY_KEY[key]
        if not field or values[key] ~= nil then return nil, "invalid" end
        local value = decode(field, bytes)
        if value == nil then return nil, "invalid" end
        values[key] = value
    end
    if not next(values) then return nil, "invalid" end
    return values
end

function Transfer.Preview(text)
    local values, reason = parse(text)
    if not values then return nil, reason end
    local rows, signature = {}, {}
    for _, field in ipairs(FIELDS) do
        local v = values[field.key]
        if v ~= nil then
            local previous = current(field)
            signature[#signature+1] = field.key .. "=" .. encode(field, previous, false)
            if previous ~= v then
                rows[#rows+1] = field.label .. ": " .. encode(field, previous, true) .. " → " .. encode(field, v, true)
            end
        end
    end
    return { text=text, rows=rows, signature=table.concat(signature,";") }
end

function Transfer.Apply(text, preview)
    local fresh, reason = Transfer.Preview(text)
    if not fresh then return false, reason end
    if not preview or text ~= preview.text or preview.signature ~= fresh.signature then return false, "preview" end
    local values = parse(text)
    local changed = {}
    for _, field in ipairs(FIELDS) do
        local v = values[field.key]
        if v ~= nil and current(field) ~= v then
            GW.Storage.Set(field.key, v)
            changed[field.key] = true
        end
    end
    return true, changed
end
