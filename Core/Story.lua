-- Guild Gate — spoiler-free story mode (0.1.0-alpha.33).
-- Guild posts (the message of the day, activity titles and notes,
-- help requests, Chronicle lines) can carry story spoilers: a quest
-- twist, a dungeon's ending, a boss reveal. Anyone writing a post can
-- wrap that part in [spoiler] ... [/spoiler]. With story mode on (the
-- default) Guild Gate shows "[spoiler hidden]" in its place, so you
-- can read the post without learning what comes next. Turn story
-- mode off in Settings (or the welcome tour) to read everything.
--
-- The stored and synced text is never changed: masking happens only
-- when Guild Gate draws a line, and edit boxes always get the raw
-- text. Secret values are skipped, never compared or matched.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Story = {}
GW.Story = Story

Story.OPEN = "[spoiler]"
Story.CLOSE = "[/spoiler]"

function Story.IsOn()
    if not (GW.Storage and GW.Storage.Get) then return true end
    return GW.Storage.Get("storyMode", true) ~= false
end

function Story.SetOn(on)
    if GW.Storage and GW.Storage.Set then
        GW.Storage.Set("storyMode", on and true or false)
    end
    if GW.Events and GW.Events.Dispatch then
        GW.Events.Dispatch("GW_STORY")
    end
end

local function plain(v)
    if GW.Compat and GW.Compat.IsSecret and GW.Compat.IsSecret(v) then
        return nil
    end
    if type(v) ~= "string" then return nil end
    return v
end

-- Case-insensitive find of a literal tag from position init.
local function findTag(lower, tag, init)
    return string.find(lower, tag, init, true)
end

-- Returns: text with spoilers handled, and how many were hidden.
-- on == nil means "use the saved setting".
function Story.Mask(text, on)
    local s = plain(text)
    if not s then return "", 0 end
    if s == "" then return s, 0 end
    local lower = string.lower(s)
    if not findTag(lower, Story.OPEN, 1) then
        -- Fast path: no spoiler tags at all. A stray close tag is
        -- just dropped so it does not show up as clutter.
        if findTag(lower, Story.CLOSE, 1) then
            local out = s:gsub("%[/[Ss][Pp][Oo][Ii][Ll][Ee][Rr]%]", "")
            return out, 0
        end
        return s, 0
    end
    if on == nil then on = Story.IsOn() end
    local L = GW.L or {}
    local hidden = L.STORY_HIDDEN or "[spoiler hidden]"
    local parts, pos, n = {}, 1, 0
    while true do
        local a, b = findTag(lower, Story.OPEN, pos)
        if not a then
            parts[#parts + 1] = s:sub(pos)
            break
        end
        parts[#parts + 1] = s:sub(pos, a - 1)
        local c, d = findTag(lower, Story.CLOSE, b + 1)
        local inner
        if c then
            inner = s:sub(b + 1, c - 1)
            pos = d + 1
        else
            -- Unclosed: hide to the end of the post.
            inner = s:sub(b + 1)
            pos = #s + 1
        end
        if on then
            n = n + 1
            parts[#parts + 1] = hidden
        else
            parts[#parts + 1] = inner
        end
        if pos > #s then break end
    end
    return table.concat(parts), n
end

-- Convenience for display sites: masked text only.
function Story.Show(text)
    local out = Story.Mask(text)
    return out
end

function Story.HasSpoiler(text)
    local s = plain(text)
    if not s then return false end
    return findTag(string.lower(s), Story.OPEN, 1) ~= nil
end
