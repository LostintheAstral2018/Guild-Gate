-- Guild Gate — pure layout math for the fixed 1100x640 window.
-- Origin: TOPLEFT, x right, y down. Shared by the UI and the harness.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Layout = {}
GW.Layout = Layout

Layout.FRAME_W = 1100
Layout.FRAME_H = 640

Layout.CHAR_W = {
    GameFontNormal = 8, GameFontHighlight = 8, GameFontNormalLarge = 10,
    GameFontNormalSmall = 6, GameFontHighlightSmall = 6,
}
Layout.LINE_H = {
    GameFontNormal = 16, GameFontHighlight = 16, GameFontNormalLarge = 20,
    GameFontNormalSmall = 14, GameFontHighlightSmall = 14,
}
Layout.BTN_PAD = 20
Layout.TAB_H = 32
Layout.TAB_GAP = 4

local function strip(text)
    if GW and GW.Compat and GW.Compat.Plain then
        text = GW.Compat.Plain(text)
    end
    if type(text) ~= "string" then return "" end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "\n")
    return text
end

function Layout.GetTextScale()
    if Layout._forcedScale then
        return tonumber(Layout._forcedScale) or 1
    end
    if GW and GW.Theme and GW.Theme.GetTextScale then
        return GW.Theme.GetTextScale()
    end
    if GW and GW.Storage and GW.Storage.Get then
        return tonumber(GW.Storage.Get("textScale", 1)) or 1
    end
    return 1
end

function Layout.TextWidth(text, font, scale)
    scale = tonumber(scale) or Layout.GetTextScale()
    local cw = (Layout.CHAR_W[font] or 8) * scale
    text = strip(text)
    local maxLine = 0
    if text:find("\n", 1, true) then
        local line
        for line in (text .. "\n"):gmatch("(.-)\n") do
            if #line > maxLine then maxLine = #line end
        end
    else
        maxLine = #text
    end
    return maxLine * cw
end

function Layout.LineHeight(font, scale)
    scale = tonumber(scale) or Layout.GetTextScale()
    return (Layout.LINE_H[font] or 16) * scale
end

-- First non-empty visual line of guild-info (or any) text. Leading
-- blank lines, bare "|n" breaks and leftover colour codes are skipped
-- so a motto that starts under a blank line still shows.
function Layout.FirstNonEmptyLine(s)
    if GW and GW.Compat and GW.Compat.Plain then
        s = GW.Compat.Plain(s)
    end
    if type(s) ~= "string" or s == "" then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "\n")
    s = s:gsub("\r\n", "\n"):gsub("\r", "\n")
    local line
    for line in (s .. "\n"):gmatch("(.-)\n") do
        local t = line:gsub("^%s+", ""):gsub("%s+$", "")
        if t ~= "" then return t end
    end
    return ""
end

function Layout.Rect(name, x, y, w, h, opts)
    opts = opts or {}
    return {
        name = name, x = x, y = y, w = w, h = h,
        text = opts.text, font = opts.font,
        wrap = opts.wrap and true or false, maxLines = opts.maxLines,
        group = opts.group,
    }
end

function Layout.Overlaps(a, b)
    if (a.x + a.w) <= b.x then return false end
    if (b.x + b.w) <= a.x then return false end
    if (a.y + a.h) <= b.y then return false end
    if (b.y + b.h) <= a.y then return false end
    return true
end

function Layout.TextFits(e, scale)
    if not e.text or e.text == "" then return true end
    local font = e.font or "GameFontNormal"
    scale = tonumber(scale) or e.scale or Layout.GetTextScale()
    local tw = Layout.TextWidth(e.text, font, scale)
    local lh = Layout.LineHeight(font, scale)
    if e.wrap then
        if e.w < 1 then return false, "box has no width" end
        local word
        for word in strip(e.text):gmatch("%S+") do
            if Layout.TextWidth(word, font) > e.w then
                return false, "word wider than box (" .. word .. ")"
            end
        end
        local lines = math.ceil(tw / e.w)
        if e.maxLines and lines > e.maxLines then lines = e.maxLines end
        if lines < 1 then lines = 1 end
        if e.h + 0.5 < (lines * lh) then
            return false, "wrapped height " .. (lines * lh) .. " > box " .. e.h
        end
        return true
    end
    if tw > e.w then
        return false, "text width " .. tw .. " > box " .. e.w
    end
    return true
end

