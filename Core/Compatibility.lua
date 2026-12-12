-- Guild Gate — Compatibility adapter for the Forever client.
-- Every client API call used by this addon goes through here and fails
-- softly. UI modules must not call scattered C_* or legacy globals
-- directly.
--
-- Evidence for what exists on Forever (Interface 16001, Wow.exe
-- 1.60.1.70888, flavor wowf) is recorded in Docs/capability-matrix.md.
-- String presence in the executable is not a runtime proof: Probe()
-- fills GW.Caps when the addon loads, and every call is pcall'd.
local ADDON, GW = ...
local Compat = {}
GW.Compat = Compat

local function isfn(v)
    return type(v) == "function"
end

local function istable(v)
    return type(v) == "table"
end

-- Forever (1.60.1) marks some Blizzard strings as secret values:
-- unit names, zone text, chat, tooltip, guild roster names and notes,
-- MOTD. Tainted addon code must not compare them (==, ~=, <, >),
-- take #, use them as table keys, string-match, concat, or
-- boolean-test a secret boolean. The client API is issecretvalue
-- (and canaccessvalue). The older name issecret is not on this
-- client; checking only that name is a no-op and lets compares
-- throw "attempt to compare local '?' (a secret string value, ...)".
-- When a value is secret we skip it, or pass it to a widget via pcall.
-- There is no global seterrorhandler hook; our own errors are
-- captured with xpcall/pcall.

function Compat.IsSecret(v)
    -- hotfix: secret-safe: plain nil/boolean/number/string fast paths ask the client first.
    if type(v) == "nil" then return false end
    local isv = rawget(_G, "issecretvalue")
    if type(isv) == "function" then
        local okS, rS = pcall(isv, v)
        if okS then
            if rS then return true end
            local can0 = rawget(_G, "canaccessvalue")
            if type(can0) ~= "function" then return false end
            local okC, rC = pcall(can0, v)
            if okC then return rC == false end
            return false
        end
    end
    -- nil is never secret. Guard the compare: a secret may throw on ==.
    local okNil, isNil = pcall(function() return v == nil end)
    if okNil and isNil then return false end
    if not okNil then return true end
    local fn = rawget(_G, "issecretvalue")
    if type(fn) ~= "function" then
        fn = rawget(_G, "issecret")
    end
    if type(fn) == "function" then
        local ok, r = pcall(fn, v)
        if ok then return r and true or false end
    end
    local can = rawget(_G, "canaccessvalue")
    if type(can) == "function" then
        local ok, r = pcall(can, v)
        -- false: the caller may not operate on the value (a secret,
        -- when tainted). true: it is safe to inspect.
        if ok and r == false then return true end
        if ok and r == true then return false end
    end
    -- Last resort: a compare that throws is treated as secret.
    local ok = pcall(function() local _ = (v == v) end)
    return not ok
end

-- A value we may compare, match, concat, or use as a table key.
-- Secrets become nil.
function Compat.Plain(v)
    if Compat.IsSecret(v) then return nil end
    return v
end

-- Safe == / < that never throw on secrets. Secrets do not equal
-- anything (including each other) and sort after plain values.
function Compat.SafeEqual(a, b)
    if Compat.IsSecret(a) or Compat.IsSecret(b) then return false end
    local ok, r = pcall(function() return a == b end)
    return ok and r and true or false
end

function Compat.SafeLess(a, b)
    local sa, sb = Compat.IsSecret(a), Compat.IsSecret(b)
    if sa and sb then return false end
    if sa then return false end
    if sb then return true end
    if a == nil then a = "" end
    if b == nil then b = "" end
    local ok, r = pcall(function() return a < b end)
    return ok and r and true or false
end

function Compat.SafeLower(s)
    s = Compat.Plain(s)
    if type(s) ~= "string" then return "" end
    if strlower then
        local ok, r = pcall(strlower, s)
        if ok and type(r) == "string" then return r end
    end
    local ok, r = pcall(function() return string.lower(s) end)
    if ok and type(r) == "string" then return r end
    return ""
end

function Compat.SafeFind(s, pat, init, plain)
    s = Compat.Plain(s)
    if type(s) ~= "string" or s == "" then return nil end
    if pat ~= nil and Compat.IsSecret(pat) then return nil end
    local ok, a, b, c = pcall(string.find, s, pat, init, plain)
    if not ok then return nil end
    return a, b, c
end

