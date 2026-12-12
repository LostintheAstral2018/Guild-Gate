-- Lazy Guild Hall. No timers, native windows or work while closed.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local H, C, Theme = {}, GW.Components, GW.Theme
GW.GuildHall = H
local function D() return GW.Data end
local function panel(f)
    GW.Lita.PaintInset(f)
    if GW.Lita.HomePanel then GW.Lita.HomePanel(f, 18) end
end
local function label(f, text, x, y, w, h, style)
    local l = C.Label(f, text, style or "body", Theme.Color.gold)
    l:SetPoint("TOPLEFT", x, -y); l:SetSize(w, h)
    if l.SetWordWrap then l:SetWordWrap(true) end
    if l.SetJustifyV then l:SetJustifyV("TOP") end
    if l.SetJustifyH then l:SetJustifyH("LEFT") end
    return l
end
local function button(f, text, x, y, w, fn)
    local b = C.Button(f, text, w, 26, fn, "purple"); b:SetPoint("TOPLEFT", x, -y); return b
end
local function officer() return GW.Permissions.IsOfficer() end
local function day(at)
    if not (at and GW.Time and GW.Time.LocalParts) then return "" end
    local p=GW.Time.LocalParts(at); return string.format("%s %d, %d",GW.Time.MonthShort(p.month),p.day,p.year)
end
-- View pills: id, label, shorter label used only when the row would not fit.
H.PILLS = { {"wall", "Trophy wall", "Trophies"}, {"projects", GW.L.HallProjects.tab, GW.L.HallProjects.tab}, {"volunteers", GW.L.HallVolunteers.tab, GW.L.HallVolunteers.tabShort}, {"members", "Member spotlight", "Spotlight"}, {"onboard", "Getting started", "Start here"},
    {"polls", "Polls", "Polls"}, {"mentors", "Mentors", "Mentors"}, {"recruit", "Recruiting", "Recruit"}, {"diplomacy", "Diplomacy", "Guild ties"} }
H.PILL_RIGHT = 850   -- the right edge of the Guild Hall's content panels
-- alpha.42: fit the six pills between the title and the panel edge at
-- every text size. Re-fit each pill to its label at the current size,
-- then use tighter gaps and, if still needed, the shorter labels.
function H.LayoutPills(ui)
    local scale = (Theme.GetTextScale and Theme.GetTextScale()) or 1
    ui.pillScale = scale
    local x0 = 12
    local width = ui.root:GetWidth() or 0
    if width <= 0 then width = 876 end
    local limit = math.min(H.PILL_RIGHT, width - 12)
    local function fit(useShort, gap)
        local x = x0
        for _, p in ipairs(ui.pills) do
            p:SetText(useShort and p._short or p._long)
            p._x = x; x = x + p:FittedWidth() + gap
        end
        return x - gap
    end
    local right, gap, short = fit(false, 8), 8, false
    if right > limit then gap = 5; right = fit(false, gap) end
    if right > limit then short = true; right = fit(true, gap) end
    if right > limit then right = fit(true, 4); gap = 4 end
    local compact = right > limit
    if not compact then right = fit(short, gap) end
    for _, p in ipairs(ui.pills) do
        if p.ClearAllPoints then p:ClearAllPoints() end
        p:SetPoint("TOPLEFT", p._x, -36)
        C.SetShown(p, not compact)
    end
    C.SetShown(ui.viewMenu, compact)
    if compact then
        for _, spec in ipairs(H.PILLS) do
            if spec[1] == ui.view then ui.viewMenu:SetSelected(spec[1], spec[2]); break end
        end
    end
    ui.pillWidth, ui.pillRight, ui.pillGap, ui.pillShort = width, right, gap, short
end

