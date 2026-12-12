-- Guild Gate — a local log of activity and request events this
-- client has seen. It is not a complete guild history: entries only
-- exist for what this addon observed (created here or received over
-- sync). Never includes private notes, officer notes, or whispers.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Chronicle = {}
GW.Data = GW.Data or {}
GW.Data.Chronicle = Chronicle

local MAX = 200
-- A retained history row can age out while the native log still contains it.
-- Keep only the most recent native snapshot, scoped to its history table.
local lastHistory, lastNative

local function now()
    if time then return time() end
    return 0
end

local function bucket()
    if GW.Storage and GW.Storage.GuildBucket then
        return GW.Storage.GuildBucket()
    end
    return nil
end

function Chronicle.Append(entry)
    local b = bucket()
    if not b then return false end
    if type(entry) ~= "table" then return false end
    local text = entry.text
    if type(text) ~= "string" then text = "" end
    text = text:gsub("[%c]", " ")
    if #text > 200 then text = text:sub(1, 200) end
    b.chronicle = b.chronicle or {}
    b.chronicle[#b.chronicle + 1] = {
        t = tonumber(entry.t) or now(),
        kind = tostring(entry.kind or "event"),
        text = text,
        author = tostring(entry.author or ""),
        source = (entry.source == "sync" and "sync")
            or (entry.source == "game" and "game")
            or "local",
        entity = entry.entity,
        fp = type(entry.fp) == "string" and entry.fp or nil,
    }
    while #b.chronicle > MAX do
        table.remove(b.chronicle, 1)
    end
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_CHRONICLE")
    end
    return true
end

function Chronicle.Query(opts)
    opts = opts or {}
    local b = bucket()
    local out, i = {}, 1
    if not b or type(b.chronicle) ~= "table" then return out end
    for i = #b.chronicle, 1, -1 do
        local e = b.chronicle[i]
        if type(e) == "table" then
            local src = e.source
            local want = opts.source
            local keep = true
            if want == "game" and src ~= "game" then
                keep = false
            elseif want == "addon" and src == "game" then
                keep = false
            end
            if keep then
                out[#out + 1] = {
                    t = e.t, kind = e.kind, text = e.text,
                    author = e.author, source = src, entity = e.entity,
                    fp = e.fp,
                }
            end
        end
        if opts.limit and #out >= opts.limit then break end
    end
    return out
end

function Chronicle.ClearLocal()
    -- Exposed from Settings. Clears this character's local log for
    -- the current guild (addon entries and imported game news).
    -- Game news can be read again on the next ingest.
    local b = bucket()
    if not b then return false end
    b.chronicle = {}
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_CHRONICLE")
    end
    return true
end

function Chronicle.IngestNative()
    -- Read the client's guild event log if the API exists. Fail soft.
    -- Dedupes by fingerprint so a second pass does not double entries.
    if not (GW.Compat and GW.Compat.GetGuildEvents) then return 0 end
    local evs = GW.Compat.GetGuildEvents()
    if type(evs) ~= "table" or #evs == 0 then return 0 end
    local b = bucket()
    if not b then return 0 end
    b.chronicle = b.chronicle or {}
    local have, i
    local previous = lastHistory == b.chronicle and lastNative or {}
    local observed = {}
    local added = 0
    for i = 1, #evs do
        local ev = evs[i]
        if type(ev) == "table" and type(ev.text) == "string" and ev.text ~= "" then
            local fp = ev.fp
            if type(fp) ~= "string" or fp == "" then
                fp = "game:" .. ev.text
            end
            observed[fp] = true
            -- Previously observed news is already accounted for. Only index
            -- saved history when the client presents an unfamiliar fingerprint.
            if not previous[fp] and not have then
                have = {}
                for j = 1, #b.chronicle do
                    local entry = b.chronicle[j]
                    local key = type(entry) == "table" and entry.fp
                    if type(key) == "string" then have[key] = true end
                end
            end
            if not previous[fp] and not have[fp] then
                have[fp] = true
                b.chronicle[#b.chronicle + 1] = {
                    t = tonumber(ev.t) or (time and time() or 0),
                    kind = "guild-event",
                    text = ev.text:gsub("[%c]", " "):sub(1, 200),
                    author = "",
                    source = "game",
                    entity = "game",
                    fp = fp,
                }
                added = added + 1
            end
        end
    end
    while #b.chronicle > MAX do
        table.remove(b.chronicle, 1)
    end
    lastHistory, lastNative = b.chronicle, observed
    if added > 0 and GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_CHRONICLE")
    end
    return added
end
