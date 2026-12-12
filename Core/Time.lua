-- Guild Gate — shared time (0.1.0-alpha.35).
-- Activities carry `startAt`: whole seconds since the Unix epoch, on
-- the realm's clock (GetServerTime). Epoch seconds mean the same
-- moment everywhere, so a run posted from New York and read in
-- Sydney is shown in each player's own local wall-clock time.
-- Pure civil-date maths below, so the conversions are testable
-- without the client; `date` is only asked for the local UTC offset.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Time = {}
GW.Time = Time

local MIN_EPOCH, MAX_EPOCH = 1500000000, 2500000000

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end

local function num(v)
    v = plain(v)
    if type(v) == "number" and v == v then return v end
    return nil
end

local function callNum(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return num(v) end
    return nil
end

-- Realm clock in epoch seconds; falls back to this computer's clock.
function Time.Now()
    if Time._now then return Time._now end
    return callNum(rawget(_G, "GetServerTime")) or callNum(rawget(_G, "time")) or 0
end

-- Seconds this computer's clock is behind the realm (server - local).
function Time.Skew()
    if Time._skew ~= nil then return Time._skew end
    local s = callNum(rawget(_G, "GetServerTime"))
    local l = callNum(rawget(_G, "time"))
    if s and l then return s - l end
    return 0
end

-- Days from 1970-01-01 for a proleptic Gregorian y/m/d (H. Hinnant).
function Time.DaysFromCivil(y, m, d)
    y = (m <= 2) and (y - 1) or y
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local mp = (m + 9) % 12
    local doy = math.floor((153 * mp + 2) / 5) + d - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    return era * 146097 + doe - 719468
end

function Time.CivilFromDays(z)
    z = z + 719468
    local era = math.floor(z / 146097)
    local doe = z - era * 146097
    local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
    local y = yoe + era * 400
    local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
    local mp = math.floor((5 * doy + 2) / 153)
    local d = doy - math.floor((153 * mp + 2) / 5) + 1
    local m = (mp < 10) and (mp + 3) or (mp - 9)
    if m <= 2 then y = y + 1 end
    return y, m, d
end

-- Wall-clock parts of an epoch as if it were UTC.
function Time.UTCParts(e)
    e = math.floor(tonumber(e) or 0)
    local days = math.floor(e / 86400)
    local secs = e - days * 86400
    local y, m, d = Time.CivilFromDays(days)
    return {
        year = y, month = m, day = d,
        hour = math.floor(secs / 3600), min = math.floor((secs % 3600) / 60),
        wday = ((days + 4) % 7) + 1, -- 1 = Sunday, like date("*t")
    }
end

function Time.FromUTCParts(y, m, d, hh, mm)
    return Time.DaysFromCivil(y, m, d) * 86400 + (hh or 0) * 3600 + (mm or 0) * 60
end

-- This computer's offset from UTC (seconds) at a moment; DST-aware
-- through `date`. Tests pin it with Time._offset.
function Time.Offset(e)
    if Time._offset ~= nil then return Time._offset end
    local d = rawget(_G, "date")
    if type(d) ~= "function" then return 0 end
    e = math.floor(tonumber(e) or 0)
    local ok1, lt = pcall(d, "*t", e)
    local ok2, ut = pcall(d, "!*t", e)
    if not (ok1 and ok2 and type(lt) == "table" and type(ut) == "table") then return 0 end
    local function safe(t)
        local out = {}
        for _, k in ipairs({ "year", "month", "day", "hour", "min" }) do
            out[k] = num(t[k])
            if not out[k] then return nil end
        end
        return out
    end
    lt, ut = safe(lt), safe(ut)
    if not (lt and ut) then return 0 end
    local a = Time.FromUTCParts(lt.year, lt.month, lt.day, lt.hour, lt.min)
    local b = Time.FromUTCParts(ut.year, ut.month, ut.day, ut.hour, ut.min)
    return a - b
end

-- Realm epoch -> this player's local wall clock.
function Time.LocalParts(startAt)
    local e = (tonumber(startAt) or 0) - Time.Skew()
    return Time.UTCParts(e + Time.Offset(e))
end

-- This player's local wall clock -> realm epoch.
function Time.FromLocal(y, m, d, hh, mm, requireExact)
    local wall = Time.FromUTCParts(y, m, d, hh, mm)
    local firstOffset = Time.Offset(wall)
    local offset = Time.Offset(wall - firstOffset)
    local e = wall - offset
    -- A skipped local hour has no matching epoch. Keep a typed time
    -- unscheduled when resolving the offset lands on another clock time.
    if requireExact and offset ~= firstOffset and Time.Offset(e) ~= offset then return nil end
    return e + Time.Skew()
end

function Time.Valid(e)
    e = num(e)
    return e ~= nil and e >= MIN_EPOCH and e <= MAX_EPOCH and math.floor(e) == e
end

function Time.Sanitize(e)
    e = tonumber(plain(e))
    if e then e = math.floor(e) end
    if Time.Valid(e) then return e end
    return nil
end

local function L() return GW.L or {} end

Time.DAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
Time.DAYS_SHORT = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
Time.MONTHS = { "January", "February", "March", "April", "May", "June", "July",
    "August", "September", "October", "November", "December" }
Time.MONTHS_SHORT = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

function Time.DayShort(w) return (L().CAL_DAYS_SHORT or Time.DAYS_SHORT)[w] or "" end
function Time.MonthShort(m) return (L().CAL_MONTHS_SHORT or Time.MONTHS_SHORT)[m] or "" end
function Time.MonthName(m) return (L().CAL_MONTHS or Time.MONTHS)[m] or "" end

function Time.Use24h()
    if Time._use24 ~= nil then return Time._use24 end
    local f = rawget(_G, "GetCVarBool")
    if type(f) == "function" then
        local ok, v = pcall(f, "timeMgrUseMilitaryTime")
        if ok and plain(v) == true then return true end
    end
    return false
end

function Time.Clock(hh, mm)
    if Time.Use24h() then return string.format("%02d:%02d", hh, mm) end
    local ap = (hh < 12) and (L().CAL_AM or "AM") or (L().CAL_PM or "PM")
    local h = hh % 12
    if h == 0 then h = 12 end
    return string.format("%d:%02d %s", h, mm, ap)
end

-- "Fri Dec 18, 8:00 PM" in this player's local time.
function Time.Format(startAt, style)
    if not Time.Valid(startAt) then return "" end
    local p = Time.LocalParts(startAt)
    local clock = Time.Clock(p.hour, p.min)
    if style == "clock" then return clock end
    if style == "day" then
        return string.format("%s %s %d", Time.DayShort(p.wday), Time.MonthShort(p.month), p.day)
    end
    return string.format("%s %s %d, %s", Time.DayShort(p.wday), Time.MonthShort(p.month), p.day, clock)
end

-- "UTC-8" / "UTC+5:30" for this player at that moment.
function Time.ZoneLabel(startAt)
    local e = (tonumber(startAt) or Time.Now()) - Time.Skew()
    local off = Time.Offset(e)
    local sign = off < 0 and "-" or "+"
    off = math.abs(off)
    local h, m = math.floor(off / 3600), math.floor((off % 3600) / 60)
    if m == 0 then return string.format("UTC%s%d", sign, h) end
    return string.format("UTC%s%d:%02d", sign, h, m)
end

-- Local midnight (realm epoch) of the day containing startAt.
function Time.DayStart(startAt)
    local p = Time.LocalParts(startAt)
    return Time.FromLocal(p.year, p.month, p.day, 0, 0)
end

function Time.DayKey(startAt)
    local p = Time.LocalParts(startAt)
    return string.format("%04d-%02d-%02d", p.year, p.month, p.day)
end

-- Local midnight `n` calendar days after the day containing startAt
-- (safe across DST changes: recomputed from the civil date).
function Time.AddDays(startAt, n)
    local p = Time.LocalParts(startAt)
    local y, m, d = Time.CivilFromDays(Time.DaysFromCivil(p.year, p.month, p.day) + n)
    return Time.FromLocal(y, m, d, 0, 0)
end

-- Sunday-start week containing startAt (local midnight).
function Time.WeekStart(startAt)
    local p = Time.LocalParts(startAt)
    return Time.AddDays(startAt, -(p.wday - 1))
end

function Time.MonthStart(startAt)
    local p = Time.LocalParts(startAt)
    return Time.FromLocal(p.year, p.month, 1, 0, 0)
end

function Time.AddMonths(startAt, n)
    local p = Time.LocalParts(startAt)
    local m0 = (p.year * 12 + (p.month - 1)) + n
    return Time.FromLocal(math.floor(m0 / 12), (m0 % 12) + 1, 1, 0, 0)
end

-- "in 2 hours", "in 15 minutes", "started 5 minutes ago".
function Time.Relative(startAt, nowE)
    nowE = nowE or Time.Now()
    local d = (tonumber(startAt) or 0) - nowE
    local LL = L()
    local function unit(n, one, many) return string.format(n == 1 and one or many, n) end
    local a = math.abs(d)
    local txt
    if a < 60 then return LL.CAL_NOW or "now" end
    if a < 3600 then txt = unit(math.floor(a / 60 + 0.5), LL.CAL_MIN1 or "%d minute", LL.CAL_MINS or "%d minutes")
    elseif a < 86400 * 2 then txt = unit(math.floor(a / 3600 + 0.5), LL.CAL_HOUR1 or "%d hour", LL.CAL_HOURS or "%d hours")
    else txt = unit(math.floor(a / 86400 + 0.5), LL.CAL_DAY1 or "%d day", LL.CAL_DAYS or "%d days") end
    if d > 0 then return string.format(LL.CAL_IN or "in %s", txt) end
    return string.format(LL.CAL_AGO or "%s ago", txt)
end

------------------------------------------------------------------------
-- Parsing what people type into the Date and Time boxes.
------------------------------------------------------------------------

local MONTH_KEYS = {}
for i, n in ipairs(Time.MONTHS) do
    MONTH_KEYS[string.lower(n)] = i
    MONTH_KEYS[string.lower(n:sub(1, 3))] = i
end
MONTH_KEYS["sept"] = 9
local DAY_KEYS = {}
for i, n in ipairs(Time.DAYS) do
    DAY_KEYS[string.lower(n)] = i
    DAY_KEYS[string.lower(n:sub(1, 3))] = i
end
DAY_KEYS["tues"], DAY_KEYS["thur"], DAY_KEYS["thurs"], DAY_KEYS["weds"] = 3, 5, 5, 4

local function trim(s)
    s = tostring(s or "")
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function localizedInput(s)
    s = string.lower(trim(plain(s)))
    -- Lua's lower() is byte-based. Fold the Spanish letters used in date
    -- input explicitly, including uppercase accented weekdays.
    for from,to in pairs({["á"]="a",["é"]="e",["í"]="i",["ó"]="o",["ú"]="u",["ü"]="u",["ñ"]="n",
        ["Á"]="a",["É"]="e",["Í"]="i",["Ó"]="o",["Ú"]="u",["Ü"]="u",["Ñ"]="n"}) do s=s:gsub(from,to) end
    local aliases=L().DATE_WORDS
    if aliases then
        s=s:gsub("%a+",function(word) return aliases[word]~=nil and aliases[word] or word end)
        s=trim(s:gsub("%s+"," "))
    end
    return s
end

local function validYMD(y, m, d)
    if not (y and m and d) or m < 1 or m > 12 or d < 1 or d > 31 then return false end
    local yy, mm, dd = Time.CivilFromDays(Time.DaysFromCivil(y, m, d))
    return yy == y and mm == m and dd == d
end

-- Returns y, m, d (local) or nil. `today` is the local parts of now.
function Time.ParseDate(s, today)
    s = localizedInput(s)
    if s == "" then return nil end
    s = s:gsub(",", " "):gsub("%s+", " ")
    local base = Time.DaysFromCivil(today.year, today.month, today.day)
    if s == "today" or s == "tonight" then return today.year, today.month, today.day end
    if s == "tomorrow" or s == "tmrw" then return Time.CivilFromDays(base + 1) end
    -- Weekday ("fri", "friday", "next fri"): the next one, today counts.
    local nextWord, wd = s:match("^(next )(%a+)$")
    wd = wd or s:match("^(%a+)$")
    local dayKey = wd and (DAY_KEYS[wd] or (L().DATE_WEEKDAYS or {})[wd])
    if dayKey then
        local ahead = (dayKey - today.wday) % 7
        if nextWord and ahead == 0 then ahead = 7 end
        return Time.CivilFromDays(base + ahead)
    end
    local y, m, d
    -- 2026-12-18
    y, m, d = s:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
    if y then
        y, m, d = tonumber(y), tonumber(m), tonumber(d)
        if validYMD(y, m, d) then return y, m, d end
        return nil
    end
    -- 12/18 or 12/18/2026 or 12/18/26 (month first; a day over 12 in
    -- the first slot is read day first, 18/12).
    local a, b, c = s:match("^(%d%d?)[/%.](%d%d?)[/%.]?(%d*)$")
    if a then
        a, b = tonumber(a), tonumber(b)
        m, d = a, b
        if (a > 12 and b <= 12) or (L().DATE_DAY_FIRST and b <= 12) then m, d = b, a end
        y = tonumber(c ~= "" and c or nil)
        if y and y < 100 then y = 2000 + y end
    else
        -- "dec 18", "december 18 2026", "18 dec", optional weekday first.
        local words = {}
        for w in s:gmatch("%S+") do words[#words + 1] = w end
        if #words > 0 and DAY_KEYS[words[1]] then table.remove(words, 1) end
        local i
        for i = 1, #words do
            local w = words[i]:gsub("(%d+)%a%a$", "%1") -- 18th, 1st
            local mk = MONTH_KEYS[w] or MONTH_KEYS[w:sub(1, 3)]
            if mk and MONTH_KEYS[w:sub(1, 3)] and #w >= 3 then
                m = mk
            elseif w:match("^%d%d?$") and not d then
                d = tonumber(w)
            elseif w:match("^%d%d%d%d$") then
                y = tonumber(w)
            else
                return nil
            end
        end
    end
    if not (m and d) then return nil end
    if not y then
        -- No year: the next such date (up to ~2 weeks back still counts
        -- as this year, so "last Friday's" typo doesn't jump a year).
        y = today.year
        if validYMD(y, m, d) and Time.DaysFromCivil(y, m, d) < base - 14 then y = y + 1 end
    end
    if not validYMD(y, m, d) then return nil end
    return y, m, d
end

-- Returns hour, minute or nil. "8pm", "8:30 pm", "20:30", "2030", "noon".
function Time.ParseClock(s)
    s = localizedInput(s)
    if s == "" then return nil end
    s = s:gsub("a%s*%.%s*m%s*%.?", "am"):gsub("p%s*%.%s*m%s*%.?", "pm")
    s = s:gsub("%s+", ""):gsub("%.", ":")
    if s == "noon" then return 12, 0 end
    if s == "midnight" then return 0, 0 end
    local h, mi, ap = s:match("^(%d%d?):?(%d%d)(%a*)$")
    if not h then
        h, ap = s:match("^(%d%d?)(%a*)$")
        mi = "0"
    end
    if not h then
        local hm = s:match("^(%d%d%d%d)$")
        if hm then h, mi, ap = hm:sub(1, 2), hm:sub(3, 4), "" end
    end
    if not h then return nil end
    h, mi = tonumber(h), tonumber(mi)
    if ap == "a" or ap == "am" then
        if h < 1 or h > 12 then return nil end
        if h == 12 then h = 0 end
    elseif ap == "p" or ap == "pm" then
        if h < 1 or h > 12 then return nil end
        if h ~= 12 then h = h + 12 end
    elseif ap ~= "" then
        return nil
    end
    if h > 23 or mi > 59 then return nil end
    return h, mi
end

-- Date box + Time box -> realm epoch, or nil and a reason.
function Time.Parse(dateStr, timeStr, nowE)
    nowE = nowE or Time.Now()
    local today = Time.LocalParts(nowE)
    local hasD, hasT = trim(plain(dateStr)) ~= "", trim(plain(timeStr)) ~= ""
    if not hasD and not hasT then return nil, "empty" end
    if not hasD then return nil, "no-date" end
    if not hasT then return nil, "no-time" end
    local y, m, d = Time.ParseDate(dateStr, today)
    if not y then return nil, "date" end
    local hh, mm = Time.ParseClock(timeStr)
    if not hh then return nil, "time" end
    local e = Time.FromLocal(y, m, d, hh, mm, true)
    if not e then return nil, "time" end
    if not Time.Valid(e) then return nil, "range" end
    return e
end

------------------------------------------------------------------------
-- Realm (server) wall clock, for the game calendar, which takes realm
-- dates and times. Offset = realm wall clock - realm epoch, rounded to
-- 15 minutes. nil when the client does not expose a realm clock.
------------------------------------------------------------------------
function Time.RealmOffset()
    if Time._realmOffset ~= nil then return Time._realmOffset end
    local now = callNum(rawget(_G, "GetServerTime"))
    if not now then return nil end
    local ns = rawget(_G, "C_DateAndTime")
    local t
    if type(ns) == "table" and type(ns.GetCurrentCalendarTime) == "function" then
        local ok, v = pcall(ns.GetCurrentCalendarTime)
        if ok and type(v) == "table" then t = v end
    end
    if not t then return nil end
    local y, mo = num(t.year), num(t.month)
    local d = num(t.monthDay) or num(t.day)
    local h, mi = num(t.hour), num(t.minute)
    if not (y and mo and d and h and mi) then return nil end
    local wall = Time.FromUTCParts(y, mo, d, h, mi)
    local off = wall - now
    return math.floor(off / 900 + 0.5) * 900
end

function Time.RealmParts(startAt)
    local off = Time.RealmOffset()
    if off == nil then return nil end
    return Time.UTCParts((tonumber(startAt) or 0) + off)
end