local function layoutTrophies(ui)
    local w, h = ui.root:GetWidth() or 0, ui.root:GetHeight() or 0
    if w <= 0 then w = 876 end
    if h <= 0 then h = 508 end
    local review = w >= 740 and h >= 420
    local columns = review and 3 or (w >= 640 and 3 or 2)
    local rows = h >= 365 and 2 or 1
    local insideW = w - (review and 308 or 38)
    local width = math.floor((insideW - (columns - 1) * 10) / columns)
    local height = math.min(158, math.floor((h - 186 - (rows - 1) * 12) / rows))
    for i, tile in ipairs(ui.wallRows) do
        tile:ClearAllPoints()
        tile:SetPoint("TOPLEFT", 20 + ((i - 1) % columns) * (width + 10),
            -114 - math.floor((i - 1) / columns) * (height + 12))
        tile:SetSize(width, height)
    end
    ui.wallSummary:ClearAllPoints()
    ui.wallSummary:SetPoint("TOPRIGHT", -10, -75)
    ui.wallSummary:SetSize(264, math.min(h - 130, 328))
    ui.wallTray:ClearAllPoints()
    ui.wallTray:SetPoint("TOPLEFT", 10, -72)
    ui.wallTray:SetPoint("BOTTOMRIGHT", review and -285 or -10, 62)
    ui.wallReview = review
    return columns * rows