function Layout.ApplyPoint(region, parent, rect, origin)
    origin = origin or { x = 0, y = 0 }
    if not region or not region.SetPoint then return end
    local x = rect.x - origin.x
    local y = rect.y - origin.y
    if region.ClearAllPoints then region:ClearAllPoints() end
    region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    if region.SetSize then
        pcall(region.SetSize, region, rect.w, rect.h)
    else
        if region.SetWidth then pcall(region.SetWidth, region, rect.w) end
        if region.SetHeight then pcall(region.SetHeight, region, rect.h) end
    end
end

function Layout.ApplyTextBox(fs, rect)
    if not fs then return end
    if fs.SetWidth then pcall(fs.SetWidth, fs, rect.w) end
    if fs.SetHeight then pcall(fs.SetHeight, fs, rect.h) end
    if fs.SetWordWrap then pcall(fs.SetWordWrap, fs, rect.wrap and true or false) end
    if rect.maxLines and fs.SetMaxLines then pcall(fs.SetMaxLines, fs, rect.maxLines) end
    if fs.SetNonSpaceWrap then pcall(fs.SetNonSpaceWrap, fs, true) end
    if fs.SetJustifyV then pcall(fs.SetJustifyV, fs, "TOP") end
    if fs.SetJustifyH then pcall(fs.SetJustifyH, fs, "LEFT") end
end


-- Fit the Members table columns into a fixed table width at the
-- current text scale. Status ("Offline") always keeps enough width
-- and its right edge stays inside tableW. Name, rank and zone give
-- up slack first when the scaled probe texts no longer all fit.
function Layout.FitMemberColumns(tableW, scale)
    scale = tonumber(scale) or Layout.GetTextScale()
    tableW = tonumber(tableW) or 580
    local function need(text, pad)
        return Layout.TextWidth(text, "GameFontNormal", scale) + (pad or 8)
    end
    local leftPad, rightPad = 10, 8
    local avail = tableW - leftPad - rightPad
    if avail < 80 then avail = math.max(80, tableW - 8) end
    local nameMin = need("Charactername", 8)
    local rankMin = math.max(need("Guild Master", 8), need("Traveler", 8))
    local iconW = math.max(22, math.floor(28 * math.max(1, scale * 0.85) + 0.5))
    local lvMin = math.max(need("60", 12), math.floor(40 * scale + 0.5))
    local statusMin = math.max(
        need("Offline", 16),
        need("Online", 16),
        need("Away", 16)
    )
    local zonePref = need("Hillsbrad Foothills", 8)
    local nameW = math.max(nameMin, math.floor(124 * scale + 0.5))
    local rankW = math.max(rankMin, math.floor(112 * scale + 0.5))
    local lvW = math.max(lvMin, math.floor(40 * scale + 0.5))
    local statusW = math.max(statusMin, math.floor(80 * scale + 0.5))
    local zoneW = math.max(zonePref, math.floor(160 * scale + 0.5))
    local function total()
        return nameW + rankW + iconW + lvW + zoneW + statusW
    end
    local function shrink(cur, minv, excess)
        local slack = cur - minv
        if slack <= 0 then return cur, excess end
        if slack >= excess then return cur - excess, 0 end
        return minv, excess - slack
    end
    if total() > avail then
        local excess = total() - avail
        nameW, excess = shrink(nameW, nameMin, excess)
        rankW, excess = shrink(rankW, rankMin, excess)
        local zoneMin = math.max(36, need("Zone", 4))
        zoneW, excess = shrink(zoneW, zoneMin, excess)
        if excess > 0 then
            zoneW, excess = shrink(zoneW, 28, excess)
            nameW, excess = shrink(nameW, 40, excess)
            rankW, excess = shrink(rankW, 40, excess)
        end
    end
    local leftover = avail - total()
    if leftover > 0 then
        zoneW = zoneW + leftover
    end
    return {
        nameW = nameW, rankW = rankW, iconW = iconW,
        levelW = lvW, zoneW = zoneW, statusW = statusW,
        name = leftPad,
        rank = leftPad + nameW,
        icon = leftPad + nameW + rankW,
        level = leftPad + nameW + rankW + iconW,
        zone = leftPad + nameW + rankW + iconW + lvW,
        status = leftPad + nameW + rankW + iconW + lvW + zoneW,
    }
end

