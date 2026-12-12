local _, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Picker = {}
GW.TemplatePicker = Picker
local C, Theme = GW.Components, GW.Theme
local panel
local PAGE = 8

local function build()
    if panel then return end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(700, 478)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetFrameLevel then f:SetFrameLevel(120) end
    GW.Lita.SanctumDialog(f, 20, 80)
    panel = f
    local L = GW.L or {}
    local title = C.Label(f, L.TPL_CHOOSE or "Choose template", "title", Theme.Color.gold)
    title:SetPoint("TOPLEFT", 24, -20)
    local hint = C.Label(f, L.TPL_HINT or "Pick an activity. Its title, size, level range and role targets fill the editor.", "help", Theme.Color.white)
    hint:SetPoint("TOPLEFT", 24, -52)
    hint:SetWidth(652)
    f.rows = {}
    for i = 1, PAGE do
        local row = C.Button(f, "", 556, 37, function(b)
            local t = GW.Data.Templates.Get(b._id)
            if t and f._choose then f._choose(t) end
            f:Hide()
        end, "blue")
        row:SetPoint("TOPLEFT", 24, -82 - (i - 1) * 40)
        f.rows[i] = row
        f.del = f.del or {}
        local del = C.Button(f, L.TPL_REMOVE or "Remove", 88, 37, function(b)
            GW.Data.Templates.Delete(b._id)
            Picker.Refresh()
        end, "crimson")
        del:SetPoint("LEFT", row, "RIGHT", 8, 0)
        f.del[i] = del
    end
    f.prev = C.Button(f, L.PREV or "Prev", 78, 26, function()
        f.page = math.max(1, f.page - 1); Picker.Refresh()
    end)
    f.prev:SetPoint("BOTTOMLEFT", 24, 22)
    f.next = C.Button(f, L.NEXT or "Next", 78, 26, function()
        f.page = f.page + 1; Picker.Refresh()
    end)
    f.next:SetPoint("LEFT", f.prev, "RIGHT", 8, 0)
    f.count = C.Label(f, "", "help", Theme.Color.gold)
    f.count:SetPoint("LEFT", f.next, "RIGHT", 12, 0)
    f.close = C.Button(f, L.CANCEL or "Cancel", 100, 26, function() f:Hide() end)
    f.close:SetPoint("BOTTOMRIGHT", -24, 22)
    f:Hide()
end

function Picker.Refresh()
    local f = panel
    if not f then return end
    local all = GW.Data.Templates.All()
    local pages = math.max(1, math.ceil(#all / PAGE))
    f.page = math.max(1, math.min(pages, f.page or 1))
    for i = 1, PAGE do
        local t = all[(f.page - 1) * PAGE + i]
        local b = f.rows[i]
        if t then
            b._id = t.id
            b:SetLabel((t.own and ((GW.L and GW.L.TPL_YOURS) or "Yours:") .. " " or "") .. t.title .. "   ·   " .. GW.Data.Templates.Summary(t))
            C.SetShown(b, true)
            f.del[i]._id = t.id
            C.SetShown(f.del[i], t.own and true or false)
        else C.SetShown(b, false); C.SetShown(f.del[i], false) end
    end
    f.prev:SetEnabledLook(f.page > 1)
    f.next:SetEnabledLook(f.page < pages)
    Theme.SetText(f.count, tostring(f.page) .. " / " .. tostring(pages), "help")
end

function Picker.Show(choose)
    build()
    panel._choose = choose
    panel.page = 1
    Picker.Refresh()
    panel:Show()
end

function Picker.UI() return panel end