end
local function build(ui)
    if ui.built then return end
    ui.built = true
    local f = ui.root
    local ico=f:CreateTexture(nil,"ARTWORK"); ico:SetSize(20,20); ico:SetTexture(Theme.Icon("nav_hall")); ico:SetPoint("TOPLEFT",4,-6)
    ui.hallTitle = label(f, (GW.L and GW.L.NAV_HALL) or (GW.L.UI_CBC32C8ADC14 or "Guild Hall"), 30, 6, 150, 24, "section")
    if ui.hallTitle.SetWordWrap then ui.hallTitle:SetWordWrap(false) end
    ui.pills = {}
    for _, v in ipairs(H.PILLS) do
        local id = v[1]
        local p = C.FilterPill(f, v[2], function() H.SetView(ui, id) end)
        p._id = id; p._long, p._short = v[2], v[3]; ui.pills[#ui.pills + 1] = p
    end
    ui.viewMenu = C.Dropdown(f, 174, function()
        local opts = {}
        for _, spec in ipairs(H.PILLS) do opts[#opts + 1] = { id = spec[1], label = spec[2] } end
        return opts
    end, function(id) H.SetView(ui, id) end)
    ui.viewMenu:SetPoint("TOPLEFT", 12, -36)
    H.LayoutPills(ui)
    ui.frames = {}
    for _, id in ipairs({"wall", "members", "onboard"}) do
        local p = CreateFrame("Frame", nil, f); p:SetAllPoints(); ui.frames[id] = p
    end
    local w = ui.frames.wall
    ui.wallTray = CreateFrame("Frame", nil, w)
    panel(ui.wallTray)
    local cup = ui.wallTray:CreateTexture(nil, "ARTWORK")
    cup:SetTexture(Theme.Icon("trophy_cup")); cup:SetSize(22,22); cup:SetPoint("TOPLEFT", 16, -12)
    local wallTitle = label(ui.wallTray, (GW.L.UI_3719BC57CA23 or "Trophy wall"), 47, 14, 250, 24, "section")
    local wallRule = Theme.GiltRule(ui.wallTray, 2, "ARTWORK", 1)
    wallRule:SetPoint("TOPLEFT", 14, -39); wallRule:SetPoint("TOPRIGHT", -14, -39)
    ui.wallHelp = label(w, (GW.L.UI_E6B5E966F661 or "Guild milestones and officer trophies."), 430, 8, 420, 20, "help")
    ui.wallRows = {}
    for i = 1, 6 do
        local r = CreateFrame("Frame", nil, w)
        panel(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(62, 49)
        r.icon:SetPoint("TOP", 0, -6)
        r.title = label(r, "", 0, 56, 120, 20, "section")
        r.title:ClearAllPoints()
        r.title:SetPoint("TOPLEFT", 12, -56)
        r.title:SetPoint("TOPRIGHT", -12, -56)
        r.title:SetJustifyH("CENTER")
        r.title:SetWordWrap(false)
        r.desc = label(r, "", 0, 79, 120, 30, "help")
        r.desc:ClearAllPoints()
        r.desc:SetPoint("TOPLEFT", 12, -78)
        r.desc:SetPoint("TOPRIGHT", -12, -78)
        r.desc:SetJustifyH("CENTER")
        if r.desc.SetMaxLines then r.desc:SetMaxLines(2) end
        r.when = label(r, "", 0, 107, 120, 18, "help")
        r.when:ClearAllPoints()
        r.when:SetPoint("BOTTOMLEFT", 10, 8)
        r.when:SetPoint("BOTTOMRIGHT", -10, 8)
        r.when:SetJustifyH("CENTER")
        r.when:SetWordWrap(false)
        r.remove = button(r, "Remove", 0, 0, 82, function()
            if r.hit then D().Trophies.Remove(r.hit.id); H.Refresh(ui) end
        end)
        r.remove:ClearAllPoints()
        r.remove:SetPoint("BOTTOM", 0, 5)
        ui.wallRows[i] = r
    end
    ui.wallSummary = CreateFrame("Frame", nil, w)
    local spotCard = CreateFrame("Frame", nil, ui.wallSummary)
    spotCard:SetPoint("TOPLEFT", 0, 0); spotCard:SetPoint("TOPRIGHT", 0, 0); spotCard:SetHeight(151)
    panel(spotCard)
    local spotlight = spotCard:CreateTexture(nil, "ARTWORK")
    spotlight:SetTexture(Theme.Icon("trophy_star")); spotlight:SetSize(22, 22); spotlight:SetPoint("TOPLEFT", 16, -14)
    label(spotCard, (GW.L.UI_F17A8AC5C95E or "Member spotlight"), 45, 15, 204, 23, "section")
    ui.wallSpotName = label(spotCard, "", 17, 49, 230, 24, "label")
    ui.wallSpotNote = label(spotCard, "", 17, 75, 230, 42, "help")
    local more = button(spotCard, "View spotlight", 17, 112, 152, function() H.SetView(ui, "members") end)
    C.SetTooltip(more, (GW.L.UI_53071F10CA4F or "See the member spotlight, join anniversaries, and recent newcomers."))
    local annCard = CreateFrame("Frame", nil, ui.wallSummary)
    annCard:SetPoint("TOPLEFT", 0, -159); annCard:SetPoint("BOTTOMRIGHT", 0, 0)
    panel(annCard)
    local candle = annCard:CreateTexture(nil, "ARTWORK")
    candle:SetTexture(Theme.Icon("anniv_candle")); candle:SetSize(22, 22); candle:SetPoint("TOPLEFT", 16, -14)
    label(annCard, (GW.L.UI_779D727539A5 or "Join anniversaries"), 45, 16, 204, 24, "section")
    ui.wallAnniversaries = label(annCard, "", 17, 51, 230, 68, "help")
    ui.prev = button(w,"Previous",8,440,110,function() ui.page=math.max(1,ui.page-1); H.Refresh(ui) end)
    ui.next = button(w,"Next",126,440,110,function() ui.page=ui.page+1; H.Refresh(ui) end)
    ui.pageText = label(w,"",245,444,400,22,"help")
    ui.award = button(w,"Award trophy",690,440,160,function() ui.editAward = not ui.editAward; H.Refresh(ui) end)
    for control, point in pairs({[ui.prev] = 8, [ui.next] = 126, [ui.pageText] = 245}) do
        control:ClearAllPoints()
        control:SetPoint("BOTTOMLEFT", point, 36)
    end
    ui.award:ClearAllPoints()
    ui.award:SetPoint("BOTTOMRIGHT", -12, 36)
    local ed = CreateFrame("Frame", nil, w); ed:SetPoint("TOPLEFT",0,-74); ed:SetSize(858,360); panel(ed); ui.awardEditor=ed
    label(ed,(GW.L.UI_86ECAF7C6165 or "An officer trophy celebrates something the whole guild did together."),40,18,760,26,"section")
    label(ed,(GW.L.UI_768E0C1C6957 or "Title"),40,58,80,24); ui.awardTitle=C.EditBox(ed,650,26,40); ui.awardTitle:SetPoint("TOPLEFT",120,-54)
    label(ed,(GW.L.UI_2C924E308820 or "Note"),40,98,80,24); ui.awardNote=C.EditBox(ed,650,26,80); ui.awardNote:SetPoint("TOPLEFT",120,-94)
    label(ed,(GW.L.UI_33082EDABB4E or "Emblem"),40,140,80,24); ui.iconPills={}; local ix=120
    for _,id in ipairs(D().Trophies.ICONS) do
        local p=C.FilterPill(ed,(id:gsub("^%l",string.upper)),function() ui.icon=id; H.Refresh(ui) end); p:SetPoint("TOPLEFT",ix,-137); ix=ix+p:FittedWidth()+8; p._id=id; ui.iconPills[#ui.iconPills+1]=p
    end
    ui.iconPreview=ed:CreateTexture(nil,"ARTWORK"); ui.iconPreview:SetSize(40,40); ui.iconPreview:SetPoint("TOPLEFT",ix+10,-131)
    button(ed,"Save and share",120,195,180,function()
        local ok,why=D().Trophies.Award({title=ui.awardTitle:GetText(),note=ui.awardNote:GetText(),icon=ui.icon})
        ui.msg=ok and "Trophy shared." or ("Could not save: "..tostring(why)); if ok then ui.editAward=false end; H.Refresh(ui)
    end)
    button(ed,"Cancel",310,195,110,function() ui.editAward=false; H.Refresh(ui) end)

    local m=ui.frames.members
    local sp=CreateFrame("Frame",nil,m); sp:SetPoint("TOPLEFT",4,-68); sp:SetSize(430,392); panel(sp); ui.spotPanel=sp
    local sico=sp:CreateTexture(nil,"ARTWORK"); sico:SetSize(22,22); sico:SetTexture(Theme.Icon("trophy_star")); sico:SetPoint("TOPLEFT",16,-14)
    label(sp,(GW.L.UI_F17A8AC5C95E or "Member spotlight"),46,16,360,22,"section")
    ui.spotClass=sp:CreateTexture(nil,"ARTWORK"); ui.spotClass:SetSize(56,56); ui.spotClass:SetPoint("TOPLEFT",18,-54)
    ui.spot=label(sp,"",86,62,330,26,"title"); ui.spotWhen=label(sp,"",86,90,330,20,"help")
    ui.spotNote=label(sp,"",20,124,392,110,"body")
    ui.spotPast=label(sp,"",20,262,392,70,"help")
    ui.editSpot=button(sp,"Choose spotlight",20,350,190,function() ui.editingSpot=not ui.editingSpot; local c=D().Spotlight.Current(); ui.spotName:SetText(c and c.name or ""); ui.spotEditNote:SetText(c and c.note or ""); H.Refresh(ui) end)
    local an=CreateFrame("Frame",nil,m); an:SetPoint("TOPLEFT",444,-68); an:SetSize(410,392); panel(an); ui.annPanel=an
    local aico=an:CreateTexture(nil,"ARTWORK"); aico:SetSize(22,22); aico:SetTexture(Theme.Icon("anniv_candle")); aico:SetPoint("TOPLEFT",16,-14)
    label(an,(GW.L.UI_779D727539A5 or "Join anniversaries"),46,16,340,22,"section")
    ui.annRows={}
    for i=1,5 do ui.annRows[i]=label(an,"",22,52+(i-1)*28,370,24,"body") end
    ui.annEmpty=label(an,"",22,52,370,60,"help")
    label(an,(GW.L.UI_3E5C16052122 or "New faces (last 30 days)"),22,206,370,22,"section")
    ui.recent=label(an,"",22,234,370,60,"body")
    label(an,(GW.L.UI_63AB0BDC32CA or "Shows join dates recorded by Guild Gate. Older dates may be missing."),22,330,370,40,"help")
    local se=CreateFrame("Frame",nil,m); se:SetPoint("TOPLEFT",4,-68); se:SetSize(850,392); panel(se); ui.spotEditor=se
    label(se,(GW.L.UI_8D8340D32752 or "Choose a guildmate to thank or celebrate. It's a highlight, never a ranking."),40,18,780,24,"section")
    label(se,(GW.L.UI_6853C98A6F43 or "Member"),40,62,80,24); ui.spotName=C.EditBox(se,460,26,48); ui.spotName:SetPoint("TOPLEFT",120,-58)
    button(se,"Suggest",596,58,130,function() ui.spotName:SetText(D().Spotlight.Suggest() or "") end)
    label(se,(GW.L.UI_2C924E308820 or "Note"),40,110,80,24); ui.spotEditNote=C.EditBox(se,606,26,110); ui.spotEditNote:SetPoint("TOPLEFT",120,-106)
    label(se,(GW.L.UI_535B121EDFF1 or "Suggest picks someone at random who hasn't been featured lately."),120,142,640,22,"help")
    button(se,"Save and share",120,190,180,function() local ok,why=D().Spotlight.Set(ui.spotName:GetText(),ui.spotEditNote:GetText()); ui.msg=ok and "Spotlight shared with the guild." or (why=="not-member" and "That name isn't in the guild roster." or tostring(why)); if ok then ui.editingSpot=false end; H.Refresh(ui) end)
    button(se,"Clear spotlight",310,190,160,function() D().Spotlight.Set("",""); ui.editingSpot=false; H.Refresh(ui) end)
    button(se,"Cancel",480,190,110,function() ui.editingSpot=false; H.Refresh(ui) end)

    local o=ui.frames.onboard
    ui.obHelp=label(o,(GW.L.UI_0E1BE117252A or "An optional welcome checklist from your officers. Your ticks stay private on this computer."),8,65,840,26,"help")
    ui.checks={}
    for i=1,8 do
        local r=CreateFrame("Frame",nil,o); r:SetSize(850,38); r:SetPoint("TOPLEFT",4,-91-(i-1)*38); panel(r)
        r.icon=r:CreateTexture(nil,"ARTWORK"); r.icon:SetSize(20,20); r.icon:SetPoint("TOPLEFT",30,-9)
        r.text=label(r,"",62,10,640,22,"body")
        r.btn=button(r,"Done",730,6,108,function()
            local O=D().Onboarding
            if ui.view~="onboard" or not r._step then return end
            -- A received checklist replaces the record before the view can repaint.
            if ui.onboardRecord~=O.Raw() or O.IsDone(r._step)~=r._done then
                H.Refresh(ui)
                return
            end
            O.SetDone(r._step,not r._done)
            H.Refresh(ui)
        end)
        r.Click=function() r.btn:Click() end
        r.GetText=function() return (r._done and "Done — " or "To do — ")..(r.text:GetText() or "") end
        ui.checks[i]=r
    end
    ui.progress=label(o,"",16,411,430,24,"help")
    ui.progressTrack = o:CreateTexture(nil, "ARTWORK")
    ui.progressTrack:SetPoint("LEFT", ui.progress, "RIGHT", 14, 0)
    ui.progressTrack:SetSize(236, 8)
    Theme.SetColorTexture(ui.progressTrack, {0.10, 0.05, 0.21}, 1)
    ui.progressFill = o:CreateTexture(nil, "OVERLAY")
    ui.progressFill:SetPoint("LEFT", ui.progressTrack, "LEFT")
    ui.progressFill:SetSize(1, 8)
    Theme.SetColorTexture(ui.progressFill, Theme.Color.amethystBright or Theme.Color.gold, 1)
    ui.hide=button(o,"",8,453,230,function() D().Onboarding.SetHidden(not D().Onboarding.Hidden()); H.Refresh(ui) end)
    ui.editList=button(o,"Edit checklist",660,453,190,function() ui.editingList=not ui.editingList; local l=D().Onboarding.Items(); for i=1,8 do ui.edits[i]:SetText(l[i] or "") end; H.Refresh(ui) end)
    local oe=CreateFrame("Frame",nil,o); oe:SetPoint("TOPLEFT",4,-68); oe:SetSize(850,392); panel(oe); ui.listEditor=oe
    label(oe,(GW.L.UI_C0450700756B or "Up to eight short, optional steps for new members. Empty rows are left out."),40,18,780,24,"section"); ui.edits={}
    for i=1,8 do
        label(oe,tostring(i),40,52+(i-1)*34,20,22,"help")
        local e=C.EditBox(oe,740,26,60); e:SetPoint("TOPLEFT",66,-48-(i-1)*34); ui.edits[i]=e
    end
    button(oe,"Save and share",66,334,180,function() local l={}; for i=1,8 do l[i]=ui.edits[i]:GetText() end; local ok,why=D().Onboarding.Save(l); ui.msg=ok and "Checklist shared with the guild." or tostring(why); if ok then ui.editingList=false end; H.Refresh(ui) end)
    button(oe,"Cancel",260,334,110,function() ui.editingList=false; H.Refresh(ui) end)
    ui.status=label(f,"",8,478,840,24,"help")
end
function H.Create(parent)
    local f=CreateFrame("Frame",nil,parent); f:SetAllPoints(); f.ui={root=f,view=(D().Onboarding.ShouldNudge() and "onboard" or "wall"),page=1,icon="cup"}; return f
end
function H.SetView(ui,id)
    if ui.ui then ui=ui.ui end
    ui.view=id; ui.msg=nil
    if ui.recCopy then ui.recCopy:Hide(); ui.recCopyMsg=nil end
    H.Refresh(ui)
end
function H.Refresh(ui)
    if ui and ui.ui then ui=ui.ui end
    if not ui or not ui.root:IsShown() then return end
    build(ui)
    H.LayoutPills(ui)
    for _,p in ipairs(ui.pills) do p:SetSelected(p._id==ui.view) end
    -- 0.1.0-alpha.41: Polls, Mentors and Recruiting are built on first use.
    local community=GW.Community and GW.Community.VIEWS[ui.view]
    if community then GW.Community.Ensure(ui,ui.view) end
    if ui.view=="diplomacy" and GW.Diplomacy then GW.Diplomacy.Ensure(ui) end
    if ui.view=="projects" then GW.Projects.Ensure(ui) end
    if ui.view=="volunteers" then GW.Volunteers.Ensure(ui) end
    for id,f in pairs(ui.frames) do C.SetShown(f,id==ui.view) end
    if ui.view=="projects" then GW.Projects.Refresh(ui); return end
    if ui.view=="volunteers" then GW.Volunteers.Refresh(ui); return end
    if ui.view=="diplomacy" and GW.Diplomacy then
        GW.Diplomacy.Refresh(ui)
        Theme.SetText(ui.status,GW.Diplomacy.SendStatus(ui) or ui.msg or (GW.L.UI_6BE885169380 or "Private notes stay here. Other guild contacts are confirmed by your officers, not verified by the game."),"help")
        return
    end
    if community then
        GW.Community.Refresh(ui,ui.view)
        Theme.SetText(ui.status,ui.msg or GW.Community.STATUS[ui.view],"help")
        return
    end
    local off=officer()
    if ui.view=="wall" then
        local fresh=D().Trophies.Evaluate()
        for _,a in ipairs(fresh) do
            local title=D().Trophies.Label(a.title)
            if GW.Print then GW.Print(string.format((GW.L and GW.L.HALL_EARNED_FMT) or (GW.L.UI_B142D389E5C5 or "Guild trophy earned: %s"),title)) end
        end
        local perPage = layoutTrophies(ui)
        local wall = D().Trophies.Wall()
        local pages = math.max(1, math.ceil(#wall / perPage))
        ui.page = math.max(1, math.min(pages, ui.page))
        C.SetShown(ui.wallTray, not ui.editAward)
        C.SetShown(ui.wallSummary, ui.wallReview and not ui.editAward)
        if ui.wallReview and not ui.editAward then
            local spot = D().Spotlight.Current()
            Theme.SetText(ui.wallSpotName, spot and spot.name or (GW.L.UI_FA6954E63665 or "No one featured yet"), "label")
            local note = spot and spot.note or ""
            if GW.Story and GW.Story.Show then note = GW.Story.Show(note) end
            Theme.SetText(ui.wallSpotNote, note, "help")
            local anniversaries = D().Spotlight.Anniversaries()
            local upcoming = {}
            for _, group in ipairs({anniversaries.today or {}, anniversaries.soon or {}}) do
                for _, entry in ipairs(group) do
                    if #upcoming < 3 then
                        local when = (entry.days or 0) == 0 and "today" or ("in " .. entry.days .. "d")
                        upcoming[#upcoming + 1] = string.format("%s · %dy · %s", entry.name, entry.years, when)
                    end
                end
            end
            Theme.SetText(ui.wallAnniversaries, #upcoming > 0 and table.concat(upcoming, "\n") or (GW.L.UI_CAA286C06C2E or "None coming up."), "help")
        end
        for i,r in ipairs(ui.wallRows) do
            local e = i <= perPage and wall[(ui.page - 1) * perPage + i] or nil
            C.SetShown(r, e ~= nil and not ui.editAward)
            if e then
                r.hit = e
                local icon = D().Trophies.ICON_FILE[e.icon]
                local relief = icon == "trophy_sword" and "approved_trophy_sword"
                    or icon == "trophy_banner" and "approved_trophy_tower"
                    or icon == "trophy_star" and "approved_trophy_laurel"
                r.icon:SetTexture(relief and Theme.Media(relief) or Theme.Icon(icon or "trophy_cup"))
                r.icon:SetAlpha(e.earned and 1 or .35)
                Theme.SetText(r.title,e.title,"section"); Theme.SetTextColor(r.title,e.earned and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.gold)
                Theme.SetText(r.desc,e.desc,"help")
                Theme.SetText(r.when,e.earned and ((e.by and (e.by..", ") or "")..day(e.earned)) or (GW.L.UI_4EBBD2BDF57D or "Still ahead"),"help")
                local canRemove = off and e.kind == "award"
                C.SetShown(r.remove, canRemove)
                C.SetShown(r.when, not canRemove and r:GetHeight() >= 134)
                C.SetShown(r.desc, r:GetHeight() >= (canRemove and 137 or 111))
            else
                r.hit = nil
            end
        end
        C.SetShown(ui.award,off and not ui.editAward); C.SetShown(ui.awardEditor,off and ui.editAward); C.SetShown(ui.pageText,not ui.editAward)
        if ui.iconPreview then ui.iconPreview:SetTexture(Theme.Icon(D().Trophies.ICON_FILE[ui.icon] or "trophy_cup")) end
        for _,p in ipairs(ui.iconPills) do p:SetSelected(p._id==ui.icon) end
        C.SetShown(ui.prev,ui.page>1 and not ui.editAward); C.SetShown(ui.next,ui.page<pages and not ui.editAward)
        local n,total=D().Trophies.EarnedCount(); Theme.SetText(ui.pageText,string.format((GW.L.UI_A520BAB651D9 or "Page %d of %d — %d of %d guild achievements earned"),ui.page,pages,n,total),"help")
    elseif ui.view=="members" then
        local editing=off and ui.editingSpot
        C.SetShown(ui.spotEditor,editing); C.SetShown(ui.spotPanel,not editing); C.SetShown(ui.annPanel,not editing)
        local s=D().Spotlight.Current()
        local mem=s and GW.Data.Members and GW.Data.Members.Get and GW.Data.Members.Get(s.name)
        Theme.SetText(ui.spot,s and s.name or (GW.L.UI_FA6954E63665 or "No one featured yet"),"title")
        if mem and mem.classFile then
            local r,g,bb=GW.Compat.ClassColor(mem.classFile); if r then ui.spot:SetTextColor(r,g,bb) end
            ui.spotClass:SetTexture(Theme.Icon("class_"..string.lower(mem.classFile))); ui.spotClass:SetAlpha(1)
        else
            ui.spotClass:SetTexture(Theme.Icon("trophy_star")); ui.spotClass:SetAlpha(s and 1 or .35)
        end
        Theme.SetText(ui.spotWhen,s and s.by and string.format((GW.L.UI_6A73FF1D3DB7 or "Chosen by %s, %s"),s.by,day(s.at)) or "","help")
        Theme.SetText(ui.spotNote,s and s.note or (GW.L.UI_9A84AD318CFD or "Officers can highlight a guildmate now and then, to say thanks or celebrate them."),"body")
        local h=D().Spotlight.History(); local past={}
        for i=1,math.min(4,#h) do past[#past+1]=h[i].name end
        Theme.SetText(ui.spotPast,#past>0 and ("Earlier spotlights: "..table.concat(past,", ")) or "","help")
        C.SetShown(ui.editSpot,off)
        local a=D().Spotlight.Anniversaries(); local rows={}
        for _,e in ipairs(a.today) do rows[#rows+1]=string.format((GW.L.UI_C87C55223836 or "%s — %d year%s today!"),e.name,e.years,e.years==1 and "" or "s") end
        for _,e in ipairs(a.soon) do rows[#rows+1]=string.format((GW.L.UI_EF4F2BB76F0B or "%s — %d year%s in %d day%s"),e.name,e.years,e.years==1 and "" or "s",e.days,e.days==1 and "" or "s") end
        for i,l in ipairs(ui.annRows) do
            Theme.SetText(l,rows[i] or "","body")
            if rows[i] then Theme.SetTextColor(l,(i<=#a.today) and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.white) end
        end
        Theme.SetText(ui.annEmpty,#rows==0 and (GW.L.UI_32D1F052D083 or "No anniversaries today or in the next 14 days.") or "","help")
        local rec={}; for i=1,math.min(5,#a.recent) do local e=a.recent[i]; rec[#rec+1]=string.format("%s (%s)",e.name,e.days==0 and "today" or (e.days==1 and "yesterday" or (e.days.." days ago"))) end
        Theme.SetText(ui.recent,#rec>0 and table.concat(rec,", ") or (GW.L.UI_8F73FB4FEDB1 or "None recorded yet."),"body")
    else
        local items=D().Onboarding.Items(); local editing=off and ui.editingList
        ui.onboardRecord=D().Onboarding.Raw()
        for i,r in ipairs(ui.checks) do
            r._step=not editing and items[i] or nil
            C.SetShown(r,r._step~=nil)
            if items[i] then
                local done=D().Onboarding.IsDone(items[i]); r._done=done
                Theme.SetText(r.text,items[i],"body"); Theme.SetTextColor(r.text,done and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.white)
                r.icon:SetTexture(Theme.Icon(done and "btn_check" or "tip_gem")); r.icon:SetAlpha(done and 1 or .45)
                r.btn:SetText(done and (GW.L.UI_39FC72124884 or "Undo") or (GW.L.UI_E9B450D14BC2 or "Done"))
            end
        end
        local n,total=D().Onboarding.Progress()
        Theme.SetText(ui.progress,editing and "" or (total>0 and string.format((GW.L.UI_805A515A4E15 or "%d of %d done. Your progress stays private."),n,total) or "Your officers haven't posted a checklist. Nothing is required."),"help")
        C.SetShown(ui.progressTrack, not editing and total > 0)
        C.SetShown(ui.progressFill, not editing and total > 0 and n > 0)
        if total > 0 then ui.progressFill:SetWidth(math.max(1, 236 * n / total)) end
        ui.hide:SetText(D().Onboarding.Hidden() and (GW.L.UI_763E3EB77F74 or "Show reminder") or (GW.L.UI_C20FB5A09411 or "Hide reminder"))
        C.SetShown(ui.hide,total>0 and not editing)
        C.SetShown(ui.editList,off and not editing); C.SetShown(ui.listEditor,editing); C.SetShown(ui.obHelp,not editing)
    end
    Theme.SetText(ui.status,ui.msg or (GW.L.UI_6512303B4B99 or "Guild-wide celebrations, not member scores. Nothing is granted in game."),"help")
end