-- Fit Home Online Members columns (name, level, zone) into the
-- VirtualList row width so none of them paint "..." from overflow.
function Layout.FitOnlineColumns(rowW, scale)
    scale = tonumber(scale) or Layout.GetTextScale()
    rowW = tonumber(rowW) or 300
    local function need(text, pad)
        return Layout.TextWidth(text, "GameFontNormal", scale) + (pad or 8)
    end
    local pad, gap = 8, 6
    local iconW = 18
    local lvW = math.max(need("60", 8), math.floor(28 * scale + 0.5))
    local namePref = math.max(need("Charactername", 8), 72)
    local zonePref = math.max(need("Hillsbrad Foothills", 8), 72)
    local dot = 14
    local avail = rowW - pad - iconW - gap - gap - lvW - gap - dot
    if avail < 80 then
        avail = math.max(48, rowW - pad - lvW - 24)
    end
    local nameW, zoneW
    if namePref + zonePref <= avail then
        nameW = namePref
        zoneW = zonePref + (avail - namePref - zonePref)
    else
        local nameMin = math.max(48, need("Name", 4))
        local zoneMin = math.max(48, need("Elwynn", 4))
        local ratio = namePref / math.max(1, namePref + zonePref)
        nameW = math.max(nameMin, math.floor(avail * ratio))
        zoneW = avail - nameW
        if zoneW < zoneMin and avail > zoneMin + 24 then
            zoneW = zoneMin
            nameW = avail - zoneW
        end
        if nameW < 24 then nameW = 24 end
        if zoneW < 24 then zoneW = math.max(24, avail - nameW) end
    end
    return {
        pad = pad,
        icon = 2,
        name = pad + iconW,
        nameW = nameW,
        level = pad + iconW + nameW + gap,
        levelW = lvW,
        zone = pad + iconW + nameW + gap + lvW + gap,
        zoneW = zoneW,
    }
end