function Compat.SafeLen(s)
    s = Compat.Plain(s)
    if type(s) ~= "string" then return 0 end
    local ok, n = pcall(function() return #s end)
    if ok and type(n) == "number" then return n end
    return 0
end

function Compat.SafeBool(v)
    if Compat.IsSecret(v) or type(v) == "nil" then return false end
    local ok, r = pcall(function() return not not v end)
    return ok and r and true or false
end

-- Match two player or roster names, ignoring realm and case.
-- Secret names never match.
function Compat.NamesEqual(a, b)
    a, b = Compat.Plain(a), Compat.Plain(b)
    if type(a) ~= "string" or type(b) ~= "string" or a == "" or b == "" then
        return false
    end
    if Compat.SafeEqual(a, b) then return true end
    if Compat.SafeLower(a) == Compat.SafeLower(b) then return true end
    local _, sa = Compat.SplitQualifiedName(a)
    local _, sb = Compat.SplitQualifiedName(b)
    sa, sb = sa or a, sb or b
    if Compat.SafeLower(sa) == Compat.SafeLower(sb) then return true end
    return false
end

-- hotfix: secret-safe helpers (Compat.Num, PlainPCall, GuardedOnUpdate).
-- A number we may compare or do arithmetic on; secret or non-number -> nil.
function Compat.Num(v)
    if Compat.IsSecret(v) or type(v) == "nil" then return nil end
    local ok, n = pcall(tonumber, v)
    if not ok or type(n) ~= "number" or Compat.IsSecret(n) then return nil end
    if n ~= n then return nil end
    return n
end

-- pcall whose return values are passed through Compat.Plain: any value
-- the client hands back as secret becomes nil ("unknown").
local _rawpcall = pcall
local function plainRest(ok, ...)
    local n = select("#", ...)
    if n == 0 then return ok end
    if n == 1 then return ok, Compat.Plain((...)) end
    local t = { ... }
    for i = 1, n do t[i] = Compat.Plain(t[i]) end
    return ok, unpack(t, 1, n)
end
function Compat.PlainPCall(fn, ...)
    local r = { _rawpcall(fn, ...) }
    if not r[1] then return false, r[2] end
    return plainRest(true, unpack(r, 2, table.maxn(r)))
end

-- The only way this addon installs an OnUpdate: the first error turns
-- the handler off (and hides the frame) so it can never flood errors.
function Compat.GuardedOnUpdate(frame, fn, where)
    if type(frame) ~= "table" or not frame.SetScript then return false end
    if type(fn) ~= "function" then frame:SetScript("OnUpdate", nil); return false end
    frame:SetScript("OnUpdate", function(self, elapsed)
        local ok, err = _rawpcall(fn, self, elapsed)
        if not ok then
            _rawpcall(frame.SetScript, frame, "OnUpdate", nil)
            if frame.Hide and frame ~= rawget(_G, "UIParent") and where ~= "noHide" then _rawpcall(frame.Hide, frame) end
            if GW.NoteError then _rawpcall(GW.NoteError, "onupdate:" .. tostring(where or "?"), err) end
        end
    end)
    return true
end

-- From here on, every pcall in this file returns plain values only.
local pcall = Compat.PlainPCall

function Compat.HasNS(name, method)
    local t = _G[name]
    if not istable(t) then return false end
    if method == nil then return true end
    return t[method] ~= nil
end

function Compat.Call(fn, ...)
    if not isfn(fn) then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g, h
end

function Compat.PCall(fn, ...)
    -- Returns ok, ...  (ok is false when fn is missing or errors)
    if not isfn(fn) then return false end
    return pcall(fn, ...)
end

function Compat.CallNamed(name, ...)
    return Compat.Call(_G[name], ...)
end

function Compat.CallNS(ns, method, ...)
    local t = _G[ns]
    if not istable(t) or not isfn(t[method]) then return nil end
    return Compat.Call(t[method], ...)
end

function Compat.PCallNS(ns, method, ...)
    local t = _G[ns]
    if not istable(t) or not isfn(t[method]) then return false end
    return pcall(t[method], ...)
end

function Compat.InCombat()
    if isfn(InCombatLockdown) then
        local ok, v = pcall(InCombatLockdown)
        if ok and v then return true end
    end
    return false
end

local function inventory(ns)
    local t = _G[ns]
    if not istable(t) then return nil end
    local names = {}
    for k, v in pairs(t) do
        if isfn(v) and type(k) == "string" then
            names[#names + 1] = k
        end
    end
    table.sort(names)
    return names
end

function Compat.Probe()
    local c = {}
    c.probedAt = (date and Compat.Call(date, "%Y-%m-%d %H:%M:%S")) or "?"
    c.IsInGuild = isfn(IsInGuild)
    c.GetGuildInfo = isfn(GetGuildInfo)
    c.GetNumGuildMembers = isfn(GetNumGuildMembers)
    c.GetGuildRosterInfo = isfn(GetGuildRosterInfo)
    c.GuildRoster = isfn(GuildRoster)
    c.C_GuildInfo = istable(C_GuildInfo)
    c.C_GuildInfo_methods = inventory("C_GuildInfo")
    c.C_GuildInfo_GuildRoster = Compat.HasNS("C_GuildInfo", "GuildRoster")
    c.GetGuildRosterMOTD = isfn(GetGuildRosterMOTD) or isfn(GetGuildMOTD)
    c.C_GuildInfo_GetMOTD = Compat.HasNS("C_GuildInfo", "GetMOTD")
        or Compat.HasNS("C_GuildInfo", "GetGuildMOTD")
        or Compat.HasNS("C_GuildInfo", "GetGuildRosterMOTD")
    c.GuildSetMOTD = isfn(GuildSetMOTD) or isfn(SetGuildMOTD)
    c.C_GuildInfo_SetMOTD = Compat.HasNS("C_GuildInfo", "SetMOTD")
        or Compat.HasNS("C_GuildInfo", "SetGuildMOTD")
        or Compat.HasNS("C_GuildInfo", "SetGuildRosterMOTD")
    c.CanEditMOTD = isfn(CanEditMOTD) or Compat.HasNS("C_GuildInfo", "CanEditMOTD")
    c.CanGuildInvite = isfn(CanGuildInvite) or Compat.HasNS("C_GuildInfo", "CanGuildInvite")
    c.CanEditPublicNote = isfn(CanEditPublicNote)
    c.CanEditOfficerNote = isfn(CanEditOfficerNote)
    c.CanViewOfficerNote = isfn(CanViewOfficerNote)
    c.CanGuildPromote = isfn(CanGuildPromote) or Compat.HasNS("C_GuildInfo", "CanGuildPromote")
    c.CanGuildDemote = isfn(CanGuildDemote) or Compat.HasNS("C_GuildInfo", "CanGuildDemote")
    c.CanGuildRemove = isfn(CanGuildRemove) or Compat.HasNS("C_GuildInfo", "CanGuildRemove")
    c.CanEditGuildInfo = isfn(CanEditGuildInfo) or Compat.HasNS("C_GuildInfo", "CanEditGuildInfo")
    c.GuildInvite = isfn(GuildInvite) or isfn(GuildInviteByName) or Compat.HasNS("C_GuildInfo", "InviteByName")
    c.GuildPromote = isfn(GuildPromote) or isfn(GuildPromoteByName)
    c.GuildDemote = isfn(GuildDemote) or isfn(GuildDemoteByName)
    c.GuildUninvite = isfn(GuildUninvite) or isfn(GuildUninviteByName)
    c.LeaveGuild = isfn(LeaveGuild) or Compat.HasNS("C_GuildInfo", "LeaveGuild")
    c.GetGuildInfoText = isfn(GetGuildInfoText)
    c.SetGuildInfoText = isfn(SetGuildInfoText)
    c.ToggleGuildBank = isfn(ToggleGuildBank) or isfn(ToggleGuildBankFrame)
    c.ToggleCalendar = isfn(ToggleCalendar) or isfn(ToggleGuildCalendar)
    c.GuildRosterSetPublicNote = isfn(GuildRosterSetPublicNote) or isfn(GuildRosterSetPublicNote)
    c.SetPublicNote = isfn(GuildRosterSetPublicNote) or Compat.HasNS("C_GuildInfo", "SetPublicNote")
    c.SetOfficerNote = isfn(GuildRosterSetOfficerNote) or Compat.HasNS("C_GuildInfo", "SetOfficerNote")
    c.GetGuildRosterLastOnline = isfn(GetGuildRosterLastOnline)
    c.GetGuildRosterShowOffline = isfn(GetGuildRosterShowOffline)
    c.SetGuildRosterShowOffline = isfn(SetGuildRosterShowOffline)
    c.GetGuildLogoInfo = isfn(GetGuildLogoInfo)
    c.GetGuildTabardFileNames = isfn(GetGuildTabardFileNames)
    c.GetGuildTabardFiles = isfn(GetGuildTabardFiles)
    c.GetGuildTabardInfo = Compat.HasNS("C_GuildInfo", "GetGuildTabardInfo")
    c.SetSmallGuildTabardTextures = isfn(SetSmallGuildTabardTextures)
    c.SetLargeGuildTabardTextures = isfn(SetLargeGuildTabardTextures)
    c.GuildControlGetNumRanks = isfn(GuildControlGetNumRanks)
    c.GuildControlGetRankName = isfn(GuildControlGetRankName)
    c.QueryGuildEventLog = isfn(QueryGuildEventLog)
    c.GetGuildEventInfo = isfn(GetGuildEventInfo)
    c.C_Club = istable(C_Club)
    c.C_Club_methods = inventory("C_Club")
    c.C_ClubFinder = istable(C_ClubFinder)
    c.C_Calendar = istable(C_Calendar)
    c.C_Calendar_methods = inventory("C_Calendar")
    c.C_GuildBank = istable(C_GuildBank)
    c.C_ChatInfo = istable(C_ChatInfo)
    c.C_ChatInfo_methods = inventory("C_ChatInfo")
    c.C_ChatInfo_Send = Compat.HasNS("C_ChatInfo", "SendAddonMessage")
    c.C_ChatInfo_Register = Compat.HasNS("C_ChatInfo", "RegisterAddonMessagePrefix")
    c.SendAddonMessage = isfn(SendAddonMessage)
    c.RegisterAddonMessagePrefix = isfn(RegisterAddonMessagePrefix)
    c.C_Timer = Compat.HasNS("C_Timer", "After")
    c.C_EventUtils = Compat.HasNS("C_EventUtils", "IsEventValid")
    c.C_PartyInfo = istable(C_PartyInfo)
    c.InviteUnit = isfn(InviteUnit) or Compat.HasNS("C_PartyInfo", "InviteUnit")
    c.InCombatLockdown = isfn(InCombatLockdown)
    -- The live API is issecretvalue; issecret is the older name and
    -- is not present on Forever 1.60.1.
    c.issecretvalue = isfn(rawget(_G, "issecretvalue"))
    c.canaccessvalue = isfn(rawget(_G, "canaccessvalue"))
    c.issecret = isfn(rawget(_G, "issecret"))
    c.hooksecurefunc = isfn(hooksecurefunc)
    c.ToggleGuildFrame = isfn(ToggleGuildFrame)
    c.ToggleFriendsFrame = isfn(ToggleFriendsFrame)
    c.ToggleCommunitiesFrame = isfn(ToggleCommunitiesFrame)
    c.GuildFrame = _G.GuildFrame ~= nil
    c.FriendsFrame = _G.FriendsFrame ~= nil
    c.CommunitiesFrame = _G.CommunitiesFrame ~= nil
    c.HideUIPanel = isfn(HideUIPanel)
    c.ShowUIPanel = isfn(ShowUIPanel)
    c.ChatFrame_SendTell = isfn(ChatFrame_SendTell)
    c.ChatFrame_OpenChat = isfn(ChatFrame_OpenChat)
    c.InspectUnit = isfn(InspectUnit)
    c.GetBindingKey = isfn(GetBindingKey)
    c.SetOverrideBinding = isfn(SetOverrideBinding)
    c.SetOverrideBindingClick = isfn(SetOverrideBindingClick)
    c.ClearOverrideBindings = isfn(ClearOverrideBindings)
    c.GetBinding = isfn(GetBinding)
    c.GetBindingAction = isfn(GetBindingAction)
    c.IsGuildLeader = isfn(IsGuildLeader) or Compat.HasNS("C_GuildInfo", "IsGuildLeader")
    c.GetAddOnMetadata = isfn(GetAddOnMetadata) or isfn(C_AddOns and C_AddOns.GetAddOnMetadata)
    GW.Caps = c
    return c
end

function Compat.After(seconds, fn)
    if not isfn(fn) then return end
    local rawFn = fn
    fn = function()
        local okT, errT = _rawpcall(rawFn)
        if not okT and GW.NoteError then _rawpcall(GW.NoteError, "timer", errT) end
    end
    seconds = Compat.Num(seconds) or 0
    if Compat.HasNS("C_Timer", "After") then
        local ok = Compat.PCallNS("C_Timer", "After", seconds, fn)
        if ok then return end
    end
    -- Fallback: a one-shot frame OnUpdate timer.
    local f = CreateFrame and CreateFrame("Frame") or nil
    if not f then return end
    local acc = 0
    Compat.GuardedOnUpdate(f, function(self, elapsed)
        acc = acc + (Compat.Num(elapsed) or 0)
        if acc >= seconds then
            self:SetScript("OnUpdate", nil)
            fn()
        end
    end)
end

------------------------------------------------------------------------
-- Guild identity and MOTD
------------------------------------------------------------------------

function Compat.IsInGuild()
    if isfn(IsInGuild) then
        local ok, v = pcall(IsInGuild)
        if ok then return v and true or false end
    end
    -- Fall back: a guild name means we are in a guild.
    local name = Compat.GetGuildName()
    return name ~= nil and name ~= ""
end


function Compat.IsGuildLeader()
    if not Compat.IsInGuild() then return false end
    if isfn(IsGuildLeader) then
        local ok, v = pcall(IsGuildLeader)
        if ok and v then return true end
    end
    if Compat.HasNS("C_GuildInfo", "IsGuildLeader") then
        local ok, v = Compat.PCallNS("C_GuildInfo", "IsGuildLeader")
        if ok and v then return true end
    end
    -- Classic: the guild master is rank index 0. Confirmed by being
    -- in a guild, so a missing GetGuildInfo is simply "not leader".
    if isfn(GetGuildInfo) then
        local ok, _name, _rank, rankIndex = pcall(GetGuildInfo, "player")
        if ok and type(rankIndex) == "number" and rankIndex == 0 then
            return true
        end
    end
    return false
end

-- Officer-chat listen or speak. Never calls GuildControlSetRank
-- (that would mutate the guild-control panel).
function Compat.CanOfficerChat()
    if not Compat.IsInGuild() then return false end
    if isfn(CanSpeakInOfficerChat) then
        local ok, v = pcall(CanSpeakInOfficerChat)
        if ok and v then return true end
    end
    if isfn(CanListenInOfficerChat) then
        local ok, v = pcall(CanListenInOfficerChat)
        if ok and v then return true end
    end
    local nsMethods = { "IsOfficer", "CanOfficerChat", "CanSpeakInOfficerChat", "CanListenInOfficerChat" }
    local i
    for i = 1, #nsMethods do
        if Compat.HasNS("C_GuildInfo", nsMethods[i]) then
            local ok, v = Compat.PCallNS("C_GuildInfo", nsMethods[i])
            if ok and v then return true end
        end
    end
    -- Rank flags, only if the API takes a rank index (no UI side effect).
    local rankIndex
    if isfn(GetGuildInfo) then
        local ok, _n, _r, ri = pcall(GetGuildInfo, "player")
        if ok then rankIndex = ri end
    end
    if rankIndex ~= nil and Compat.HasNS("C_GuildInfo", "GuildControlGetRankFlags") then
        local ns = _G.C_GuildInfo
        if ns and isfn(ns.GuildControlGetRankFlags) then
            local ok, a, b, c, d, e, f = pcall(ns.GuildControlGetRankFlags, rankIndex)
            if ok then
                if type(a) == "table" then
                    if Compat.SafeBool(a[3]) or Compat.SafeBool(a[4]) or Compat.SafeBool(a.officerChatListen) or Compat.SafeBool(a.officerChatSpeak) then
                        return true
                    end
                elseif c or d then
                    -- classic positional: 1 listen guild, 2 speak guild,
                    -- 3 listen officer, 4 speak officer.
                    return true
                end
            end
        end
    end
    return false
end

function Compat.RankIsOfficer(rankIndex)
    -- Safe: only APIs that take a rank index. Never GuildControlSetRank.
    rankIndex = Compat.Num(rankIndex)
    if rankIndex == nil then return false end
    if rankIndex == 0 then return true end
    local function officerFromFlags(ok, a, b, c, d)
        if not ok then return false end
        if type(a) == "table" then
            if Compat.SafeBool(a[3]) or Compat.SafeBool(a[4]) or Compat.SafeBool(a.officerChatListen) or Compat.SafeBool(a.officerChatSpeak)
                or a.viewOfficerNote or a.editOfficerNote then
                return true
            end
            return false
        end
        -- Classic positional: 1 listen guild, 2 speak guild,
        -- 3 listen officer, 4 speak officer.
        if c or d then return true end
        return false
    end
    if Compat.HasNS("C_GuildInfo", "GuildControlGetRankFlags") then
        local ns = _G.C_GuildInfo
        if ns and isfn(ns.GuildControlGetRankFlags) then
            local ok, a, b, c, d = pcall(ns.GuildControlGetRankFlags, rankIndex)
            if officerFromFlags(ok, a, b, c, d) then return true end
        end
    end
    return false
end

function Compat.GetGuildName()
    if isfn(GetGuildInfo) then
        local ok, name = pcall(GetGuildInfo, "player")
        if ok then
            name = Compat.Plain(name)
            if type(name) == "string" and name ~= "" then return name end
        end
    end
    if Compat.HasNS("C_GuildInfo", "GetGuildInfo") then
        local a = Compat.CallNS("C_GuildInfo", "GetGuildInfo")
        if istable(a) then
            local n = Compat.Plain(a.guildName)
            if type(n) == "string" and n ~= "" then return n end
        else
            a = Compat.Plain(a)
            if type(a) == "string" and a ~= "" then return a end
        end
    end
    return nil
end

function Compat.GetPlayerGuildInfo()
    -- name, rankName, rankIndex, realm (when the client supplies it)
    if isfn(GetGuildInfo) then
        local ok, name, rankName, rankIndex, realm = pcall(GetGuildInfo, "player")
        if ok then
            name = Compat.Plain(name)
            if type(name) == "string" and name ~= "" then
                return {
                    name = name,
                    rankName = Compat.Plain(rankName),
                    rankIndex = Compat.Num(rankIndex),
                    realm = Compat.Plain(realm),
                }
            end
        end
    end
    local name = Compat.GetGuildName()
    if name then return { name = name } end
    return nil
end

function Compat.GetRealmName()
    local r = Compat.CallNamed("GetNormalizedRealmName") or Compat.CallNamed("GetRealmName")
    r = Compat.Plain(r)
    if type(r) == "string" and r ~= "" then return r end
    return nil
end

function Compat.GetPlayerName()
    local n = Compat.CallNamed("UnitName", "player")
    n = Compat.Plain(n)
    if type(n) == "string" and n ~= "" then return n end
    return nil
end

function Compat.GetPlayerGUID()
    if isfn(UnitGUID) then
        local ok, g = pcall(UnitGUID, "player")
        if ok then return Compat.Plain(g) end
    end
    return nil
end

local function firstString(...)
    local n = select("#", ...)
    local i
    for i = 1, n do
        local v = select(i, ...)
        if type(v) == "string" then return v end
    end
    return nil
end

function Compat.GetMOTD()
    local v
    v = Compat.CallNS("C_GuildInfo", "GetMOTD")
    if type(v) ~= "string" then v = Compat.CallNS("C_GuildInfo", "GetGuildMOTD") end
    if type(v) ~= "string" then v = Compat.CallNS("C_GuildInfo", "GetGuildRosterMOTD") end
    if type(v) ~= "string" then v = Compat.CallNamed("GetGuildRosterMOTD") end
    if type(v) ~= "string" then v = Compat.CallNamed("GetGuildMOTD") end
    v = Compat.Plain(v)
    if type(v) == "string" then return v end
    return ""
end

function Compat.SetMOTD(text)
    if not Compat.Can("editMOTD") then return false, "denied" end
    text = tostring(text or "")
    local tries = {
        function() return Compat.PCallNS("C_GuildInfo", "SetMOTD", text) end,
        function() return Compat.PCallNS("C_GuildInfo", "SetGuildMOTD", text) end,
        function() return Compat.PCallNS("C_GuildInfo", "SetGuildRosterMOTD", text) end,
        function() return Compat.PCall(_G.GuildSetMOTD, text) end,
        function() return Compat.PCall(_G.SetGuildMOTD, text) end,
    }
    local i
    for i = 1, #tries do
        local ok = tries[i]()
        if ok then return true end
    end
    return false, "unavailable"
end

------------------------------------------------------------------------
-- Permissions. Never trust a self-reported "I am officer" field.
------------------------------------------------------------------------

local CAN_MAP = {
    editMOTD        = { "CanEditMOTD",        "C_GuildInfo", "CanEditMOTD" },
    guildInvite     = { "CanGuildInvite",     "C_GuildInfo", "CanGuildInvite" },
    editPublicNote  = { "CanEditPublicNote",  "C_GuildInfo", "CanEditPublicNote" },
    editOfficerNote = { "CanEditOfficerNote", "C_GuildInfo", "CanEditOfficerNote" },
    viewOfficerNote = { "CanViewOfficerNote", "C_GuildInfo", "CanViewOfficerNote" },
    promote         = { "CanGuildPromote",    "C_GuildInfo", "CanGuildPromote" },
    demote          = { "CanGuildDemote",     "C_GuildInfo", "CanGuildDemote" },
    remove          = { "CanGuildRemove",     "C_GuildInfo", "CanGuildRemove" },
    editGuildInfo   = { "CanEditGuildInfo",   "C_GuildInfo", "CanEditGuildInfo" },
}

function Compat.Can(what)
    local map = CAN_MAP[what]
    if not map then return false end
    local globalName, ns, method = map[1], map[2], map[3]
    if isfn(_G[globalName]) then
        local ok, v = pcall(_G[globalName])
        if ok then return v and true or false end
    end
    if ns and method and Compat.HasNS(ns, method) then
        local ok, v = Compat.PCallNS(ns, method)
        if ok then return v and true or false end
    end
    return false
end

function Compat.PermissionSnapshot()
    return {
        editMOTD        = Compat.Can("editMOTD"),
        guildInvite     = Compat.Can("guildInvite"),
        editPublicNote  = Compat.Can("editPublicNote"),
        editOfficerNote = Compat.Can("editOfficerNote"),
        viewOfficerNote = Compat.Can("viewOfficerNote"),
        promote         = Compat.Can("promote"),
        demote          = Compat.Can("demote"),
        remove          = Compat.Can("remove"),
        editGuildInfo   = Compat.Can("editGuildInfo"),
        isGuildLeader   = Compat.IsGuildLeader and Compat.IsGuildLeader() or false,
        officerChat     = Compat.CanOfficerChat and Compat.CanOfficerChat() or false,
    }
end

------------------------------------------------------------------------
-- Roster
------------------------------------------------------------------------

local lastRosterAt = 0
function Compat.RequestRoster()
    -- GuildRoster() is a server request. Calling it in a tight loop
    -- (or on every GUILD_ROSTER_UPDATE) just floods the client.
    local t = 0
    if isfn(GetTime) then
        local ok, v = pcall(GetTime)
        if ok and type(v) == "number" then t = v end
    end
    if lastRosterAt > 0 and t > lastRosterAt and (t - lastRosterAt) < 1.5 then
        return true, "throttled"
    end
    lastRosterAt = t
    if Compat.HasNS("C_GuildInfo", "GuildRoster") then
        local ok = Compat.PCallNS("C_GuildInfo", "GuildRoster")
        if ok then return true end
    end
    if isfn(GuildRoster) then
        local ok = pcall(GuildRoster)
        if ok then return true end
    end
    return false
end

-- Showing offline members can change the default guild UI's filter.
-- We remember the previous value and restore it when asked.
local savedShowOffline = nil

function Compat.EnsureOfflineVisible()
    if not isfn(GetGuildRosterShowOffline) or not isfn(SetGuildRosterShowOffline) then
        return false
    end
    local ok, current = pcall(GetGuildRosterShowOffline)
    if not ok then return false end
    if savedShowOffline == nil then savedShowOffline = current and true or false end
    if not current then
        pcall(SetGuildRosterShowOffline, true)
    end
    return true
end

function Compat.RestoreOfflineFilter()
    if savedShowOffline == nil then return end
    if isfn(SetGuildRosterShowOffline) then
        pcall(SetGuildRosterShowOffline, savedShowOffline)
    end
    savedShowOffline = nil
end

function Compat.GetNumMembers()
    if isfn(GetNumGuildMembers) then
        local ok, total, online, onlineAndMobile = pcall(GetNumGuildMembers)
        if ok then
            return Compat.Num(total) or 0, Compat.Num(online), Compat.Num(onlineAndMobile)
        end
    end
    if Compat.HasNS("C_GuildInfo", "GetNumGuildMembers") then
        local ok, total, online, onlineAndMobile = Compat.PCallNS("C_GuildInfo", "GetNumGuildMembers")
        if ok then
            return Compat.Num(total) or 0, Compat.Num(online), Compat.Num(onlineAndMobile)
        end
    end
    return 0, nil, nil
end

function Compat.SplitQualifiedName(qualified)
    qualified = Compat.Plain(qualified)
    if type(qualified) ~= "string" or qualified == "" then
        return nil, nil, nil
    end
    local dash = qualified:find("-", 1, true)
    if dash then
        local short = qualified:sub(1, dash - 1)
        local realm = qualified:sub(dash + 1)
        return qualified, short, realm
    end
    return qualified, qualified, nil
end

function Compat.GetMember(index)
    index = Compat.Num(index)
    if not index or index < 1 then return nil end
    if not isfn(GetGuildRosterInfo) then return nil end
    local ok, name, rank, rankIndex, level, class, zone, note, officernote,
        online, status, classFileName, achievementPoints, achievementRank,
        isMobile, canSoR, repStanding, guid = pcall(GetGuildRosterInfo, index)
    if not ok then return nil end
    -- Plain before any == / find: a secret name throws on those.
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return nil end
    local qualified, short, realm = Compat.SplitQualifiedName(name)
    local years, months, days, hours
    if isfn(GetGuildRosterLastOnline) then
        local lok, y, m, d, h = pcall(GetGuildRosterLastOnline, index)
        if lok then years, months, days, hours = y, m, d, h end
    end
    return {
        index           = index,
        name            = qualified,
        shortName       = short,
        realm           = realm,
        guid            = Compat.Plain(guid),
        rank            = Compat.Plain(rank),
        rankIndex       = Compat.Num(rankIndex),
        level           = Compat.Num(level),
        class           = Compat.Plain(class),
        classFile       = Compat.Plain(classFileName),
        zone            = Compat.Plain(zone),
        publicNote      = Compat.Plain(note) or "",
        officerNote     = Compat.Plain(officernote) or "",
        online          = Compat.SafeBool(online),
        status          = status,
        isMobile        = Compat.SafeBool(isMobile),
        lastOnlineYears = years,
        lastOnlineMonths = months,
        lastOnlineDays  = days,
        lastOnlineHours = hours,
    }
end

function Compat.SetPublicNote(index, text, allowOwn)
    -- Officers may edit any public note. A member may usually edit their
    -- own; we try when allowOwn is set and let the client refuse.
    if not Compat.Can("editPublicNote") and not allowOwn then
        return false, "denied"
    end
    text = tostring(text or "")
    if isfn(GuildRosterSetPublicNote) then
        local ok = pcall(GuildRosterSetPublicNote, index, text)
        if ok then return true end
    end
    if Compat.HasNS("C_GuildInfo", "SetPublicNote") then
        local ok = Compat.PCallNS("C_GuildInfo", "SetPublicNote", index, text)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.SetOfficerNote(index, text)
    if not Compat.Can("editOfficerNote") then return false, "denied" end
    text = tostring(text or "")
    if isfn(GuildRosterSetOfficerNote) then
        local ok = pcall(GuildRosterSetOfficerNote, index, text)
        if ok then return true end
    end
    if Compat.HasNS("C_GuildInfo", "SetOfficerNote") then
        local ok = Compat.PCallNS("C_GuildInfo", "SetOfficerNote", index, text)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.GuildInvite(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false, "badname" end
    if not Compat.Can("guildInvite") then return false, "denied" end
    if Compat.HasNS("C_GuildInfo", "InviteByName") then
        local ok = Compat.PCallNS("C_GuildInfo", "InviteByName", name)
        if ok then return true end
    end
    if isfn(GuildInvite) then
        local ok = pcall(GuildInvite, name)
        if ok then return true end
    end
    if isfn(GuildInviteByName) then
        local ok = pcall(GuildInviteByName, name)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.Promote(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false, "badname" end
    if not Compat.Can("promote") then return false, "denied" end
    if Compat.HasNS("C_GuildInfo", "Promote") then
        local ok = Compat.PCallNS("C_GuildInfo", "Promote", name)
        if ok then return true end
    end
    if isfn(GuildPromote) then
        local ok = pcall(GuildPromote, name)
        if ok then return true end
    end
    if isfn(GuildPromoteByName) then
        local ok = pcall(GuildPromoteByName, name)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.Demote(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false, "badname" end
    if not Compat.Can("demote") then return false, "denied" end
    if Compat.HasNS("C_GuildInfo", "Demote") then
        local ok = Compat.PCallNS("C_GuildInfo", "Demote", name)
        if ok then return true end
    end
    if isfn(GuildDemote) then
        local ok = pcall(GuildDemote, name)
        if ok then return true end
    end
    if isfn(GuildDemoteByName) then
        local ok = pcall(GuildDemoteByName, name)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.RemoveFromGuild(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false, "badname" end
    if not Compat.Can("remove") then return false, "denied" end
    if Compat.HasNS("C_GuildInfo", "RemoveFromGuild") then
        local ok = Compat.PCallNS("C_GuildInfo", "RemoveFromGuild", name)
        if ok then return true end
    end
    if isfn(GuildUninvite) then
        local ok = pcall(GuildUninvite, name)
        if ok then return true end
    end
    if isfn(GuildUninviteByName) then
        local ok = pcall(GuildUninviteByName, name)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.LeaveGuild()
    if not Compat.IsInGuild() then return false, "no-guild" end
    if Compat.HasNS("C_GuildInfo", "LeaveGuild") then
        local ok = Compat.PCallNS("C_GuildInfo", "LeaveGuild")
        if ok then return true end
    end
    if isfn(LeaveGuild) then
        local ok = pcall(LeaveGuild)
        if ok then return true end
    end
    return false, "unavailable"
end

function Compat.GetGuildInfoText()
    local function take(ok, a, b)
        if not ok then return nil end
        a = Compat.Plain(a)
        b = Compat.Plain(b)
        if type(a) == "string" and a ~= "" then return a end
        if type(b) == "string" and b ~= "" then return b end
        if type(a) == "string" then return a end
        return nil
    end
    if isfn(GetGuildInfoText) then
        local got = take(pcall(GetGuildInfoText))
        if got ~= nil then return got end
    end
    if Compat.HasNS("C_GuildInfo", "GetGuildInfoText") then
        local ok, v = Compat.PCallNS("C_GuildInfo", "GetGuildInfoText")
        local got = take(ok, v)
        if got ~= nil then return got end
    end
    if Compat.HasNS("C_GuildInfo", "GetGuildInfo") then
        local ok, v = Compat.PCallNS("C_GuildInfo", "GetGuildInfo")
        if ok and type(v) == "string" then
            v = Compat.Plain(v)
            if type(v) == "string" then return v end
        end
        if ok and type(v) == "table" then
            local info = Compat.Plain(v.info)
            if type(info) == "string" then return info end
        end
    end
    return nil, "unavailable"
end

function Compat.RequestGuildInfo()
    -- Ask the client to cache guild-info text. Never opens the native
    -- Guild Info window (that is GuildInfo()).
    if isfn(QueryGuildInfo) then
        pcall(QueryGuildInfo)
        return true
    end
    if Compat.HasNS("C_GuildInfo", "QueryGuildInfo") then
        Compat.PCallNS("C_GuildInfo", "QueryGuildInfo")
        return true
    end
    return false
end

function Compat.SetGuildInfoText(text)
    if not Compat.Can("editGuildInfo") then return false, "denied" end
    text = tostring(text or "")
    if isfn(SetGuildInfoText) then
        local ok = pcall(SetGuildInfoText, text)
        if ok then return true end
    end
    if Compat.HasNS("C_GuildInfo", "SetGuildInfoText") then
        local ok = Compat.PCallNS("C_GuildInfo", "SetGuildInfoText", text)
        if ok then return true end
    end
    return false, "unavailable"
end

local function tryLoadAddOn(name)
    if not name then return false end
    if _G.C_AddOns and isfn(_G.C_AddOns.LoadAddOn) then
        local ok, loaded = pcall(_G.C_AddOns.LoadAddOn, name)
        if ok and loaded then return true end
    end
    if isfn(_G.LoadAddOn) then
        local ok, loaded = pcall(_G.LoadAddOn, name)
        if ok and loaded then return true end
    end
    return false
end

local function addOnPresent(name)
    -- True if the client lists this addon at all (even if LoD and unloaded).
    if _G.C_AddOns and isfn(_G.C_AddOns.GetAddOnInfo) then
        local ok, a = pcall(_G.C_AddOns.GetAddOnInfo, name)
        if ok and a and a ~= "" then return true end
    end
    if isfn(_G.GetAddOnInfo) then
        local ok, a = pcall(_G.GetAddOnInfo, name)
        if ok and a and a ~= "" then return true end
    end
    if isfn(_G.IsAddOnLoaded) then
        local ok, loaded = pcall(_G.IsAddOnLoaded, name)
        if ok and loaded then return true end
    end
    return false
end

-- 0.1.0-alpha.33 welcome tour: read-only state of another addon.
-- "loaded"    — running now.
-- "installed" — listed by the client but not running (turned off,
--               load-on-demand, or out of date).
-- "missing"   — not installed.
-- Never loads anything. Secret results are treated as unknown.
function Compat.AddOnState(name)
    if type(name) ~= "string" or name == "" then return "missing" end
    local function call(fn, ...)
        if not isfn(fn) then return false end
        local ok, a, b, c, d, e = pcall(fn, ...)
        if not ok then return false end
        return true, Compat.Plain(a), Compat.Plain(b), Compat.Plain(c), Compat.Plain(d), Compat.Plain(e)
    end
    local C = _G.C_AddOns
    local ok, loaded = call(C and C.IsAddOnLoaded, name)
    if ok and loaded == true then return "loaded" end
    ok, loaded = call(_G.IsAddOnLoaded, name)
    if ok and loaded == true then return "loaded" end
    local okI, n, _, _, _, reason = call(C and C.GetAddOnInfo, name)
    if not okI then okI, n, _, _, _, reason = call(_G.GetAddOnInfo, name) end
    if okI and type(n) == "string" and n ~= "" and reason ~= "MISSING" then
        return "installed"
    end
    return "missing"
end

-- "missing"  — this realm / client has no guild bank (no frame, no API,
--              no Blizzard_GuildBankUI addon).
-- "available"— the API or frame exists; opening still typically requires
--              standing at a guild vault.
function Compat.ProbeGuildBank()
    if _G.GuildBankFrame or isfn(_G.ToggleGuildBank) or isfn(_G.ToggleGuildBankFrame)
        or istable(_G.C_GuildBank) then
        return "available"
    end
    if addOnPresent("Blizzard_GuildBankUI") then
        tryLoadAddOn("Blizzard_GuildBankUI")
        if _G.GuildBankFrame or isfn(_G.ToggleGuildBank) or isfn(_G.ToggleGuildBankFrame) then
            return "available"
        end
        -- The addon is listed; treat as present (needs a vault).
        return "available"
    end
    -- One LoD attempt, in case GetAddOnInfo is missing on this client.
    tryLoadAddOn("Blizzard_GuildBankUI")
    if _G.GuildBankFrame or isfn(_G.ToggleGuildBank) or isfn(_G.ToggleGuildBankFrame)
        or istable(_G.C_GuildBank) then
        return "available"
    end
    return "missing"
end

function Compat.ProbeCalendar()
    if _G.CalendarFrame or isfn(_G.ToggleCalendar) or isfn(_G.ToggleGuildCalendar)
        or isfn(_G.GameTimeFrame_OnClick) or istable(_G.C_Calendar) then
        return "available"
    end
    if addOnPresent("Blizzard_Calendar") then
        tryLoadAddOn("Blizzard_Calendar")
        if _G.CalendarFrame or isfn(_G.ToggleCalendar) then
            return "available"
        end
        return "available"
    end
    tryLoadAddOn("Blizzard_Calendar")
    if _G.CalendarFrame or isfn(_G.ToggleCalendar) or isfn(_G.ToggleGuildCalendar)
        or istable(_G.C_Calendar) then
        return "available"
    end
    return "missing"
end

function Compat.OpenGuildBank()
    -- Native window, not a reimplementation. Queued in combat.
    -- Returns: true, path  |  false, "combat"|"missing"|"vault"
    if Compat.InCombat() then
        return false, "combat"
    end
    local probe = Compat.ProbeGuildBank()
    if probe == "missing" then
        return false, "missing"
    end
    local function try(fn, ...)
        if not isfn(fn) then return false end
        return pcall(fn, ...) and true or false
    end
    if try(_G.ToggleGuildBank) then return true, "ToggleGuildBank" end
    if try(_G.ToggleGuildBankFrame) then return true, "ToggleGuildBankFrame" end
    if _G.GuildBankFrame and isfn(ShowUIPanel) and try(ShowUIPanel, _G.GuildBankFrame) then
        return true, "ShowUIPanel(GuildBankFrame)"
    end
    -- The API exists on this client but the window did not open: the
    -- player almost certainly needs to visit a guild vault.
    return false, "vault"
end

function Compat.OpenGuildCalendar()
    if Compat.InCombat() then return false, "combat" end
    local probe = Compat.ProbeCalendar()
    if probe == "missing" then
        return false, "missing"
    end
    local function try(fn, ...)
        if not isfn(fn) then return false end
        return pcall(fn, ...) and true or false
    end
    if try(_G.ToggleCalendar) then return true, "ToggleCalendar" end
    if try(_G.ToggleGuildCalendar) then return true, "ToggleGuildCalendar" end
    if isfn(_G.GameTimeFrame_OnClick) and try(_G.GameTimeFrame_OnClick, _G.GameTimeFrame) then
        return true, "GameTimeFrame_OnClick"
    end
    if _G.CalendarFrame and isfn(ShowUIPanel) and try(ShowUIPanel, _G.CalendarFrame) then
        return true, "ShowUIPanel(CalendarFrame)"
    end
    return false, "unavailable"
end

function Compat.GetRankName(rankIndex)
    if isfn(GuildControlGetRankName) and rankIndex ~= nil then
        -- Some clients use 1-based ranks, some 0-based. Try the given
        -- index first, then index+1.
        local ok, name = pcall(GuildControlGetRankName, rankIndex)
        if ok then
            name = Compat.Plain(name)
            if type(name) == "string" and name ~= "" then return name end
        end
        ok, name = pcall(GuildControlGetRankName, rankIndex + 1)
        if ok then
            name = Compat.Plain(name)
            if type(name) == "string" and name ~= "" then return name end
        end
    end
    return nil
end

function Compat.GetNumRanks()
    if isfn(GuildControlGetNumRanks) then
        local ok, n = pcall(GuildControlGetNumRanks)
        if ok then return Compat.Num(n) end
    end
    return nil
end

------------------------------------------------------------------------
-- Original guild UI, whispers, invites, inspect
------------------------------------------------------------------------

------------------------------------------------------------------------
-- Native guild UI is never opened (0.1.0-alpha.17). Guild Gate fully
-- replaces it. A leftover bypass helper still exists so older callers
-- do not error, but hooks ignore it and the native window is hidden.
------------------------------------------------------------------------

local nativeBypass = false

function Compat.IsNativeBypass()
    -- Always false: there is no path that is allowed to show the
    -- game's own guild window.
    return false
end

function Compat.WithNativeBypass(fn)
    -- The flag is no longer honoured. The function still runs `fn`
    -- so a leftover caller does not break, but hooks will hide any
    -- native guild frame that `fn` shows.
    local ok, a, b, c, d = pcall(fn)
    if not ok then
        if GW.NoteError then GW.NoteError("native-bypass", a) end
        return false, a
    end
    return true, a, b, c, d
end

function Compat.FriendsGuildTabIndex()
    if type(_G.FRIEND_TAB_GUILD) == "number" then return _G.FRIEND_TAB_GUILD end
    if type(_G.FRIENDS_FRAME_TAB_GUILD) == "number" then return _G.FRIENDS_FRAME_TAB_GUILD end
    return 3
end

function Compat.IsFriendsGuildTab(tabArg)
    -- Only intercept the Friends window when we know the guild tab is
    -- the one being shown. If we cannot tell, do not steal Friends or Who.
    local guildTab = Compat.FriendsGuildTabIndex()
    local tab = tabArg
    if tab == nil then
        local ff = _G.FriendsFrame
        if type(ff) == "table" then
            tab = ff.selectedTab or ff.selectedIndex
            if tab == nil and isfn(_G.PanelTemplates_GetSelectedTab) then
                local ok, v = pcall(_G.PanelTemplates_GetSelectedTab, ff)
                if ok then tab = v end
            end
        end
    end
    if tab == nil then return false end
    return Compat.Num(tab) == Compat.Num(guildTab)
end

-- Identify an explicit non-guild tab for compatibility with older callers.
function Compat.IsFriendsNonGuildTab(tabArg)
    local guildTab = Compat.FriendsGuildTabIndex()
    local tab = tabArg
    if tab == nil then
        return false
    end
    local t = Compat.Num(tab)
    if t == nil then return false end
    if t == Compat.Num(guildTab) then return false end
    local nonGuild = { [1] = true, [2] = true, [4] = true, [5] = true }
    nonGuild[Compat.Num(guildTab) or 3] = nil
    local names = {
        "FRIEND_TAB_FRIENDS", "FRIEND_TAB_WHO", "FRIEND_TAB_RAID",
        "FRIEND_TAB_IGNORE", "FRIENDS_FRAME_TAB_FRIENDS", "FRIENDS_FRAME_TAB_WHO",
        "FRIENDS_FRAME_TAB_RAID", "FRIENDS_FRAME_TAB_IGNORE",
    }
    local i
    for i = 1, #names do
        local v = _G[names[i]]
        if type(v) == "number" and v ~= Compat.Num(guildTab) then
            nonGuild[v] = true
        end
    end
    return nonGuild[t] and true or false
end

local function frameIsShown(name)
    local f = _G[name]
    if type(f) ~= "table" or not f.IsShown then return false end
    local ok, shown = pcall(f.IsShown, f)
    return ok and shown and true or false
end

local function showFrame(name)
    local f = _G[name]
    if type(f) ~= "table" then return false end
    if isfn(ShowUIPanel) then
        local ok = pcall(ShowUIPanel, f)
        if ok and (not f.IsShown or frameIsShown(name)) then return true end
    end
    if f.Show then
        local ok = pcall(f.Show, f)
        if ok then return true end
    end
    return false
end

function Compat.HideNativeGuildFrames(kind)
    -- HideUIPanel and :Hide are combat-restricted on protected frames.
    -- We never call them during lockdown; the queue flushes after combat.
    if Compat.InCombat() then return false end
    local function hide(name, onlyIfGuildTab)
        local f = _G[name]
        if type(f) ~= "table" then return end
        if onlyIfGuildTab and not Compat.IsFriendsGuildTab() then return end
        if isfn(HideUIPanel) then pcall(HideUIPanel, f) end
        if f.IsShown and f.Hide then
            local ok, shown = pcall(f.IsShown, f)
            if ok and shown then pcall(f.Hide, f) end
        elseif f.Hide then
            pcall(f.Hide, f)
        end
    end
    if kind == "friends" then
        hide("FriendsFrame", true)
    elseif kind == "friends-all" then
        -- A taken-over social toggle (J / TOGGLESOCIAL / Socials micro):
        -- always hide the native social / guild windows.
        hide("FriendsFrame", false)
        hide("CommunitiesFrame", false)
        hide("GuildFrame", false)
        hide("GuildRosterFrame", false)
        hide("LookingForGuildFrame", false)
    elseif kind == "communities" then
        hide("CommunitiesFrame")
    elseif kind == "guild" then
        hide("GuildFrame")
        hide("CommunitiesFrame")
    else
        hide("GuildFrame")
        hide("CommunitiesFrame")
        hide("FriendsFrame", true)
    end
    return true
end

-- Combat queue: nothing we own opens or closes during lockdown.
-- J, the micro-menu, /gg, the close button, and a native guild frame
-- that tried to show all wait until PLAYER_REGEN_ENABLED. After combat
-- we open (or close) Guild Gate and hide the native guild window.
-- The native window is never the thing that opens.
local queued = nil
local queuedAnnounced = false
-- Set when a native guild frame's OnShow fires during combat (we
-- cannot Hide then). FlushQueuedUI hides it and opens Guild Gate.
local pendingCombatNative = false

function Compat.PeekQueue()
    if queued then return queued end
    if pendingCombatNative then
        return { gw = true, hideNative = true }
    end
    return nil
end

function Compat.HasQueuedUI()
    if pendingCombatNative then return true end
    return queued ~= nil and queued.gw ~= nil
end

function Compat.QueueUI(kind)
    if type(kind) ~= "string" then return false end
    -- "original" used to mean "open the native window after combat."
    -- That path is gone; treat it as opening Guild Gate.
    if kind == "original" then kind = "show" end
    queued = queued or { gw = nil, hideNative = false }
    if kind == "show" then
        queued.gw = true
        queued.hideNative = true
    elseif kind == "hide" then
        queued.gw = false
    elseif kind == "toggle" then
        local shown = false
        if GW.Shell and GW.Shell.IsShown then
            shown = GW.Shell.IsShown() and true or false
        end
        if queued.gw == nil then
            queued.gw = not shown
        else
            queued.gw = not queued.gw
        end
        queued.hideNative = true
    else
        return false
    end
    if not queuedAnnounced and GW.Print and GW.L then
        queuedAnnounced = true
        local L = GW.L
        if queued.gw == false then
            GW.Print(L.STATUS_QUEUED_CLOSE or L.STATUS_COMBAT)
        else
            GW.Print(L.STATUS_QUEUED_OPEN or L.STATUS_COMBAT)
        end
    end
    return "queued"
end

function Compat.FlushQueuedUI()
    if Compat.InCombat() then return false end
    -- Override bindings are protected; apply any that were deferred.
    if Compat.RefreshGuildKeyOverride then
        Compat.RefreshGuildKeyOverride()
    end
    local q = queued
    queued = nil
    queuedAnnounced = false
    local pending = pendingCombatNative
    pendingCombatNative = false
    -- Always hide native guild frames when we can: replacement is
    -- always on, and a frame shown during combat is still up.
    Compat.HideNativeGuildFrames()
    if q then
        if q.gw == true then
            if GW.Shell and GW.Shell.ShowNow then GW.Shell.ShowNow() end
        elseif q.gw == false then
            if GW.Shell and GW.Shell.HideNow then GW.Shell.HideNow() end
        elseif pending then
            if GW.Shell and GW.Shell.ShowNow then GW.Shell.ShowNow() end
        end
    elseif pending then
        if GW.Shell and GW.Shell.ShowNow then GW.Shell.ShowNow() end
    end
    return true
end

function Compat.OpenOriginalGuildUI()
    -- Retired in 0.1.0-alpha.17. The name is kept so leftover callers
    -- (an old slash, a leftover button) open Guild Gate instead of
    -- the native window, which must never appear.
    if Compat.InCombat() then
        return Compat.QueueUI("show"), "queued"
    end
    Compat.HideNativeGuildFrames()
    if GW.Shell and GW.Shell.ShowNow then
        GW.Shell.ShowNow()
    elseif GW.Shell and GW.Shell.Show then
        GW.Shell.Show()
    end
    return true, "guild-gate"
end

function Compat.OpenGuildChat()
    if isfn(ChatFrame_OpenChat) then
        local ok = pcall(ChatFrame_OpenChat, "/g ")
        if ok then return true end
    end
    -- Some clients expose ChatFrame1EditBox.
    local box = _G.ChatFrame1EditBox or (_G.DEFAULT_CHAT_FRAME and _G.DEFAULT_CHAT_FRAME.editBox)
    if box and isfn(box.SetText) and isfn(box.Show) then
        local ok = pcall(function()
            box:Show()
            if box.SetFocus then box:SetFocus() end
            box:SetText("/g ")
            if box.SetCursorPosition and isfn(strlen) then
                box:SetCursorPosition(strlen("/g "))
            end
        end)
        if ok then return true end
    end
    return false
end

-- 0.1.0-alpha.41: put ready-made text in the chat box. Nothing is
-- sent; the player reads it and presses Enter.
function Compat.OpenChatWith(text)
    text = Compat.Plain(text)
    if type(text) ~= "string" or text == "" then return false end
    if isfn(ChatFrame_OpenChat) then
        local ok = pcall(ChatFrame_OpenChat, text)
        if ok then return true end
    end
    local box = _G.ChatFrame1EditBox or (_G.DEFAULT_CHAT_FRAME and _G.DEFAULT_CHAT_FRAME.editBox)
    if box and isfn(box.SetText) and isfn(box.Show) then
        local ok = pcall(function()
            box:Show()
            if box.SetFocus then box:SetFocus() end
            box:SetText(text)
        end)
        if ok then return true end
    end
    return false
end

function Compat.OpenWhisper(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false end
    if isfn(ChatFrame_SendTell) then
        local ok = pcall(ChatFrame_SendTell, name)
        if ok then return true end
    end
    if isfn(ChatFrame_OpenChat) then
        local ok = pcall(ChatFrame_OpenChat, "/w " .. name .. " ")
        if ok then return true end
    end
    return false
end

function Compat.InviteToGroup(name)
    name = Compat.Plain(name)
    if type(name) ~= "string" or name == "" then return false, "badname" end
    if Compat.InCombat() then
        -- InviteUnit is often allowed in combat; we still try, and only
        -- report combat if every attempt fails and we are in combat.
    end
    -- These return nothing when they send; an explicit false means the
    -- game refused, which is reported (never retried another way).
    if Compat.HasNS("C_PartyInfo", "InviteUnit") then
        local ok, rv = Compat.PCallNS("C_PartyInfo", "InviteUnit", name)
        if ok then
            if Compat.Plain(rv) == false then return false, "refused" end
            return true
        end
    end
    if isfn(InviteUnit) then
        local ok, rv = pcall(InviteUnit, name)
        if ok then
            if Compat.Plain(rv) == false then return false, "refused" end
            return true
        end
    end
    if isfn(InviteToGroup) then
        local ok, rv = pcall(InviteToGroup, name)
        if ok then
            if Compat.Plain(rv) == false then return false, "refused" end
            return true
        end
    end
    if Compat.InCombat() then return false, "combat" end
    return false, "unavailable"
end

function Compat.CanInspectUnit(unit)
    unit = unit or "target"
    if not isfn(InspectUnit) then return false end
    if Compat.InCombat() then return false, "combat" end
    if isfn(UnitExists) then
        local ok, exists = pcall(UnitExists, unit)
        if not ok or not exists then return false, "notarget" end
    end
    if isfn(CheckInteractDistance) then
        local ok, near = pcall(CheckInteractDistance, unit, 1)
        if ok and near == false then return false, "range" end
    end
    if isfn(CanInspect) then
        local ok, can = pcall(CanInspect, unit)
        if ok and not can then return false, "denied" end
    end
    return true
end

function Compat.Inspect(unit)
    unit = unit or "target"
    local can, reason = Compat.CanInspectUnit(unit)
    if not can then return false, reason end
    local ok = pcall(InspectUnit, unit)
    if ok then return true end
    return false, "unavailable"
end

function Compat.TargetName()
    if not isfn(UnitName) then return nil end
    local ok, n = pcall(UnitName, "target")
    if ok then return Compat.Plain(n) end
    return nil
end

------------------------------------------------------------------------
-- Quiet UI sound (gated by the Settings "Interface sounds" toggle)
------------------------------------------------------------------------

function Compat.PlayUISound(which)
    if GW.Storage and GW.Storage.Get and GW.Storage.Get("sound") == false then
        return false
    end
    if not isfn(PlaySound) then return false end
    local ids = {}
    if which ~= nil then ids[#ids + 1] = which end
    if type(_G.SOUNDKIT) == "table" and _G.SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        ids[#ids + 1] = _G.SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
    end
    ids[#ids + 1] = "igMainMenuOptionCheckBoxOn"
    ids[#ids + 1] = 856
    local i
    for i = 1, #ids do
        local ok = pcall(PlaySound, ids[i])
        if ok then return true end
    end
    return false
end

------------------------------------------------------------------------
-- Native guild event log (Chronicle). Fail soft: missing APIs return {}.
------------------------------------------------------------------------

local lastGuildLogAt = 0

local function monoNow()
    if GetTime then
        local ok, v = pcall(GetTime)
        if ok and type(v) == "number" then return v end
    end
    if time then
        local ok, v = pcall(time)
        if ok and type(v) == "number" then return v end
    end
    return 0
end

function Compat.RequestGuildEventLog()
    if not isfn(QueryGuildEventLog) then return false end
    local n = monoNow()
    if lastGuildLogAt > 0 and (n - lastGuildLogAt) < 10 then
        return true, "cooldown"
    end
    lastGuildLogAt = n
    local ok = pcall(QueryGuildEventLog)
    return ok and true or false
end

local function agoText(year, month, day, hour)
    year = Compat.Num(year) or 0
    month = Compat.Num(month) or 0
    day = Compat.Num(day) or 0
    hour = Compat.Num(hour) or 0
    if year >= 1 then
        if year == 1 then return "a year ago" end
        return year .. " years ago"
    end
    if month >= 1 then
        if month == 1 then return "a month ago" end
        return month .. " months ago"
    end
    if day >= 1 then
        if day == 1 then return "a day ago" end
        return day .. " days ago"
    end
    if hour >= 1 then
        if hour == 1 then return "an hour ago" end
        return hour .. " hours ago"
    end
    return ""
end

local function formatGuildEvent(eventType, p1, p2, rank, year, month, day, hour)
    p1 = Compat.Plain(p1) or ""
    p2 = Compat.Plain(p2) or ""
    if type(rank) ~= "string" then rank = tostring(rank or "") end
    if rank == "nil" then rank = "" end
    local et = eventType
    local text
    if et == 1 or et == "invite" or et == "INVITE" then
        if p1 ~= "" and p2 ~= "" then
            text = p1 .. " invited " .. p2
        else
            text = "A player was invited to the guild"
        end
    elseif et == 2 or et == "join" or et == "JOIN" then
        if p1 ~= "" then
            text = p1 .. " joined the guild"
        else
            text = "A player joined the guild"
        end
    elseif et == 3 or et == "promote" or et == "PROMOTE" then
        text = p1 .. " promoted " .. p2
        if rank ~= "" then text = text .. " to " .. rank end
    elseif et == 4 or et == "demote" or et == "DEMOTE" then
        text = p1 .. " demoted " .. p2
        if rank ~= "" then text = text .. " to " .. rank end
    elseif et == 5 or et == "remove" or et == "REMOVE" then
        if p1 ~= "" and p2 ~= "" then
            text = p1 .. " removed " .. p2
        elseif p1 ~= "" then
            text = p1 .. " was removed from the guild"
        else
            text = "A player was removed from the guild"
        end
    elseif et == 6 or et == "leave" or et == "LEAVE" then
        if p1 ~= "" then
            text = p1 .. " left the guild"
        else
            text = "A player left the guild"
        end
    else
        if p1 ~= "" and p2 ~= "" then
            text = "Guild event: " .. p1 .. ", " .. p2
        elseif p1 ~= "" then
            text = "Guild event: " .. p1
        else
            -- Unknown shape: do not invent a story.
            return nil, nil
        end
    end
    local ago = agoText(year, month, day, hour)
    if ago ~= "" then text = text .. "  ·  " .. ago end
    local fp = table.concat({
        "game",
        tostring(et or ""),
        p1, p2, rank,
        tostring(year or 0), tostring(month or 0),
        tostring(day or 0), tostring(hour or 0),
    }, ":")
    local t = 0
    if time then
        local ok, v = pcall(time)
        if ok and type(v) == "number" then t = v end
    end
    t = t - ((Compat.Num(year) or 0) * 365 * 86400)
        - ((Compat.Num(month) or 0) * 30 * 86400)
        - ((Compat.Num(day) or 0) * 86400)
        - ((Compat.Num(hour) or 0) * 3600)
    if t < 0 then t = 0 end
    return text, fp, t
end

function Compat.GetGuildEvents()
    local out = {}
    local n = 0
    if isfn(GetNumGuildEvents) then
        local ok, v = pcall(GetNumGuildEvents)
        if ok and type(v) == "number" then n = v end
    end
    if n < 1 or not isfn(GetGuildEventInfo) then return out end
    local i
    for i = 1, n do
        local ok, eventType, a, b, c, d, e, f, g = pcall(GetGuildEventInfo, i)
        if ok then
            local text, fp, ts = formatGuildEvent(eventType, a, b, c, d, e, f, g)
            if text and text ~= "" then
                out[#out + 1] = { text = text, fp = fp, t = ts, eventType = eventType }
            end
        end
    end
    return out
end

------------------------------------------------------------------------
-- Addon messaging (activities and requests; never private or officer notes)
------------------------------------------------------------------------

Compat.MAX_PREFIX = 16
Compat.MAX_MESSAGE = 255  -- conservative; Forever's actual cap is unverified

function Compat.RegisterPrefix(prefix)
    prefix = tostring(prefix or "")
    if prefix == "" or #prefix > Compat.MAX_PREFIX then return false end
    if Compat.HasNS("C_ChatInfo", "RegisterAddonMessagePrefix") then
        local ok, result = Compat.PCallNS("C_ChatInfo", "RegisterAddonMessagePrefix", prefix)
        if ok then return result ~= false end
    end
    if isfn(RegisterAddonMessagePrefix) then
        local ok, result = pcall(RegisterAddonMessagePrefix, prefix)
        if ok then return result ~= false end
    end
    return false
end

function Compat.SendAddonMessage(prefix, message, channel, target)
    -- Used by Core/Sync.lua for activities and requests. Never used for notes.
    prefix = tostring(prefix or "")
    message = tostring(message or "")
    channel = channel or "GUILD"
    if prefix == "" or #prefix > Compat.MAX_PREFIX then return false, "prefix" end
    if #message > Compat.MAX_MESSAGE then return false, "size" end
    -- 0.1.0-alpha.34: read the client's answer. Older clients return
    -- nothing (sent), Classic-era returns a boolean, modern clients a
    -- SendAddonMessageResult number (0 = sent, 3 / 8 = throttled,
    -- 5 = not in a group or guild). A throttle is retried by Sync with
    -- backoff instead of being treated as "addon messages are dead".
    local function verdict(r)
        if Compat.IsSecret(r) then return true end
        if r == nil or r == true or r == 0 then return true end
        if r == false then return false, "throttle" end
        if type(r) == "number" then
            if r == 3 or r == 8 then return false, "throttle" end
            if r == 5 then return false, "no-guild" end
            return false, "error"
        end
        return true
    end
    if Compat.HasNS("C_ChatInfo", "SendAddonMessage") then
        local ok, r = Compat.PCallNS("C_ChatInfo", "SendAddonMessage", prefix, message, channel, target)
        if ok then return verdict(r) end
    end
    if isfn(SendAddonMessage) then
        local ok, r = pcall(SendAddonMessage, prefix, message, channel, target)
        if ok then return verdict(r) end
    end
    return false, "unavailable"
end

------------------------------------------------------------------------
-- Native-guild replacement. Always on (0.1.0-alpha.17). There is no
-- Settings option and no button that turns it off or opens the
-- game's own guild window.
--
-- Three paths, all Forever-safe:
--   1. hooksecurefunc on every known Toggle* (and GuildFrame_Toggle),
--      plus HookScript on guild micro buttons. We never assign to
--      those globals — Questing Gate learned that replacing a Toggle*
--      function taints the secure key binding.
--   2. SetOverrideBindingClick on a named button (GuildWaystationKeyButton)
--      for whichever key is currently bound to the guild action
--      (TOGGLEGUILDTAB, TOGGLEGUILD, …). Refreshed on
--      UPDATE_BINDINGS. Never called in combat; if bindings change
--      during lockdown the refresh is queued until PLAYER_REGEN_ENABLED.
--   3. HookScript OnShow (and a Show / ShowUIPanel hook) on GuildFrame
--      and CommunitiesFrame. The shared Friends window redirects only
--      on an explicit guild-tab action.
--
-- hooksecurefunc on Toggle* runs after the original, so the native
-- window may flash for a frame; we hide it immediately out of combat.
-- The override path opens GW directly and does not run the original.
-- During combat lockdown we do not open, close, or hide anything;
-- the intended action is queued until PLAYER_REGEN_ENABLED, and the
-- native window is hidden then. We never decorate or reskin native
-- frames — we only hide them.
------------------------------------------------------------------------

local hookInstalled = false
local hookEnabled = false
local hookedNames = {}
local lastGuildOpenPath = nil
local lastOverrideList = {}
local pendingOverride = false
local bindingsWatch = false
local keyButton
-- SetOverrideBinding fires UPDATE_BINDINGS on this client. A refresh
-- that always re-applies (and used to schedule two more passes) became
-- a feedback loop: lag, a growing diag log, and the "AddOns experiencing
-- a large number of errors" popup. These guards break that loop.
local applyingOverride = false
local heldJ = false
local overrideApiWorks = nil -- true once GetBindingAction(J, true) is seen to report our override

local function notePath(path)
    lastGuildOpenPath = path
    if GW.Caps then
        GW.Caps.LastGuildOpenPath = path
    end
end

function Compat.NoteGuildOpenPath(path)
    notePath(path)
end

function Compat.LastGuildOpenPath()
    return lastGuildOpenPath
end

local function afterNative(name, ...)
    -- Replacement is always on. A leftover bypass flag is ignored.
    if not hookEnabled then return end
    -- The shared Social command calls this without a tab. Only an
    -- explicit request for the guild tab belongs to Guild Gate.
    if name == "ToggleFriendsFrame" then
        local tab = ...
        if tab == nil or not Compat.IsFriendsGuildTab(tab) then return end
    end
    -- Keep a micro: path noted by hookMicro, even if a Toggle*
    -- hooksecurefunc also fires after the same click.
    local already = lastGuildOpenPath
    if not (type(already) == "string" and already:sub(1, 6) == "micro:") then
        notePath("hook:" .. tostring(name))
    end
    if GW.Shell and GW.Shell.AfterNativeToggle then
        GW.Shell.AfterNativeToggle(name, ...)
    end
end

local hookedToggle = {}
local function tryHook(name)
    if hookedToggle[name] then return true end
    if not isfn(hooksecurefunc) then return false end
    if not isfn(_G[name]) then return false end
    local ok = pcall(hooksecurefunc, name, function(...)
        afterNative(name, ...)
    end)
    if ok then
        hookedToggle[name] = true
        hookedNames[#hookedNames + 1] = name
    end
    return ok and true or false
end

-- Micro-menu buttons typically call one of the Toggle* functions we
-- already hook. These HookScripts are a fallback for a client whose
-- micro button does not go through those functions. AfterNativeToggle
-- has a re-entry guard, so a double fire in the same click is a no-op.
-- The shared Social/Friends buttons can be invoked from native shortcuts.
-- Hook only dedicated guild buttons.
local MICRO_ALWAYS = {
    "GuildMicroButton",
    "CommunitiesMicroButton",
    "GuildAndCommunitiesMicroButton",
}

local hookedMicro = {}
local function hookMicro(name)
    if hookedMicro[name] then return true end
    local b = _G[name]
    if type(b) ~= "table" or not b.HookScript then return false end
    local ok = pcall(b.HookScript, b, "OnClick", function()
        if not hookEnabled then return end
        notePath("micro:" .. tostring(name))
        afterNative(name)
    end)
    if ok then
        hookedMicro[name] = true
        hookedNames[#hookedNames + 1] = "micro:" .. name
    end
    return ok and true or false
end

local TOGGLE_HOOKS = {
    "ToggleGuildFrame",
    "ToggleCommunitiesFrame",
    "ToggleFriendsFrame",
    "GuildFrame_Toggle",
    "ToggleGuildPane",
    "ToggleGuildAndCommunities",
    "ToggleCommunities",
    "ShowGuildFrame",
    "GuildFrame_Show",
    "OpenGuildFrame",
    "FriendsFrame_ShowGuild",
    "ToggleGuildWindow",
    "ToggleGuildRoster",
}


local function isGuildToggleCommand(cmd)
    if type(cmd) ~= "string" or cmd == "" then return false end
    local u = string.upper(cmd)
    -- Never steal bank, calendar, charter, or our own click binding.
    if u:find("BANK", 1, true) or u:find("CALENDAR", 1, true)
        or u:find("PETITION", 1, true) or u:find("CHARTER", 1, true) then
        return false
    end
    if u:find("GUILDWAYSTATION", 1, true) then return false end
    if u:find("SOCIAL", 1, true) then return false end
    if (u:find("FRIEND", 1, true) or u:find("WHO", 1, true)
        or u:find("IGNORE", 1, true) or u:find("RAID", 1, true)
        or u:find("CHARACTER", 1, true)) and not u:find("GUILD", 1, true) then
        return false
    end
    if u:find("GUILD", 1, true)
        or u:find("COMMUNIT", 1, true) then
        -- TOGGLE*, OPEN*, SHOW*, and CLICK for dedicated guild controls.
        if u:find("TOGGLE", 1, true) or u:find("OPEN", 1, true)
            or u:find("SHOW", 1, true) or u:find("CLICK", 1, true) then
            return true
        end
        -- Bare command names some clients use.
        if u == "GUILD" then
            return true
        end
    end
    return false
end

local KNOWN_GUILD_COMMANDS = {
    "TOGGLEGUILDTAB",
    "TOGGLEGUILD",
    "TOGGLEGUILDFRAME",
    "TOGGLEGUILDANDCOMMUNITIES",
    "TOGGLEGUILDANDCOMMUNITY",
    "TOGGLECOMMUNITIES",
    "TOGGLECOMMUNITIESFRAME",
    "TOGGLECOMMUNITY",
    "TOGGLEGUILDPANE",
    "TOGGLEGUILDPANEL",
    "TOGGLEGUILDROSTER",
    "TOGGLEGUILDLIST",
    "OPENGUILD",
    "OPENGUILDFRAME",
    "SHOWGUILDFRAME",
    "GUILDPANEL",
    "TOGGLEGUILDWINDOW",
}

-- Keys we always resolve through GetBindingAction, because Forever may
-- bind J (or G, U) to a command name we have not listed.
local CANDIDATE_KEYS = {
    "J", "G", "U", "I",
    "SHIFT-J", "CTRL-J", "ALT-J", "CTRL-SHIFT-J", "ALT-SHIFT-J",
    "SHIFT-G", "CTRL-G", "ALT-G",
}

local function collectGuildKeys()
    local found, seen = {}, {}
    local function add(cmd, key)
        if type(key) == "number" then key = tostring(key) end
        if type(key) ~= "string" or key == "" or seen[key] then return end
        if key:upper() == "O" or not isGuildToggleCommand(cmd) then return end
        seen[key] = true
        found[#found + 1] = { cmd = tostring(cmd), key = key }
    end
    local function addFromGetBindingKey(cmd)
        if not isfn(GetBindingKey) then return end
        -- Common form: GetBindingKey(command) returns all keys.
        local ok, r = pcall(function() return { GetBindingKey(cmd) } end)
        if ok and type(r) == "table" then
            local i
            for i = 1, #r do add(cmd, r[i]) end
        end
        -- Indexed form some clients use: GetBindingKey(command, n).
        local n
        for n = 1, 6 do
            local ok2, k = pcall(GetBindingKey, cmd, n)
            if ok2 then add(cmd, k) end
        end
    end
    local i
    for i = 1, #KNOWN_GUILD_COMMANDS do
        addFromGetBindingKey(KNOWN_GUILD_COMMANDS[i])
    end
    if isfn(GetBinding) then
        local limit = 600
        if isfn(GetNumBindings) then
            local ok, n = pcall(GetNumBindings)
            if ok and type(n) == "number" and n > 0 then
                limit = n + 8
            end
        end
        i = 1
        while i <= limit do
            local ok, cmd, k1, k2, k3, k4 = pcall(GetBinding, i)
            if not ok or not cmd then break end
            add(cmd, k1)
            add(cmd, k2)
            add(cmd, k3)
            add(cmd, k4)
            -- If this command is guild-related, also pull keys via GetBindingKey.
            if isGuildToggleCommand(cmd) then
                addFromGetBindingKey(cmd)
            end
            i = i + 1
        end
    end
    if isfn(GetBindingAction) then
        for i = 1, #CANDIDATE_KEYS do
            local key = CANDIDATE_KEYS[i]
            local ok, cmd = pcall(GetBindingAction, key)
            if ok and type(cmd) == "string" and cmd ~= "" then
                add(cmd, key)
            end
        end
    end
    return found
end

function Compat.EnsureGuildKeyButton()
    if keyButton then return keyButton end
    if _G.GuildWaystationKeyButton then
        keyButton = _G.GuildWaystationKeyButton
    elseif CreateFrame then
        -- A plain named Button. SecureActionButtonTemplate can swallow
        -- a raw OnClick on some clients, so the override would steal J
        -- and then do nothing. SetOverrideBindingClick works with a
        -- regular named Button.
        local ok, btn = pcall(CreateFrame, "Button", "GuildWaystationKeyButton", UIParent)
        if ok then keyButton = btn end
    end
    if not keyButton then return nil end
    if keyButton.SetSize then keyButton:SetSize(1, 1) end
    -- Shown, 1x1, far off-screen and fully transparent. Some 1.12-era
    -- clients do not deliver a SetOverrideBindingClick to a hidden
    -- button. EnableMouse stays on so a key-driven click is delivered.
    if keyButton.Enable then pcall(keyButton.Enable, keyButton) end
    if keyButton.SetEnabled then pcall(keyButton.SetEnabled, keyButton, true) end
    if keyButton.SetAlpha then pcall(keyButton.SetAlpha, keyButton, 0) end
    if keyButton.Show then pcall(keyButton.Show, keyButton) end
    if keyButton.ClearAllPoints then pcall(keyButton.ClearAllPoints, keyButton) end
    if keyButton.SetPoint and _G.UIParent then
        pcall(keyButton.SetPoint, keyButton, "CENTER", _G.UIParent, "CENTER", 0, 8000)
    end
    -- Forever's 1.12-based SetOverrideBindingClick may fire the click
    -- as LeftButton down, up, or both. Register for both, and debounce
    -- so one physical press cannot open and immediately close the window.
    if keyButton.RegisterForClicks then
        -- Modern engine: key-driven override clicks need AnyDown and
        -- AnyUp (ActionButtonUseKeyDown). Debounce is in onKeyClick.
        local ok = pcall(keyButton.RegisterForClicks, keyButton, "AnyDown", "AnyUp")
        if not ok then
            ok = pcall(keyButton.RegisterForClicks, keyButton,
                "LeftButtonDown", "LeftButtonUp",
                "RightButtonDown", "RightButtonUp",
                "AnyDown", "AnyUp")
        end
        if not ok then
            ok = pcall(keyButton.RegisterForClicks, keyButton, "LeftButtonDown", "LeftButtonUp")
        end
        if not ok then
            pcall(keyButton.RegisterForClicks, keyButton, "LeftButtonUp")
        end
    end
    if keyButton.SetScript then
        local clickLock = false
        local function onKeyClick()
            -- Ignore a second fire in the same press (down then up,
            -- or OnMouseDown plus OnClick).
            if clickLock then return end
            clickLock = true
            notePath("click")
            if Compat.RecordToggle then pcall(Compat.RecordToggle, "click") end
            if GW.Shell and GW.Shell.Toggle then
                GW.Shell.Toggle()
            elseif GW.Toggle then
                GW.Toggle()
            end
            if Compat.After then
                Compat.After(0.12, function() clickLock = false end)
            else
                clickLock = false
            end
        end
        keyButton:SetScript("OnClick", function() onKeyClick() end)
        keyButton:SetScript("OnMouseDown", function() onKeyClick() end)
        keyButton:SetScript("OnMouseUp", function() onKeyClick() end)
    end
    return keyButton
end

local lastRefreshReason = nil

-- True when we should SetOverrideBindingClick on J.
-- Unbound (nil or empty) or a guild/our own Bindings.xml
-- command: take it. A user binding to something else (Jump, etc.):
-- leave it alone.
local function bindingActionOn(key)
    if not isfn(GetBindingAction) then return nil end
    local ok, cmd = pcall(GetBindingAction, key)
    if not ok or type(cmd) ~= "string" then return nil end
    cmd = cmd:gsub("^%s+", ""):gsub("%s+$", "")
    if cmd == "" then return nil end
    return cmd
end

local function shouldOverrideJ()
    local cmd = bindingActionOn("J")
    if cmd == nil then
        return true, "unbound"
    end
    if isGuildToggleCommand(cmd) then
        return true, cmd
    end
    local u = string.upper(cmd)
    if u:find("GUILDGATE", 1, true) then
        return true, cmd
    end
    return false, cmd
end

local function bindClick(btn, key)
    if type(key) ~= "string" or key == "" then return false, "no-key" end
    if not isfn(SetOverrideBindingClick) then return false, "no-api" end
    if not btn then return false, "no-owner" end
    -- Try the documented 5-arg form, then without a mouse-button, then
    -- a 4-arg form some 1.12-era clients accept.
    local ok, err = pcall(SetOverrideBindingClick, btn, true, key, "GuildWaystationKeyButton", "LeftButton")
    if ok then return true, "SetOverrideBindingClick" end
    ok, err = pcall(SetOverrideBindingClick, btn, true, key, "GuildWaystationKeyButton")
    if ok then return true, "SetOverrideBindingClick" end
    ok, err = pcall(SetOverrideBindingClick, btn, "GuildWaystationKeyButton", key)
    if ok then return true, "SetOverrideBindingClick-3arg" end
    return false, tostring(err or "SetOverrideBindingClick failed")
end

-- Primary modern path: bind the key to the Bindings.xml command
-- GUILDGATE_TOGGLE, whose body calls GuildWaystation_ToggleBinding.
-- SetBinding is never used.
local function bindCommand(owner, key, command)
    if type(key) ~= "string" or key == "" then return false, "no-key" end
    if type(command) ~= "string" or command == "" then return false, "no-command" end
    if not isfn(SetOverrideBinding) then return false, "no-api" end
    if not owner then return false, "no-owner" end
    local ok, err = pcall(SetOverrideBinding, owner, true, key, command)
    if ok then return true, "SetOverrideBinding" end
    ok, err = pcall(SetOverrideBinding, owner, key, command)
    if ok then return true, "SetOverrideBinding-3arg" end
    return false, tostring(err or "SetOverrideBinding failed")
end

local function applyOverrideKey(owner, key, label)
    local ok, method = bindCommand(owner, key, "GUILDGATE_TOGGLE")
    if ok then
        lastOverrideList[#lastOverrideList + 1] = tostring(label) .. "=" .. key .. ":cmd"
        return true, method
    end
    local ok2, method2 = bindClick(owner, key)
    if ok2 then
        lastOverrideList[#lastOverrideList + 1] = tostring(label) .. "=" .. key .. ":click"
        return true, method2
    end
    return false, method or method2 or "failed"
end

-- Persistent diagnostics in GuildWaystationDB.diag (account SV).
-- Scott can read WTF/Account/<account>/SavedVariables/GuildWaystation.lua
-- after a /reload and a J press. Every apply and every toggle is logged.
local bindEventsFired = {}

local function ringPush(list, item, maxn)
    maxn = maxn or 20
    list[#list + 1] = item
    if #list <= maxn then return end
    local drop = #list - maxn
    local i, n = 1, #list
    for i = 1, maxn do
        list[i] = list[i + drop]
    end
    for i = n, maxn + 1, -1 do
        list[i] = nil
    end
end

local function nowStamp()
    local ts = ""
    if date then
        local ok, s = pcall(date, "%Y-%m-%d %H:%M:%S")
        if ok and type(s) == "string" then ts = s end
    end
    local unix = 0
    if time then
        local ok, n = pcall(time)
        if ok and type(n) == "number" then unix = n end
    end
    return ts, unix
end

local function stackTrace()
    if debugstack then
        local ok, s = pcall(debugstack, 2)
        if ok and type(s) == "string" then return s end
    end
    if debug and debug.traceback then
        local ok, s = pcall(debug.traceback)
        if ok and type(s) == "string" then return s end
    end
    return ""
end

function Compat.BindDiagTable()
    local acc = _G.GuildWaystationDB
    if type(acc) ~= "table" then
        acc = {}
        _G.GuildWaystationDB = acc
    end
    if type(acc.diag) ~= "table" then
        acc.diag = {}
    end
    local d = acc.diag
    d.version = (GW and GW.VERSION) or d.version or "0.1.0-alpha.22"
    d.applyCount = d.applyCount or 0
    d.toggleCount = d.toggleCount or 0
    d.toggleByPath = d.toggleByPath or {}
    d.applyLog = d.applyLog or {}
    d.toggleLog = d.toggleLog or {}
    -- Alpha.22 could append a copy of the apply block on every
    -- UPDATE_BINDINGS. Keep only the latest entry.
    if type(d.applyLog) == "table" and #d.applyLog > 1 then
        d.applyLog = { d.applyLog[#d.applyLog] }
    end
    d.eventsFired = bindEventsFired
    if GW.Storage and type(GW.Storage.account) == "table" then
        GW.Storage.account.diag = d
        if _G.GuildWaystationDB ~= GW.Storage.account then
            _G.GuildWaystationDB = GW.Storage.account
            GW.Storage.account.diag = d
        end
    end
    return d
end

function Compat.ReportShowError(where, err)
    err = tostring(err or "?")
    local stack = stackTrace()
    local ts, unix = nowStamp()
    local okd, d = pcall(Compat.BindDiagTable)
    if okd and d then
        d.lastError = {
            time = ts,
            unix = unix,
            where = tostring(where or "?"),
            error = err,
            stack = stack,
        }
        d.lastErrorText = err
    end
    -- Red chat. This client has no scriptErrors CVar, so a Lua error
    -- is otherwise silent.
    local msg = "|cffff2020Guild Gate error (" .. tostring(where or "?") .. "): " .. err .. "|r"
    if okd and d then
        d.lastChat = msg
        d.errorCount = (d.errorCount or 0) + 1
    end
    -- One chat line per distinct message. A looping error must not
    -- flood the chat or trip the client's "large number of errors" popup
    -- by printing on every pass.
    local announce = true
    if okd and d and d.lastAnnouncedError == err then
        announce = false
    end
    if announce then
        if okd and d then d.lastAnnouncedError = err end
        local chat = _G.DEFAULT_CHAT_FRAME or _G.ChatFrame1
        if chat and chat.AddMessage then
            pcall(chat.AddMessage, chat, msg)
            chat._last = msg
        end
        if GW.Print then pcall(GW.Print, msg) end
    end
    if GW.NoteError then pcall(GW.NoteError, where, err) end
    return true
end

function Compat.RecordToggle(path)
    path = tostring(path or "toggle")
    local okd, d = pcall(Compat.BindDiagTable)
    if not okd or not d then return end
    local ts, unix = nowStamp()
    d.toggleCount = (d.toggleCount or 0) + 1
    d.toggleByPath = d.toggleByPath or {}
    d.toggleByPath[path] = (d.toggleByPath[path] or 0) + 1
    local shown = false
    if GW.Shell and GW.Shell.IsShown then
        local ok, v = pcall(GW.Shell.IsShown, GW.Shell)
        if ok then shown = v and true or false end
    end
    local inCombat = false
    if Compat.InCombat then
        local ok, v = pcall(Compat.InCombat)
        if ok then inCombat = v and true or false end
    end
    local entry = {
        time = ts,
        unix = unix,
        path = path,
        inCombat = inCombat,
        shown = shown,
        n = d.toggleCount,
    }
    d.lastToggle = entry
    d.toggleLog = d.toggleLog or {}
    ringPush(d.toggleLog, entry, 30)
    -- Do not overwrite lastGuildOpenPath here: hookMicro / ToggleBinding
    -- already recorded a more specific path (micro:* or binding).
    return entry
end

function Compat.NoteBindEvent(event)
    event = tostring(event or "?")
    bindEventsFired[event] = (bindEventsFired[event] or 0) + 1
    local okd, d = pcall(Compat.BindDiagTable)
    if okd and d then
        d.eventsFired = bindEventsFired
        d.lastEvent = event
        local ts = nowStamp()
        d.lastEventTime = ts
    end
end

local function clientBuild()
    if not isfn(GetBuildInfo) then return "unknown" end
    local ok, a, b, c, d = pcall(GetBuildInfo)
    if not ok then return "error:" .. tostring(a) end
    return table.concat({
        tostring(a or ""), tostring(b or ""), tostring(c or ""), tostring(d or ""),
    }, " / ")
end

local function actionJ(checkOverride)
    if not isfn(GetBindingAction) then return nil end
    local ok, cmd
    if checkOverride then
        ok, cmd = pcall(GetBindingAction, "J", true)
    else
        ok, cmd = pcall(GetBindingAction, "J")
    end
    if not ok or type(cmd) ~= "string" or cmd == "" then return nil end
    cmd = cmd:gsub("^%s+", ""):gsub("%s+$", "")
    if cmd == "" then return nil end
    return cmd
end

-- True when a GetBindingAction result is our Guild Gate command
-- (GUILDGATE_TOGGLE) or our named click button.
local function commandIsOurs(cmd)
    if type(cmd) ~= "string" or cmd == "" then return false end
    local u = string.upper(cmd)
    if u == "GUILDGATE_TOGGLE" then return true end
    if u:find("GUILDGATE", 1, true) then return true end
    if u:find("GUILDWAYSTATIONKEYBUTTON", 1, true) then return true end
    return false
end

-- Effective J action, including an override when the client reports it.
local function jIsOurs()
    if commandIsOurs(actionJ(false)) then return true end
    if commandIsOurs(actionJ(true)) then return true end
    return false
end

local function bindingKeyFor(cmd)
    if not isfn(GetBindingKey) then return nil end
    local ok, k = pcall(GetBindingKey, cmd)
    if ok and type(k) == "string" and k ~= "" then return k end
    return nil
end

local function lockdown()
    if isfn(InCombatLockdown) then
        local ok, v = pcall(InCombatLockdown)
        if ok then return v and true or false end
    end
    if Compat.InCombat then
        local ok, v = pcall(Compat.InCombat)
        if ok then return v and true or false end
    end
    return false
end

local function refreshInner(reason)
    lastRefreshReason = reason or lastRefreshReason or "direct"
    reason = lastRefreshReason

    -- Re-entrancy: SetOverrideBinding itself fires UPDATE_BINDINGS,
    -- which used to call us again on the same stack.
    if applyingOverride then
        return true, "reentrant"
    end

    -- Combat: remember to apply once we leave lock-down. Do not touch
    -- protected APIs, and do not write a fresh diag row every frame.
    if Compat.InCombat and Compat.InCombat() then
        pendingOverride = true
        return false, "combat"
    end

    -- Already holding J as GUILDGATE_TOGGLE (base or override slot).
    -- Re-applying would fire UPDATE_BINDINGS and start the loop.
    -- A user binding J to something else (Jump) is handled below:
    -- shouldOverrideJ is false, so we clear and do not skip here.
    local take, why = shouldOverrideJ()
    local ours = jIsOurs()
    if take and ours then
        pendingOverride = false
        heldJ = true
        overrideApiWorks = true
        return true, "already-set"
    end
    if take and heldJ and reason == "UPDATE_BINDINGS" and overrideApiWorks ~= true then
        -- This client does not report our override through
        -- GetBindingAction. Trust that the override is still in
        -- place; re-Setting it would retrigger UPDATE_BINDINGS.
        pendingOverride = false
        return true, "already-set"
    end
    if (not take) and (not ours) and (not heldJ) then
        pendingOverride = false
        return true, "skipped-user-binding"
    end

    local ts, unix = nowStamp()
    local before = actionJ(false)
    local beforeOv = actionJ(true)
    local entry = {
        time = ts,
        unix = unix,
        reason = lastRefreshReason,
        build = clientBuild(),
        inCombat = (Compat.InCombat and Compat.InCombat()) or false,
        inCombatLockdown = lockdown(),
        actionJBefore = before or "",
        actionJBeforeOverride = beforeOv or "",
        bindingKeyGuildgate = bindingKeyFor("GUILDGATE_TOGGLE") or "",
        overrideSet = false,
        method = "",
        error = nil,
        stack = nil,
        events = {},
    }
    local ev, n = nil, 0
    for ev, n in pairs(bindEventsFired) do
        entry.events[#entry.events + 1] = ev .. "=" .. tostring(n)
    end
    table.sort(entry.events)

    pendingOverride = false
    applyingOverride = true
    local owner = Compat.EnsureGuildKeyButton()
    lastOverrideList = {}
    if isfn(ClearOverrideBindings) and owner then
        pcall(ClearOverrideBindings, owner)
    end
    if not hookEnabled then
        if GW.Caps then GW.Caps.GuildKeyOverride = "cleared" end
        entry.method = "cleared"
        heldJ = false
        if isfn(ClearOverrideBindings) and owner then
            pcall(ClearOverrideBindings, owner)
        end
        applyingOverride = false
        Compat.RecordBindApply(entry)
        return true, "cleared"
    end
    if not isfn(SetOverrideBinding) and not isfn(SetOverrideBindingClick) then
        if GW.Caps then GW.Caps.GuildKeyOverride = "no-api" end
        entry.error = "no-api"
        applyingOverride = false
        Compat.RecordBindApply(entry)
        return false, "no-api"
    end
    if not owner then
        entry.error = "no-owner"
        applyingOverride = false
        Compat.RecordBindApply(entry)
        return false, "no-button"
    end

    -- User bound J to something else (Jump, etc.): drop our override
    -- and stop. ClearOverrideBindings can also fire UPDATE_BINDINGS;
    -- applyingOverride is already true so that event is ignored.
    if not take then
        if isfn(ClearOverrideBindings) and owner then
            pcall(ClearOverrideBindings, owner)
        end
        heldJ = false
        lastOverrideList = {}
        entry.method = "cleared-user-binding:" .. tostring(why or "")
        entry.overrideSet = false
        entry.actionJAfter = actionJ(false) or ""
        entry.actionJAfterOverride = actionJ(true) or ""
        entry.overrideList = ""
        applyingOverride = false
        Compat.RecordBindApply(entry)
        return true, entry.method
    end

    local keys = collectGuildKeys()
    local seen, i, lastMethod = {}
    for i = 1, #keys do
        local item = keys[i]
        local ok, method = applyOverrideKey(owner, item.key, item.cmd)
        if ok then
            seen[item.key] = true
            lastMethod = method
        end
    end
    -- Take J when unbound or bound to a guild action. Leave an existing
    -- Social shortcut intact, even when the player assigns it to J.
    -- SetBinding is never used.
    if not seen["J"] then
        local take, why = shouldOverrideJ()
        if take then
            local ok, method = applyOverrideKey(owner, "J", why or "unbound")
            if ok then
                seen["J"] = true
                lastMethod = method
            else
                entry.error = "J apply failed: " .. tostring(method)
            end
        else
            entry.method = "skipped-user-binding:" .. tostring(why)
        end
    end
    entry.method = entry.method ~= "" and entry.method or (lastMethod or "")
    entry.overrideSet = seen["J"] and true or false
    entry.actionJAfter = actionJ(false) or ""
    entry.actionJAfterOverride = actionJ(true) or ""
    entry.overrideList = table.concat(lastOverrideList, ",")
    heldJ = entry.overrideSet and true or false
    -- Probe whether this client reports our override through
    -- GetBindingAction, so UPDATE_BINDINGS can trust the API.
    if heldJ and commandIsOurs(entry.actionJAfterOverride) then
        overrideApiWorks = true
    elseif heldJ and commandIsOurs(entry.actionJAfter) then
        overrideApiWorks = true
    elseif heldJ and overrideApiWorks == nil then
        overrideApiWorks = false
    end
    local summary = "none"
    if #lastOverrideList > 0 then
        summary = table.concat(lastOverrideList, ",")
    end
    if GW.Caps then
        GW.Caps.GuildKeyOverride = summary
        GW.Caps.GuildKeyOverrideReason = lastRefreshReason
        GW.Caps.GuildKeyOverrideMethod = entry.method
    end
    applyingOverride = false
    Compat.RecordBindApply(entry)
    return true, summary
end

function Compat.RecordBindApply(entry)
    local okd, d = pcall(Compat.BindDiagTable)
    if not okd or not d then return end
    d.applyCount = (d.applyCount or 0) + 1
    entry.n = d.applyCount
    d.lastApply = entry
    -- Only the latest apply, never a growing list of copies.
    d.applyLog = { entry }
    if entry.error then
        d.lastError = {
            time = entry.time,
            unix = entry.unix,
            where = "RefreshGuildKeyOverride",
            error = entry.error,
            stack = entry.stack,
        }
        d.lastErrorText = entry.error
    end
end

function Compat.RefreshGuildKeyOverride(reason)
    lastRefreshReason = reason or lastRefreshReason or "direct"
    local ok, a, b = xpcall(function()
        return refreshInner(reason)
    end, function(err)
        applyingOverride = false
        local stack = stackTrace()
        local ts, unix = nowStamp()
        local entry = {
            time = ts,
            unix = unix,
            reason = tostring(reason or "direct"),
            build = clientBuild(),
            inCombat = lockdown(),
            inCombatLockdown = lockdown(),
            actionJBefore = actionJ(false) or "",
            overrideSet = false,
            method = "xpcall",
            error = tostring(err),
            stack = stack,
        }
        pcall(Compat.RecordBindApply, entry)
        pcall(Compat.ReportShowError, "RefreshGuildKeyOverride", err)
        return err
    end)
    if ok then
        return a, b
    end
    return false, tostring(a)
end

-- Apply once. On login, one delayed pass in case Forever had not
-- finished loading keybindings. UPDATE_BINDINGS is not scheduled
-- as a burst: SetOverrideBinding fires that event, and a second
-- and third pass is what used to close the feedback loop.
local delayedLoginScheduled = false
function Compat.ScheduleGuildKeyRefresh(reason)
    reason = reason or "schedule"
    if reason == "UPDATE_BINDINGS" then
        -- Re-apply only when J is not already GUILDGATE_TOGGLE.
        -- refreshInner also has a reentrancy guard and the heldJ fallback.
        Compat.RefreshGuildKeyOverride("UPDATE_BINDINGS")
        return
    end
    Compat.RefreshGuildKeyOverride(reason)
    if reason == "PLAYER_LOGIN" or reason == "PLAYER_ENTERING_WORLD" or reason == "install" then
        if delayedLoginScheduled or not isfn(Compat.After) then return end
        delayedLoginScheduled = true
        Compat.After(0.5, function()
            delayedLoginScheduled = false
            -- Skip when we already hold J, even if GetBindingAction
            -- does not report the override on this client.
            if jIsOurs() or heldJ then return end
            Compat.RefreshGuildKeyOverride((reason or "login") .. "-delayed")
        end)
    end
end

function Compat.GuildKeyDiag()
    local lines = {}
    lines[#lines + 1] = "Guild key hook: " .. (hookEnabled and "on" or "off")
    if #hookedNames > 0 then
        lines[#lines + 1] = "  hooks: " .. table.concat(hookedNames, ", ")
    else
        lines[#lines + 1] = "  hooks: none installed"
    end
    if #lastOverrideList > 0 then
        lines[#lines + 1] = "  override: " .. table.concat(lastOverrideList, ", ")
    else
        lines[#lines + 1] = "  override: none"
    end
    lines[#lines + 1] = "  last refresh: " .. tostring(lastRefreshReason or "none")
    lines[#lines + 1] = "  last path: " .. tostring(lastGuildOpenPath or "none")
    local jCmd = bindingActionOn and bindingActionOn("J") or nil
    if not jCmd and isfn(GetBindingAction) then
        local ok, cmd = pcall(GetBindingAction, "J")
        if ok and type(cmd) == "string" and cmd ~= "" then
            jCmd = cmd
        end
    end
    lines[#lines + 1] = "  GetBindingAction(J): " .. tostring(jCmd or "none")
    local jActive = false
    local i
    for i = 1, #lastOverrideList do
        local s = lastOverrideList[i]
        -- Formats: "J=unbound", "TOGGLESOCIAL=J", "unbound=J:cmd", "J=unbound:click"
        if type(s) == "string" and (s:sub(1, 2) == "J=" or s:find("=J", 1, true)) then
            jActive = true
            break
        end
    end
    if not jActive then
        local d = _G.GuildWaystationDB and _G.GuildWaystationDB.diag
        if d and d.lastApply and d.lastApply.overrideSet then
            jActive = true
        end
    end
    if jActive then
        lines[#lines + 1] = "  override J: active"
    else
        lines[#lines + 1] = "  override J: not active"
    end
    if isfn(GetBindingAction) then
        local ok, cmd = pcall(GetBindingAction, "J", true)
        lines[#lines + 1] = "  GetBindingAction(J, override): " .. tostring((ok and cmd) or "none")
    end
    local d = _G.GuildWaystationDB and _G.GuildWaystationDB.diag
    if d and d.lastApply then
        lines[#lines + 1] = "  last apply method: " .. tostring(d.lastApply.method or "none")
        lines[#lines + 1] = "  last apply overrideSet: " .. tostring(d.lastApply.overrideSet)
    end
    if d and d.toggleCount then
        lines[#lines + 1] = "  toggle count: " .. tostring(d.toggleCount)
    end
    if d and d.lastError then
        lines[#lines + 1] = "  lastError: " .. tostring(d.lastError.where) .. ": " .. tostring(d.lastError.error)
    end
    if pendingOverride then
        lines[#lines + 1] = "  override refresh queued (combat)"
    end
    return table.concat(lines, "\n")
end


------------------------------------------------------------------------
-- Hide-and-redirect when a native guild frame is shown, including
-- paths that never call a Toggle* we hooked (direct Show, ShowUIPanel,
-- a late-loaded CommunitiesFrame, the Friends guild tab).
--
-- OnShow runs inside Show(), which is before a hooksecurefunc on
-- Toggle* (AfterNativeToggle). If we just opened Guild Gate here,
-- AfterNativeToggle must not Toggle it closed: ConsumeNativeShowRedirect
-- tells it to only hide the native frame. A second Toggle*, when
-- Guild Gate is already up, does not set that flag, so AfterNativeToggle
-- closes Guild Gate as the user asked.
--
-- Combat: we do not call Hide. pendingCombatNative is flushed after
-- combat, which hides the native frame and opens Guild Gate (unless
-- AfterNativeToggle already queued a close).
------------------------------------------------------------------------

local nativeShowHooked = {}
local showPanelHooked = false
local tabClickHooked = {}
local nativeWatch = false
local inNativeRedirect = false
local consumedByShow = false

function Compat.ConsumeNativeShowRedirect()
    local v = consumedByShow
    consumedByShow = false
    pendingCombatNative = false
    return v and true or false
end

function Compat.OnNativeFrameShown(name, kind)
    if inNativeRedirect then return end
    if kind == "friends" and not Compat.IsFriendsGuildTab() then
        return
    end
    -- If OnShow already hid the frame, a later hooksecurefunc on Show
    -- or ShowUIPanel must leave consumedByShow alone.
    if not frameIsShown(name) then return end

    inNativeRedirect = true

    if Compat.InCombat() then
        pendingCombatNative = true
        inNativeRedirect = false
        return
    end

    local hideKind = "guild"
    if kind == "friends" then
        hideKind = "friends"
    elseif kind == "communities" then
        hideKind = "communities"
    end
    Compat.HideNativeGuildFrames(hideKind)

    if GW.Shell then
        local shown = GW.Shell.IsShown and GW.Shell.IsShown()
        if shown then
            -- Already open: a Toggle* that just re-showed native
            -- wants AfterNativeToggle to close Guild Gate.
            consumedByShow = false
        else
            if GW.Shell.ShowNow then GW.Shell.ShowNow() end
            consumedByShow = true
        end
    end
    inNativeRedirect = false
end

local function hookFrameOnShow(name, kind)
    local f = _G[name]
    if type(f) ~= "table" then return false end
    if nativeShowHooked[name] == f then return true end
    local any = false
    if f.HookScript then
        local ok = pcall(f.HookScript, f, "OnShow", function()
            Compat.OnNativeFrameShown(name, kind)
        end)
        if ok then
            any = true
            hookedNames[#hookedNames + 1] = "OnShow:" .. name
        end
    end
    -- hooksecurefunc on Show is a second net, for a client that
    -- fires Show without a lasting OnShow script we can hook.
    if isfn(hooksecurefunc) and type(f.Show) == "function" then
        local ok = pcall(hooksecurefunc, f, "Show", function()
            Compat.OnNativeFrameShown(name, kind)
        end)
        if ok then
            any = true
            hookedNames[#hookedNames + 1] = "Show:" .. name
        end
    end
    if any then nativeShowHooked[name] = f end
    return any
end

local function hookFriendsGuildTabButtons()
    local idx = Compat.FriendsGuildTabIndex()
    local names = {
        "FriendsFrameTab" .. tostring(idx),
        "FriendsFrameGuildTab",
        "FriendsTab" .. tostring(idx),
    }
    local i
    for i = 1, #names do
        local name = names[i]
        local b = _G[name]
        if type(b) == "table" and b.HookScript and not tabClickHooked[name] then
            local ok = pcall(b.HookScript, b, "OnClick", function()
                if Compat.IsFriendsGuildTab() then
                    Compat.OnNativeFrameShown("FriendsFrame", "friends")
                end
            end)
            if ok then
                tabClickHooked[name] = true
                hookedNames[#hookedNames + 1] = "tab:" .. name
            end
        end
    end
end

function Compat.InstallNativeFrameWatch()
    hookFrameOnShow("GuildFrame", "guild")
    hookFrameOnShow("CommunitiesFrame", "communities")
    hookFriendsGuildTabButtons()
    if not showPanelHooked and isfn(hooksecurefunc) and isfn(_G.ShowUIPanel) then
        local ok = pcall(hooksecurefunc, "ShowUIPanel", function(frame)
            if type(frame) ~= "table" then return end
            local n = frame.GetName and frame:GetName()
            if frame == _G.GuildFrame or n == "GuildFrame" then
                Compat.OnNativeFrameShown("GuildFrame", "guild")
            elseif frame == _G.CommunitiesFrame or n == "CommunitiesFrame" then
                Compat.OnNativeFrameShown("CommunitiesFrame", "communities")
            end
        end)
        if ok then
            showPanelHooked = true
            hookedNames[#hookedNames + 1] = "ShowUIPanel"
        end
    end
    if GW.Events and GW.Events.On and not nativeWatch then
        nativeWatch = true
        GW.Events.On("ADDON_LOADED", function()
            Compat.InstallNativeFrameWatch()
        end, "native-watch")
    end
end

local function hookAllTogglesAndMicros()
    local any = false
    local i
    for i = 1, #TOGGLE_HOOKS do
        if tryHook(TOGGLE_HOOKS[i]) then any = true end
    end
    for i = 1, #MICRO_ALWAYS do
        if hookMicro(MICRO_ALWAYS[i]) then any = true end
    end
    return any
end

function Compat.InstallGuildKeyHook()
    -- Retry on login because native guild controls can load late.
    -- tryHook / hookMicro are themselves no-ops if already hooked.
    local any = hookAllTogglesAndMicros()
    Compat.EnsureGuildKeyButton()
    Compat.InstallNativeFrameWatch()
    if not hookInstalled then
        hookInstalled = true
        if GW.Caps then
            GW.Caps.GuildReplaceHook = any or true
        end
        if GW.Events and GW.Events.On and not bindingsWatch then
            bindingsWatch = true
            -- Bindings may not be ready at the first PLAYER_LOGIN
            -- pass, and UPDATE_BINDINGS may already have fired before
            -- we registered. Re-apply on all three, out of combat.
            GW.Events.On("UPDATE_BINDINGS", function()
                if applyingOverride then return end
                Compat.NoteBindEvent("UPDATE_BINDINGS")
                -- Re-apply only if J is not already GUILDGATE_TOGGLE.
                Compat.ScheduleGuildKeyRefresh("UPDATE_BINDINGS")
            end, "guild-key")
            GW.Events.On("PLAYER_LOGIN", function()
                hookAllTogglesAndMicros()
                Compat.NoteBindEvent("PLAYER_LOGIN")
                Compat.ScheduleGuildKeyRefresh("PLAYER_LOGIN")
            end, "guild-key")
            GW.Events.On("PLAYER_ENTERING_WORLD", function()
                hookAllTogglesAndMicros()
                Compat.NoteBindEvent("PLAYER_ENTERING_WORLD")
                Compat.ScheduleGuildKeyRefresh("PLAYER_ENTERING_WORLD")
            end, "guild-key")
            -- Apply once after combat if the login (or a bindings change)
            -- was deferred. FlushQueuedUI also calls Refresh, which
            -- no-ops when J is already ours.
            GW.Events.On("PLAYER_REGEN_ENABLED", function()
                if pendingOverride then
                    Compat.NoteBindEvent("PLAYER_REGEN_ENABLED")
                    Compat.RefreshGuildKeyOverride("PLAYER_REGEN_ENABLED")
                end
            end, "guild-key")
        end
    end
    Compat.InstallNativeFrameWatch()
    Compat.RefreshGuildKeyOverride("install")
    return hookInstalled
end

function Compat.SetGuildKeyHookEnabled(enabled)
    -- Replacement is always on (0.1.0-alpha.17). The argument is
    -- ignored so a leftover Settings caller or a /gg reset cannot
    -- turn the hook off. The flag itself is not protected.
    hookEnabled = true
    Compat.InstallGuildKeyHook()
    return true
end

function Compat.IsGuildKeyHookEnabled()
    return hookEnabled
end

-- Named function kept for a key-binding click and /click use.
function _G.GuildWaystation_ToggleFromKey()
    notePath("named-fn")
    if GW.Toggle then GW.Toggle() end
end

------------------------------------------------------------------------
-- Format helpers that do not depend on client APIs failing
------------------------------------------------------------------------

------------------------------------------------------------------------
-- Guild tabard / emblem. Every client API is tried and fails soft.
-- The UI layers background, border and emblem with their colors.
-- If no API is present, or the guild has no tabard, the caller shows
-- the bundled LITA 9-loop rosette (a copy of Questing Gate's title
-- crest) — never a made-up guild symbol.
------------------------------------------------------------------------

local function textureIsSet(tex)
    if type(tex) ~= "table" or not tex.GetTexture then return false end
    local ok, v = pcall(tex.GetTexture, tex)
    if not ok or v == nil or v == "" or v == 0 or v == false then return false end
    return true
end

local function looksLikeFile(v)
    if type(v) == "string" and v ~= "" then return true end
    -- File IDs are large integers. Colours are 0–1; style indexes are small.
    if type(v) == "number" and v > 32 and v == math.floor(v) then return true end
    return false
end

local function looksLikeColor(a, b, c)
    if type(a) == "number" and type(b) == "number" and type(c) == "number" then
        if a >= 0 and a <= 1 and b >= 0 and b <= 1 and c >= 0 and c <= 1 then
            return true
        end
    end
    return false
end

local function colorFrom(v, g, b, a)
    if type(v) == "table" then
        local r = v.r or v.R or v[1]
        local gg = v.g or v.G or v[2]
        local bb = v.b or v.B or v[3]
        local aa = v.a or v.A or v[4] or 1
        if type(r) == "number" and type(gg) == "number" and type(bb) == "number" then
            return { r, gg, bb, aa }
        end
        if type(v.GetRGB) == "function" then
            local ok, r2, g2, b2 = pcall(v.GetRGB, v)
            if ok and type(r2) == "number" then return { r2, g2, b2, 1 } end
        end
    end
    if looksLikeColor(v, g, b) then
        return { v, g, b, a or 1 }
    end
    return nil
end

local function take(fn, ...)
    if not isfn(fn) then return nil end
    -- Capture up to 12 returns without depending on table.pack (Lua 5.1).
    local ok, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = pcall(fn, ...)
    if not ok then return nil end
    if a1 == nil and a2 == nil and a3 == nil then return nil end
    return { a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 }
end

local function parseTabardReturns(a, source)
    if type(a) ~= "table" then return nil end
    -- A single GuildTabardInfo table (C_GuildInfo).
    local first = a[1]
    if type(first) == "table" and (first.emblemFileID or first.backgroundFileID
        or first.emblemFile or first.backgroundFile or first.backgroundColor
        or first.EmblemFileID) then
        local t = first
        local info = { available = true, source = source or "C_GuildInfo.GetGuildTabardInfo" }
        info.backgroundFile = t.backgroundFileID or t.backgroundFile or t.BackgroundFileID
        info.borderFile = t.borderFileID or t.borderFile or t.emblemBorderFileID or t.BorderFileID
        info.emblemFile = t.emblemFileID or t.emblemFile or t.EmblemFileID
        info.backgroundColor = colorFrom(t.backgroundColor or t.BackgroundColor)
        info.borderColor = colorFrom(t.borderColor or t.emblemBorderColor or t.BorderColor)
        info.emblemColor = colorFrom(t.emblemColor or t.EmblemColor)
        if looksLikeFile(info.backgroundFile) or looksLikeFile(info.emblemFile) or looksLikeFile(info.borderFile) then
            return info
        end
    end

    -- 12-value form: emblem RGB + file, border RGB + file, background RGB + file
    -- (one documented GetGuildLogoInfo shape).
    if looksLikeColor(a[1], a[2], a[3]) and looksLikeFile(a[4]) then
        local info = { available = true, source = source or "GetGuildLogoInfo" }
        info.emblemColor = colorFrom(a[1], a[2], a[3])
        info.emblemFile = a[4]
        if looksLikeColor(a[5], a[6], a[7]) then info.borderColor = colorFrom(a[5], a[6], a[7]) end
        if looksLikeFile(a[8]) then info.borderFile = a[8] end
        if looksLikeColor(a[9], a[10], a[11]) then info.backgroundColor = colorFrom(a[9], a[10], a[11]) end
        if looksLikeFile(a[12]) then info.backgroundFile = a[12] end
        return info
    end

    -- Six file names: background upper/lower, emblem upper/lower, border upper/lower.
    -- For a 2D banner we use the upper half of each pair.
    if looksLikeFile(a[1]) and looksLikeFile(a[2]) and looksLikeFile(a[3])
        and looksLikeFile(a[4]) then
        local info = { available = true, source = source or "GetGuildTabardFileNames" }
        info.backgroundFile = a[1]
        info.backgroundFileLower = a[2]
        info.emblemFile = a[3]
        info.emblemFileLower = a[4]
        info.borderFile = a[5]
        info.borderFileLower = a[6]
        return info
    end

    -- Three files, optionally with colours after.
    if looksLikeFile(a[1]) and looksLikeFile(a[2]) then
        local info = { available = true, source = source or "GetGuildTabardFiles" }
        info.backgroundFile = a[1]
        info.emblemFile = a[2]
        if looksLikeFile(a[3]) then
            info.borderFile = a[3]
        elseif colorFrom(a[3]) then
            info.emblemColor = colorFrom(a[3])
        end
        if looksLikeFile(a[4]) then info.borderFile = a[4] end
        if colorFrom(a[4]) then info.borderColor = colorFrom(a[4]) end
        if colorFrom(a[5]) then info.borderColor = info.borderColor or colorFrom(a[5]) end
        return info
    end

    return nil
end

function Compat.GetGuildTabard()
    local info = { available = false }
    info.canSetSmall = isfn(SetSmallGuildTabardTextures)
    info.canSetLarge = isfn(SetLargeGuildTabardTextures)
    if not Compat.IsInGuild() then
        info.reason = "no-guild"
        return info
    end

    local parsed

    if Compat.HasNS("C_GuildInfo", "GetGuildTabardInfo") then
        parsed = parseTabardReturns(take(C_GuildInfo.GetGuildTabardInfo, "player"), "C_GuildInfo.GetGuildTabardInfo")
        if not parsed then
            parsed = parseTabardReturns(take(C_GuildInfo.GetGuildTabardInfo), "C_GuildInfo.GetGuildTabardInfo")
        end
    end
    if not parsed and isfn(GetGuildLogoInfo) then
        parsed = parseTabardReturns(take(GetGuildLogoInfo), "GetGuildLogoInfo")
    end
    if not parsed and isfn(GetGuildTabardFileNames) then
        parsed = parseTabardReturns(take(GetGuildTabardFileNames), "GetGuildTabardFileNames")
    end
    if not parsed and isfn(GetGuildTabardFiles) then
        parsed = parseTabardReturns(take(GetGuildTabardFiles), "GetGuildTabardFiles")
    end

    if parsed then
        parsed.canSetSmall = info.canSetSmall
        parsed.canSetLarge = info.canSetLarge
        return parsed
    end

    -- The Set* helpers can still apply a tabard even when we cannot
    -- read the files ourselves. The caller will try them and fall back
    -- if they set nothing.
    if info.canSetSmall or info.canSetLarge then
        info.available = true
        info.source = "SetGuildTabardTextures"
        info.reason = "apply-only"
        return info
    end

    info.reason = "unavailable"
    return info
end

local function applyFile(tex, file, color)
    if type(tex) ~= "table" then return false end
    local set = false
    if looksLikeFile(file) and tex.SetTexture then
        local ok = pcall(tex.SetTexture, tex, file)
        if ok then set = true end
    end
    if color and tex.SetVertexColor then
        pcall(tex.SetVertexColor, tex, color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1)
    end
    return set
end

local function clearTex(tex)
    if type(tex) ~= "table" or not tex.SetTexture then return end
    -- Empty string, then 0: some clients reject nil. pcall either way.
    if not pcall(tex.SetTexture, tex, "") then
        pcall(tex.SetTexture, tex, 0)
    end
    if tex.SetVertexColor then
        pcall(tex.SetVertexColor, tex, 1, 1, 1, 1)
    end
end

function Compat.ApplyGuildTabard(emblemTex, backgroundTex, borderTex, opts)
    -- Prefer Blizzard's own helpers (they set files and vertex colours
    -- on the Texture objects we pass). Never assign to protected frames.
    opts = opts or {}
    if not Compat.IsInGuild() then
        return false, "no-guild"
    end

    -- Drop any previous paint so a failed helper cannot look successful
    -- because leftover files are still on the textures.
    clearTex(emblemTex)
    clearTex(backgroundTex)
    clearTex(borderTex)

    local function tryHelper(fn, ...)
        if not isfn(fn) then return false end
        -- Clear previous vertex colour so a failed call cannot leave a stain.
        local ok = pcall(fn, ...)
        if not ok then return false end
        return textureIsSet(emblemTex) or textureIsSet(backgroundTex) or textureIsSet(borderTex)
    end

    local kind = opts.kind or "small"
    if kind == "large" or kind == "crest" or kind == "header" or kind == "hanging" then
        if tryHelper(SetLargeGuildTabardTextures, "player", emblemTex, backgroundTex, borderTex) then
            return true, "SetLargeGuildTabardTextures"
        end
        if tryHelper(SetLargeGuildTabardTextures, nil, emblemTex, backgroundTex, borderTex) then
            return true, "SetLargeGuildTabardTextures"
        end
    end
    if tryHelper(SetSmallGuildTabardTextures, "player", emblemTex, backgroundTex, borderTex) then
        return true, "SetSmallGuildTabardTextures"
    end
    if tryHelper(SetSmallGuildTabardTextures, nil, emblemTex, backgroundTex, borderTex) then
        return true, "SetSmallGuildTabardTextures"
    end
    -- A documented 5-argument form: unit, main, icon, background, border.
    if tryHelper(SetSmallGuildTabardTextures, "player", emblemTex, emblemTex, backgroundTex, borderTex) then
        return true, "SetSmallGuildTabardTextures"
    end
    if kind == "small" then
        if tryHelper(SetLargeGuildTabardTextures, "player", emblemTex, backgroundTex, borderTex) then
            return true, "SetLargeGuildTabardTextures"
        end
    end

    local info = Compat.GetGuildTabard()
    if not info or not (info.backgroundFile or info.emblemFile or info.borderFile) then
        return false, (info and info.reason) or "unavailable"
    end
    local any = false
    if applyFile(backgroundTex, info.backgroundFile, info.backgroundColor) then any = true end
    if applyFile(borderTex, info.borderFile, info.borderColor) then any = true end
    if applyFile(emblemTex, info.emblemFile, info.emblemColor) then any = true end
    if any or textureIsSet(emblemTex) or textureIsSet(backgroundTex) then
        return true, info.source or "manual"
    end
    return false, "empty"
end

function Compat.HasGuildTabard()
    local info = Compat.GetGuildTabard()
    return info and info.available and true or false
end

------------------------------------------------------------------------
-- Format helpers that do not depend on client APIs failing
------------------------------------------------------------------------

function Compat.FormatLastOnline(mem)
    if not mem then return nil end
    if mem.online then return nil end
    local y, m, d, h = mem.lastOnlineYears, mem.lastOnlineMonths, mem.lastOnlineDays, mem.lastOnlineHours
    if y == nil and m == nil and d == nil and h == nil then return nil end
    y, m, d, h = Compat.Num(y) or 0, Compat.Num(m) or 0, Compat.Num(d) or 0, Compat.Num(h) or 0
    if y > 0 then return y .. " year" .. (y > 1 and "s" or "") .. " ago" end
    if m > 0 then return m .. " month" .. (m > 1 and "s" or "") .. " ago" end
    if d > 0 then return d .. " day" .. (d > 1 and "s" or "") .. " ago" end
    if h > 0 then return h .. " hour" .. (h > 1 and "s" or "") .. " ago" end
    return "recently"
end

function Compat.ClassColor(classFile)
    -- Use RAID_CLASS_COLORS when the client has it; otherwise white.
    -- We never use grey as a fallback.
    classFile = Compat.Plain(classFile)
    if type(classFile) == "string" and istable(RAID_CLASS_COLORS) then
        local c = RAID_CLASS_COLORS[classFile] or RAID_CLASS_COLORS[string.upper(classFile)]
        if c and c.r and c.g and c.b then
            return c.r, c.g, c.b
        end
    end
    return 1, 1, 1
end


-- 0.1.0-alpha.38: one guild chat line, only from a button press (the
-- greeter's Say welcome). Plain text, at most 255 bytes.
function Compat.SendGuildChat(text)
    if Compat.InCombat() then return false, "combat" end
    text = Compat.Plain(text)
    if type(text) ~= "string" or text == "" then return false, "empty" end
    if #text > 255 then text = text:sub(1, 255) end
    if not Compat.IsInGuild() then return false, "no-guild" end
    local send = rawget(_G, "SendChatMessage")
    if C_ChatInfo and isfn(C_ChatInfo.SendChatMessage) then send = C_ChatInfo.SendChatMessage end
    if not isfn(send) then return false, "unavailable" end
    local ok, result = pcall(send, text, "GUILD")
    if not ok or result == false then return false, "unavailable" end
    return true
end