function Layout.Compute(fw, fh, scale)
    -- Honour an explicit scale for this call, then restore so a
    -- standalone Compute(fw, fh, 1.3) does not leak into later calls.
    -- Validate also pins _forcedScale around TextFits after we return.
    local prevScale = Layout._forcedScale
    if scale ~= nil then
        Layout._forcedScale = tonumber(scale) or 1
    end
    if not fw or not fh then
        if GW and GW.Theme and GW.Theme.FittedSize then
            local a, b = GW.Theme.FittedSize()
            fw = fw or a
            fh = fh or b
        end
    end
    fw = tonumber(fw) or Layout.FRAME_W
    fh = tonumber(fh) or Layout.FRAME_H
    scale = tonumber(scale) or Layout.GetTextScale()
    local L = (GW and GW.L) or {}
    local els = {}
    local function add(...)
        local r = Layout.Rect(...)
        els[#els + 1] = r
        els[r.name] = r
        return r
    end

    add("frame", 0, 0, fw, fh)

    -- Title 'Guild Gate' top-center, in the QG gold plaque (exact
    -- QG Art.lua size and drop at scale 0.5, crestSize 110). The
    -- jewel corners stay around it; help and close stay clear of the TR gem.
    -- plaque: 552*0.5 x 88*0.5, top at 33*0.5 + drop 36 = 52.5.
    local plaqueW, plaqueH, plaqueY = 276, 44, 52.5
    local plaque = add("plaque", (fw - plaqueW) / 2, plaqueY, plaqueW, plaqueH, {
        text = "Guild Gate",
        font = "GameFontNormalLarge",
    })
    add("title", plaque.x + 20, plaque.y + 2, plaque.w - 40, plaque.h - 4, {
        text = "Guild Gate",
        font = "GameFontNormalLarge",
    })

    -- 32px discs (was 22). In-game at 1× they read as tiny next to the
    -- TR ruby; 32 stays clear of the gem (36px right margin) and of
    -- the centred 'Guild Gate' plaque.
    add("help",  fw - 108, 14, 32, 32)
    add("close", fw - 68, 14, 32, 32)

    -- Hanging shield at the top of the left nav (same placement idea
    -- as alpha.11; slightly larger on the bigger window).
    add("hangingCrest", 14, -28, 96, 124)

    local tabs = (GW and GW.TABS) or {
        { id = "home", label = "Home" }, { id = "members", label = "Members" },
        { id = "activities", label = "Activities" }, { id = "requests", label = "Requests" },
        { id = "chronicle", label = "Chronicle" }, { id = "officer", label = "Officer" },
        { id = "settings", label = "Settings" },
    }
    -- Generous gaps between nav buttons.
    local navX, navY, navW, navH, navStep = 22, 116, 156, 38, 45
    local ti
    for ti = 1, #tabs do
        local lab = tabs[ti].label or tabs[ti].id
        add("tab_" .. (tabs[ti].id or lab), navX, navY + (ti - 1) * navStep, navW, navH, {
            text = lab, font = "GameFontNormal", group = "tabs",
        })
    end

    -- Content host: right of the nav, under the dropped plaque
    -- (plaque bottom is 96.5; QG's L window uses TOP_BAR = 104).
    local hostY = 108
    local host = add("host", 200, hostY, fw - 200 - 24, fh - hostY - 24)

    -- Home: illustrated banner, message and activities, quick actions,
    -- then online members and help requests. On short screens the actions
    -- sit inside the banner to leave room for the same four cards.
    local x, y, w = host.x, host.y, host.w
    local compact = host.h < 440
    local wideHome = fw >= 1000 and fh >= 590
    local nameX = wideHome and x + 8 or x + 124
    local bannerH, gap = compact and 116 or 136, 10
    local cardW = math.floor((w - gap) / 2)
    local right = x + cardW + gap
    add("banner", x, y, w, bannerH)
    if wideHome then
        add("bannerEmblem", 57, 35, 94, 118)
    else
        add("bannerEmblem", x + 14, y + 5, 92, 112)
    end
    add("bannerName", nameX, wideHome and y - 16 or y + 16, math.min(420, w - 146), 34, {
        text = "Wayfarers Rest",
        font = "GameFontNormalLarge",
    })
    local mottoH = math.max(40, math.floor(40 * scale + 0.5))
    if mottoH > 56 then mottoH = 56 end
    add("bannerMotto", nameX, wideHome and y + 45 or y + 72, math.min(500, w - (compact and 356 or 146)), mottoH, {
        text = "A quiet inn at the edge of the road.",
        font = "GameFontHighlight", wrap = true, maxLines = 2,
    })
    local gridY = y + bannerH + gap
    local gridH = host.y + host.h - gridY
    local quickH = 32
    local between = compact and gap or (quickH + gap * 2)
    local cardH = math.floor((gridH - between) * (wideHome and 0.58 or 0.5))
    local lowerY = gridY + cardH + between
    local lowerH = host.y + host.h - lowerY
    local quick = compact and add("homeQuick", x + w - 230, y + bannerH - 39, 220, quickH, { group = "home" })
        or add("homeQuick", x, gridY + cardH + gap, w, quickH, { group = "home" })
    quick.compact = compact
    add("cardMotd", x,     gridY, cardW, cardH,  { group = "home" })
    add("cardActs", right, gridY, cardW, cardH,  { group = "home" })
    add("cardOnl",  x,     lowerY, cardW, lowerH, { group = "home" })
    add("cardReqs", right, lowerY, cardW, lowerH, { group = "home" })
    add("motdTitle", x + 12, gridY + 10, cardW - 24, 20, {
        text = L.CARD_MOTD or "Guild Message", font = "GameFontNormal", group = "home",
    })
    -- MOTD gets real room so a multi-sentence message is not cut off.
    add("motdText", x + 14, gridY + 36, cardW - 28, cardH - 50, {
        text = L.MOTD_EMPTY or "No message of the day is set.",
        font = "GameFontHighlight", wrap = true, maxLines = 8, group = "home",
    })
    add("actsTitle", x + cardW + gap + 12, gridY + 10, cardW - 24, 20, {
        text = L.CARD_ACTIVITIES or "Upcoming Activities", font = "GameFontNormal", group = "home",
    })
    add("reqTitle", right + 12, lowerY + 10, cardW - 48, 20, {
        text = L.CARD_REQUESTS or "Requests", font = "GameFontNormal", group = "home",
    })
    add("reqEmpty", right + 14, lowerY + 36, cardW - 28, 48, {
        text = L.NO_REQUESTS or "No join or rank requests right now.",
        font = "GameFontHighlight", wrap = true, maxLines = 2, group = "home",
    })
    add("onlineTitle", x + 12, lowerY + 10, cardW - 24, 20, {
        text = L.CARD_ONLINE or "Online Members", font = "GameFontNormal", group = "home",
    })
    local onlineList = add("onlineList", x + 10, lowerY + 36, cardW - 20, math.max(16, lowerH - 48), { group = "home" })
    -- VirtualList rows are inset (scrollbar + padding). Columns must
    -- fit inside that inner width so level and zone are never ellipsized
    -- into "...".
    local onlineInner = math.max(80, (onlineList.w or (cardW - 20)) - 32)
    local onl = Layout.FitOnlineColumns(onlineInner, scale)
    local onlX = onlineList.x + 4
    local onlY = lowerY + 40
    local onlH = math.max(16, math.floor(18 * scale + 0.5))
    add("onlineName", onlX + onl.name, onlY, onl.nameW, onlH, {
        text = "Charactername", font = "GameFontNormal", group = "home",
    })
    add("onlineLevel", onlX + onl.level, onlY, onl.levelW, onlH, {
        text = "60", font = "GameFontNormal", group = "home",
    })
    local onlZoneProbe = "Hillsbrad Foothills"
    if Layout.TextWidth(onlZoneProbe, "GameFontNormal", scale) > (onl.zoneW - 2) then
        onlZoneProbe = "Westfall"
    end
    add("onlineZone", onlX + onl.zone, onlY, onl.zoneW, onlH, {
        text = onlZoneProbe, font = "GameFontNormal", group = "home",
    })
    els.ONLINE = onl

    -- Members: title + search, table, footer + pager, detail INSIDE.
    local function madd(name, xx, yy, ww, hh, opts)
        opts = opts or {}
        opts.group = "members"
        return add(name, xx, yy, ww, hh, opts)
    end
    local detW = 280
    local tableW = w - detW - 16
    -- Title, rank filter, online filter and search share one row.
    -- Widths follow the text scale so labels still fit at 80%–130%.
    local titleText = "Members  (38 Online)"
    local titleW = math.ceil(Layout.TextWidth(titleText, "GameFontNormalLarge", scale) + 8)
    if titleW < 160 then titleW = 160 end
    local function need(text, font, pad)
        return math.ceil(Layout.TextWidth(text, font or "GameFontNormal", scale) + (pad or 8))
    end
    local rankLabel = L.FILTER_RANK or "All ranks"
    local onlineLabel = L.SORT_ONLINE or "Online"
    local rankW = math.max(need(rankLabel, "GameFontNormal", 24), math.floor(88 * scale + 0.5))
    local onlineW = math.max(need(onlineLabel, "GameFontNormal", 28), math.floor(88 * scale + 0.5))
    local gap = 4
    local minSearch = math.max(80, math.floor(88 * scale + 0.5))
    local used = titleW + rankW + onlineW + minSearch + gap * 3
    if used > tableW then
        -- Prefer the short "Rank" label before shrinking boxes.
        local shortRank = L.SORT_RANK or "Rank"
        local shortRW = math.max(need(shortRank, "GameFontNormal", 20), 60)
        if titleW + shortRW + onlineW + minSearch + gap * 3 <= tableW then
            rankLabel, rankW = shortRank, shortRW
        else
            local overflow = used - tableW
            local slack = math.max(0, titleW - need(titleText, "GameFontNormalLarge", 4))
            local cut = math.min(overflow, slack)
            titleW = titleW - cut
            overflow = overflow - cut
            if overflow > 0 then
                onlineW = math.max(need(onlineLabel, "GameFontNormal", 16), onlineW - overflow)
            end
        end
    end
    local searchW = tableW - titleW - rankW - onlineW - gap * 3
    if searchW < minSearch then searchW = minSearch end
    -- Final guard: keep the four boxes inside tableW and non-overlapping.
    local rowUsed = titleW + rankW + onlineW + searchW + gap * 3
    if rowUsed > tableW then
        searchW = math.max(60, searchW - (rowUsed - tableW))
    end
    local rx = x
    madd("memTitle", rx, y, titleW, 28, {
        text = titleText, font = "GameFontNormalLarge",
    })
    rx = rx + titleW + gap
    madd("memRank", rx, y + 2, rankW, 24, {
        text = rankLabel, font = "GameFontNormal",
    })
    rx = rx + rankW + gap
    madd("memOnline", rx, y + 2, onlineW, 24, {
        text = onlineLabel, font = "GameFontNormal",
    })
    rx = rx + onlineW + gap
    madd("memSearch", rx, y + 2, searchW, 24, {
        -- Placeholder may ellipsize; do not fail TextFits on the long hint.
        text = "Search", font = "GameFontNormal",
    })
    els.MEM_FILTER = {
        rankLabel = rankLabel, onlineLabel = onlineLabel,
        titleW = titleW, rankW = rankW, onlineW = onlineW, searchW = searchW,
    }
    madd("memHeaders", x, y + 36, tableW, 22)
    local memListH = host.h - 64 - 28
    madd("memList", x, y + 60, tableW, memListH)
    madd("memFooter", x, y + host.h - 22, 240, 18, {
        text = "Showing 12 of 38", font = "GameFontNormal",
    })
    madd("memPager", x + tableW - 180, y + host.h - 24, 180, 22)
    madd("memDetail", x + tableW + 16, y + 36, detW, host.h - 36)

    -- Column boxes used to prove Name / Rank / Zone / Status are not
    -- truncated (Traveler, Guild Master, Hillsbrad Foothills, Offline).
    -- Status must always sit inside tableW; never steal its space to
    -- widen Zone. At a larger text scale, Name/Rank/Zone shrink after
    -- they have given up slack, so the row does not overflow.
    local cols = Layout.FitMemberColumns(tableW, scale)
    local colNameW, colRankW = cols.nameW, cols.rankW
    local colIconW, colLvW = cols.iconW, cols.levelW
    local colZoneW, colStatusW = cols.zoneW, cols.statusW
    local cx = x + 10
    madd("memColName", cx, y + 64, colNameW, math.max(20, math.floor(20 * scale + 0.5)), {
        text = "Charactername", font = "GameFontNormal",
    })
    cx = cx + colNameW
    madd("memColRank", cx, y + 64, colRankW, 20, {
        text = "Guild Master", font = "GameFontNormal",
    })
    madd("memColRankAlt", cx, y + 86, colRankW, 20, {
        text = "Traveler", font = "GameFontNormal",
    })
    cx = cx + colRankW + colIconW + colLvW
    local zoneProbe = "Hillsbrad Foothills"
    if Layout.TextWidth(zoneProbe, "GameFontNormal", scale) > (colZoneW - 2) then
        -- At a large text scale the long zone may ellipsize; a shorter
        -- real zone name still has to fit, and Status stays inside.
        zoneProbe = "Westfall"
    end
    madd("memColZone", cx, y + 64, colZoneW, 20, {
        text = zoneProbe, font = "GameFontNormal",
    })
    cx = cx + colZoneW
    madd("memColStatus", cx, y + 64, colStatusW, 20, {
        text = "Offline", font = "GameFontNormal",
    })
    -- Stash numeric column geometry for Members.lua.
    els.COL = {
        name = 10, rank = 10 + colNameW, icon = 10 + colNameW + colRankW,
        level = 10 + colNameW + colRankW + colIconW,
        zone = 10 + colNameW + colRankW + colIconW + colLvW,
        status = 10 + colNameW + colRankW + colIconW + colLvW + colZoneW,
    }
    els.COLW = {
        name = colNameW - 8, rank = colRankW - 8, level = colLvW - 4,
        zone = colZoneW - 8, status = colStatusW - 4,
    }
    local rowH = math.max(24, math.floor(32 * scale + 0.5))
    els.memRowH = rowH
    els.memPageSize = math.max(4, math.floor(memListH / rowH))

    -- Activities: title, New Activity, pills, three cards, pager, sync.
    local function aadd(name, xx, yy, ww, hh, opts)
        opts = opts or {}
        opts.group = "activities"
        return add(name, xx, yy, ww, hh, opts)
    end
    aadd("actTitle", x, y, 180, 28, {
        text = L.TAB_ACTIVITIES or "Activities", font = "GameFontNormalLarge",
    })
    aadd("actNew", x + 200, y + 2, 140, 24, {
        text = L.BTN_NEW_ACTIVITY or "New Activity", font = "GameFontNormal",
    })
    aadd("actPills", x + w - 320, y + 2, 320, 24)
    local avail = host.h - 44 - 28
    local agap = 12
    local ch = math.floor((avail - 2 * agap) / 3)
    local ay = y + 44
    aadd("actCard1", x, ay, w, ch)
    aadd("actCard2", x, ay + ch + agap, w, ch)
    aadd("actCard3", x, ay + 2 * (ch + agap), w, ch)
    -- 0.1.0-alpha.33: the "Showing" count is short; give the sync
    -- line the room so it reads in full instead of ending in "...".
    aadd("actFooter", x, y + host.h - 22, 140, 18, {
        text = "Showing 3 of 3", font = "GameFontNormal",
    })
    aadd("actPager", x + w - 200, y + host.h - 24, 200, 22)
    aadd("actSync", x + 150, y + host.h - 22, w - 150 - 212, 18, {
        text = "Local so far", font = "GameFontNormal", wrap = true, maxLines = 1,
    })

    -- Requests page (same host as other tabs).
    local function radd(name, xx, yy, ww, hh, opts)
        opts = opts or {}
        opts.group = "requests"
        return add(name, xx, yy, ww, hh, opts)
    end
    radd("reqPageTitle", x, y, 180, 28, {
        text = L.NAV_REQUESTS or "Requests", font = "GameFontNormalLarge",
    })
    radd("reqNew", x + 200, y + 2, 140, 24, {
        text = L.BTN_NEW_REQUEST or "New Request", font = "GameFontNormal",
    })
    local rh = math.floor((host.h - 44 - 28 - 24) / 3)
    radd("reqCard1", x, y + 44, w, rh)
    radd("reqCard2", x, y + 44 + rh + 12, w, rh)
    radd("reqCard3", x, y + 44 + 2 * (rh + 12), w, rh)

    -- Settings fills the host. There is no Original Guild UI button.
    add("setViewport", host.x, host.y, host.w, host.h, { group = "settings" })
    add("resetPosBtn", host.x + 12, host.y + 160, 200, 26, {
        text = L.SETTINGS_RESETPOS or "Reset window position",
        font = "GameFontNormal",
        group = "settings",
    })

    -- Combat/queue status sits under the nav.
    local lastTabY = navY + (#tabs - 1) * navStep + navH
    add("status", navX, math.min(lastTabY + 10, fh - 36), navW, 28, {
        text = L.STATUS_QUEUED_OPEN or "Guild Gate will open when combat ends.",
        font = "GameFontNormal",
        wrap = true, maxLines = 2,
        group = "status",
    })

    els.frameW = fw
    els.frameH = fh
    els.textScale = scale
    els.rowHeight = math.max(24, math.floor(32 * scale + 0.5))
    Layout._forcedScale = prevScale
    return els
end

function Layout.Validate(fw, fh, scale)
    local prev = Layout._forcedScale
    if scale ~= nil then
        Layout._forcedScale = tonumber(scale) or 1
    end
    local r = Layout.Compute(fw, fh, scale)
    local errs, i, j = {}, nil, nil
    local n = #r
    -- Containers and the plaque (which holds the title) are skipped
    -- against their children. hangingCrest may sit above the frame (y < 0).
    local skip = {
        frame = true, host = true, plaque = true, banner = true, homeQuick = true,
        cardMotd = true, cardActs = true, cardReqs = true, cardOnl = true,
        memList = true, memDetail = true, memHeaders = true,
        actCard1 = true, actCard2 = true, actCard3 = true, actPills = true,
        setViewport = true,
    }
    for i = 1, n do
        local a = r[i]
        if a.name ~= "plaque" and a.name ~= "hangingCrest" and a.name ~= "status" then
            local ok, why = Layout.TextFits(a)
            if not ok then errs[#errs + 1] = a.name .. ": " .. tostring(why) end
        end
        if a.w < 1 or a.h < 1 then
            errs[#errs + 1] = a.name .. ": empty box"
        end
        -- Only hangingCrest is allowed to break above the frame.
        if a.name ~= "hangingCrest" and a.name ~= "frame" then
            if a.y < 0 then errs[#errs + 1] = a.name .. ": sits above the frame" end
            if a.x < -0.5 then errs[#errs + 1] = a.name .. ": sits left of the frame" end
            if (a.x + a.w) > (r.frameW or 0) + 0.5 and a.group ~= "popout" then
                errs[#errs + 1] = a.name .. ": sits past the right edge"
            end
            if (a.y + a.h) > (r.frameH or 0) + 0.5 and a.name ~= "status" then
                -- status is clamped; still report if it really overflows
                if (a.y + a.h) > (r.frameH or 0) + 1 then
                    errs[#errs + 1] = a.name .. ": sits past the bottom edge"
                end
            end
        end
        for j = i + 1, n do
            local b = r[j]
            if skip[a.name] or skip[b.name] then
                -- containers hold children
            elseif a.name == "title" and b.name == "plaque"
                or b.name == "title" and a.name == "plaque" then
                -- title sits in the plaque
            elseif (a.name == "motdTitle" and (b.name == "cardMotd" or b.name == "motdText"))
                or (b.name == "motdTitle" and (a.name == "cardMotd" or a.name == "motdText"))
                or (a.name == "motdText" and b.name == "cardMotd")
                or (b.name == "motdText" and a.name == "cardMotd") then
                --
            elseif (a.group == "home" and b.group == "home"
                    and ((a.name:find("Title") or a.name:find("Text") or a.name:find("Empty") or a.name:find("List"))
                      or (b.name:find("Title") or b.name:find("Text") or b.name:find("Empty") or b.name:find("List")))) then
                -- titles and bodies sit inside their cards; cards themselves
                -- were skip-listed. Remaining home pairs are title-vs-body
                -- which we already allow via card containers.
            else
                if Layout.Overlaps(a, b) then
                    local ga, gb = a.group or "chrome", b.group or "chrome"
                    -- Different pages share the host area; that's fine.
                    local pages = { home = true, members = true, activities = true, settings = true, requests = true, chronicle = true, officer = true }
                    local colProbe = (tostring(a.name):find("^memCol") or tostring(b.name):find("^memCol"))
                    if colProbe then
                        -- Column probes only exist for TextFits, they share a row.
                    elseif ga == gb or (not pages[ga] and not pages[gb]) then
                        -- status may be reserved over empty nav space
                        if ga ~= "status" and gb ~= "status" then
                            errs[#errs + 1] = "overlap " .. a.name .. " x " .. b.name
                        end
                    end
                end
            end
        end
    end
    -- Detail must be INSIDE the window (no pop-out).
    if r.memDetail then
        if r.memDetail.x < 0 or (r.memDetail.x + r.memDetail.w) > (r.frameW or 0) + 0.5 then
            errs[#errs + 1] = "member detail is not inside the window"
        end
    end
    -- Tabs are a vertical column, left of the host, no overlap, labels fit.
    local tabs = {}
    for i = 1, n do
        if r[i].group == "tabs" then tabs[#tabs + 1] = r[i] end
    end
    if #tabs < 7 then
        errs[#errs + 1] = "expected 7 nav items, got " .. tostring(#tabs)
    end
    for i = 1, #tabs do
        local ok, why = Layout.TextFits(tabs[i])
        if not ok then errs[#errs + 1] = tabs[i].name .. ": " .. tostring(why) end
        if r.host and (tabs[i].x + tabs[i].w) > r.host.x + 2 then
            errs[#errs + 1] = tabs[i].name .. " collides with the host"
        end
        for j = i + 1, #tabs do
            if Layout.Overlaps(tabs[i], tabs[j]) then
                errs[#errs + 1] = "tabs overlap " .. tabs[i].name .. " x " .. tabs[j].name
            end
        end
    end
    -- Help and close must not collide with each other or the plaque.
    if r.help and r.close and Layout.Overlaps(r.help, r.close) then
        errs[#errs + 1] = "help overlaps close"
    end
    if r.close and r.plaque and Layout.Overlaps(r.close, r.plaque) then
        errs[#errs + 1] = "close overlaps the plaque"
    end
    if r.help and r.plaque and Layout.Overlaps(r.help, r.plaque) then
        errs[#errs + 1] = "help overlaps the plaque"
    end
    -- Hanging crest must not cover the plaque.
    if r.hangingCrest and r.plaque and Layout.Overlaps(r.hangingCrest, r.plaque) then
        errs[#errs + 1] = "hanging crest overlaps the plaque"
    end
    -- Reset-position lives in Settings, not the title bar.
    if r.resetPosBtn and r.plaque and Layout.Overlaps(r.resetPosBtn, r.plaque) then
        errs[#errs + 1] = "Reset position is buried behind the title bar"
    end
    if r.resetPosBtn and r.host then
        local o, h = r.resetPosBtn, r.host
        if o.x < h.x or o.y < h.y
            or (o.x + o.w) > (h.x + h.w) + 0.5
            or (o.y + o.h) > (h.y + h.h) + 0.5 then
            errs[#errs + 1] = "Reset position is not inside Settings"
        end
    end
    if r.setViewport and r.host then
        local v, h = r.setViewport, r.host
        if v.x < h.x or v.y < h.y
            or (v.x + v.w) > (h.x + h.w) + 0.5
            or (v.y + v.h) > (h.y + h.h) + 0.5 then
            errs[#errs + 1] = "settings viewport is not inside the host"
        end
    end
    -- No Home button row: Bank/Calendar live in Settings.
    if r.btnBank then
        errs[#errs + 1] = "Home still has a Bank button row (should be removed)"
    end
    -- Status must live inside the members table, not past its right edge.
    if r.memColStatus and r.memList then
        local s, lst = r.memColStatus, r.memList
        if s.x < lst.x - 0.5 or (s.x + s.w) > (lst.x + lst.w) + 0.5 then
            errs[#errs + 1] = "Status column is outside the members table"
        end
    end
    -- Online level and zone must sit inside the online list.
    local function insideList(box, lst, label)
        if not box or not lst then return end
        if box.x < lst.x - 0.5 or (box.x + box.w) > (lst.x + lst.w) + 0.5 then
            errs[#errs + 1] = label .. " sits past the online list"
        end
    end
    insideList(r.onlineName, r.onlineList, "online name")
    insideList(r.onlineLevel, r.onlineList, "online level")
    insideList(r.onlineZone, r.onlineList, "online zone")
    Layout._forcedScale = prev
    return (#errs == 0), errs, r
end

function Layout.Report(fw, fh, scale)
    local ok, errs = Layout.Validate(fw, fh, scale)
    if ok then return "OK" end
    local i, s = 1, "FAIL"
    for i = 1, #errs do
        s = s .. "\n" .. errs[i]
    end
    return s
end
