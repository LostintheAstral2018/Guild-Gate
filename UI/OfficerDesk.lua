-- Guild Gate — Week 16 officer workspace, lazy and event-driven.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local C, Theme = GW.Components, GW.Theme
local Desk = {}
GW.OfficerDesk = Desk
local function D() return GW.Data end
local function label(f,text,x,y,w,h,style)
    local l=C.Label(f,text,style or "body",Theme.Color.gold)
    l:SetPoint("TOPLEFT",x,-y); l:SetSize(w,h)
    if l.SetWordWrap then l:SetWordWrap(true) end
    if l.SetJustifyV then l:SetJustifyV("TOP") end
    if l.SetJustifyH then l:SetJustifyH("LEFT") end
    return l
end
local function button(f,text,x,y,w,fn,style)
    local b=C.Button(f,text,w,26,fn,style); b:SetPoint("TOPLEFT",x,-y); return b
end
local function inset(f,x,y,w,h)
    local p=CreateFrame("Frame",nil,f); p:SetPoint("TOPLEFT",x,-y); p:SetSize(w,h)
    GW.Lita.PaintInset(p)
    if GW.Lita.HomePanel then GW.Lita.HomePanel(p, 14)
    elseif GW.Lita.SanctumPanel then GW.Lita.SanctumPanel(p) end
    return p
end
local function deskHeading(parent, name, icon)
    local mark=parent:CreateTexture(nil,"ARTWORK")
    mark:SetPoint("TOPLEFT",10,-43); mark:SetSize(22,22)
    mark:SetTexture(Theme.Icon(icon))
    label(parent,name,42,43,310,25,"section")
    local rule=Theme.GiltRule(parent,4,"ARTWORK",0)
    rule:SetPoint("TOPLEFT",8,-69); rule:SetPoint("TOPRIGHT",-8,-69)
end
local function day(t)
    if not t or not GW.Time then return "" end
    local p=GW.Time.LocalParts(t); return string.format("%s %d, %d",GW.Time.MonthShort(p.month),p.day,p.year)
end
local function dayShort(t)
    if not t or not GW.Time then return "" end
    local p=GW.Time.LocalParts(t); return string.format("%s %d",GW.Time.MonthShort(p.month),p.day)
end
local function result(ui,ok,why,text)
    local reasons={officer="The game has not granted you officer permissions.",title="Give the task a short title.",missing="That activity or task is no longer here.",name="Enter a player name."}
    ui.deskMsg=ok and text or (reasons[why] or "Could not save that change.")
end
local function paint(ui) Desk.Refresh(ui) end
local function buildOverview(ui, root)
    deskHeading(root, "Officer Desk", "nav_officer")
    ui.overview = {}
    local sections = {
        {key="todo", title="Officer Task Board", destination="Open tasks"},
        {key="attendance", title="Event Attendance", destination="Open attendance"},
        {key="rules", title="Guild Rules", destination="Open guild rules"},
    }
    for i,spec in ipairs(sections) do
        local key = spec.key
        local card = inset(root, 4 + (i - 1) * 283, 84, 276, 337)
        label(card, spec.title, 18, 16, 240, 24, "section")
        local rule = Theme.GiltRule(card, 4, "ARTWORK", 1)
        rule:SetPoint("TOPLEFT", 15, -45); rule:SetPoint("TOPRIGHT", -15, -45)
        local rows = {}
        for row = 1,5 do
            local y = 58 + (row - 1) * 43
            local icon = card:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", 17, -y); icon:SetSize(16, 16)
            local text = label(card, "", 43, y, 212, 39, "body")
            rows[row] = {icon=icon, text=text}
        end
        local note = label(card, "", 22, 279, 232, 26, "help")
        if note.SetJustifyH then note:SetJustifyH("CENTER") end
        button(card, spec.destination, 24, 305, 228,
            function() Desk.SetView(ui, key) end, "purple")
        ui.overview[key] = {rows=rows, note=note}
    end
end

local function showOverviewRows(card, entries, empty)
    for i,row in ipairs(card.rows) do
        local entry = entries[i]
        C.SetShown(row.icon, entry ~= nil)
        C.SetShown(row.text, entry ~= nil or i == 1)
        Theme.SetText(row.text, entry and entry.text or empty, "body")
        if entry then row.icon:SetTexture(Theme.Icon(entry.icon)) end
    end
    Theme.SetText(card.note, #entries > #card.rows and (tostring(#entries) .. " total. Open to see all.") or "", "help")
end

local function refreshOverview(ui)
    local tasks = {}
    for _,task in ipairs(D().Todo.List()) do
        tasks[#tasks+1] = {
            text=task.title,
            icon=task.state == "d" and "btn_check" or "tip_gem",
        }
    end
    showOverviewRows(ui.overview.todo, tasks, "No officer tasks yet.")
    local events = {}
    for _,activity in ipairs(D().Attendance.Recent()) do
        events[#events+1] = {
            text=activity.title .. " · " .. dayShort(activity.at),
            icon=activity.taken and "btn_check" or "act_calendar",
        }
    end
    showOverviewRows(ui.overview.attendance, events, "No recent events to mark.")
    local rules = D().GuildRules.Get()
    local requestLimits = {["1d"]="1 day", ["3d"]="3 days", ["1w"]="1 week", ["2w"]="2 weeks"}
    showOverviewRows(ui.overview.rules, {
        {text="Post activities: " .. (rules.post == "officers" and "officers" or "game permissions"), icon="nav_activities"},
        {text="Request limit: " .. (requestLimits[rules.reqMax] or "not set"), icon="nav_requests"},
        {text="Save templates: " .. (rules.tpl == "officers" and "officers" or "everyone"), icon="nav_chronicle"},
        {text="Tidy finished items after " .. tostring(rules.tidy) .. " days", icon="tip_gem"},
    }, "")
end

local function build(ui)
    if ui.deskBuilt then return end
    ui.deskBuilt=true
    local f=CreateFrame("Frame",nil,ui.root)
    f:SetSize(860,506)
    local function fit()
        local w,h=ui.root:GetWidth(),ui.root:GetHeight()
        local top=ui.deskTop or 0
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",ui.root,"TOPLEFT",0,-top)
        if w and h and w>0 and h>top then f:SetScale(math.min(1,w/860,(h-top)/506)) end
    end
    if ui.root.HookScript then ui.root:HookScript("OnSizeChanged",fit) end
    ui.fitDesk=fit
    fit()
    ui.desk=f
    ui.deskFrames={}; ui.taskPage=1; ui.attPage=1; ui.namesPage=1
    for _,id in ipairs({"desk","todo","attendance","rules"}) do local p=CreateFrame("Frame",nil,f); p:SetAllPoints(); ui.deskFrames[id]=p end
    buildOverview(ui, ui.deskFrames.desk)
    local td=ui.deskFrames.todo
    deskHeading(td,"Officer Task Board","nav_officer")
    local note=label(td,(GW.L.UI_308FF8B66EDF or "Shared with officers. Keep member notes out of tasks."),350,46,498,22,"help")
    if note.SetJustifyH then note:SetJustifyH("RIGHT") end
    ui.taskRows={}
    for i=1,5 do
        local r=inset(td,4,82+(i-1)*65,850,61)
        r.icon=r:CreateTexture(nil,"ARTWORK"); r.icon:SetSize(26,26); r.icon:SetPoint("TOPLEFT",24,-15)
        r.title=label(r,"",62,6,430,22,"section"); r.note=label(r,"",62,32,430,22,"help")
        r.take=button(r,"Take",494,18,104,function() if r.hit then D().Todo.Take(r.hit.id); paint(ui) end end)
        r.done=button(r,"Done",612,18,104,function() if r.hit then D().Todo.SetDone(r.hit.id,r.hit.state~="d"); paint(ui) end end)
        r.remove=button(r,"Remove",730,18,104,function() if r.hit then D().Todo.Remove(r.hit.id); paint(ui) end end)
        ui.taskRows[i]=r
    end
    ui.taskEmpty=label(td,(GW.L.UI_0F359D58A3B0 or "No officer tasks yet. Add a short task so it doesn't get lost."),24,94,790,40,"body")
    ui.taskPrev=button(td,"Previous",8,420,112,function() ui.taskPage=math.max(1,ui.taskPage-1); paint(ui) end)
    ui.taskNext=button(td,"Next",128,420,112,function() ui.taskPage=ui.taskPage+1; paint(ui) end)
    ui.taskCount=label(td,"",254,425,390,24,"help")
    ui.taskAdd=button(td,"New task",690,420,160,function() ui.taskEditing=true; paint(ui) end,"purple")
    local te=inset(td,4,78,850,322); ui.taskEditor=te
    label(te,(GW.L.UI_EBA941F4BA87 or "New officer task"),40,18,760,26,"section")
    label(te,(GW.L.UI_7BB0DDF9221C or "Task"),40,68,80,24); ui.taskTitle=C.EditBox(te,650,26,50); ui.taskTitle:SetPoint("TOPLEFT",120,-64)
    label(te,(GW.L.UI_7C9A7C0610C1 or "Detail"),40,112,80,24); ui.taskNote=C.EditBox(te,650,26,50); ui.taskNote:SetPoint("TOPLEFT",120,-108)
    label(te,(GW.L.UI_9DD21DCD44A2 or "Keep it short. This is shared with officers, not a place for member notes."),120,150,660,40,"help")
    button(te,"Add and share",120,210,180,function()
        local ok,why=D().Todo.Add(ui.taskTitle:GetText(),ui.taskNote:GetText()); result(ui,ok,why,"Task shared with the officers.")
        if ok then ui.taskEditing=false; ui.taskTitle:SetText(""); ui.taskNote:SetText(""); ui.taskPage=1 end; paint(ui)
    end)
    button(te,"Cancel",310,210,110,function() ui.taskEditing=false; paint(ui) end)

    local at=ui.deskFrames.attendance
    deskHeading(at,"Event Attendance","nav_members")
    local note=label(at,(GW.L.UI_0274C93C3257 or "Mark the people who showed up."),350,46,498,22,"help")
    if note.SetJustifyH then note:SetJustifyH("RIGHT") end
    ui.attRuns={}
    for i=1,6 do
        local r=inset(at,4,82+(i-1)*51,280,48)
        r.title=label(r,"",34,6,220,20,"body"); r.sub=label(r,"",34,25,220,18,"help")
        r.selected=r:CreateTexture(nil,"ARTWORK",nil,GW.ClampSublevel(-3))
        r.selected:SetPoint("TOPLEFT",12,-8); r.selected:SetPoint("BOTTOMRIGHT",-12,8)
        r.selected:SetTexture(Theme.Media("band_purple")); r.selected:SetAlpha(0.65)
        r.click=CreateFrame("Button",nil,r); r.click:SetAllPoints(); r.click:SetScript("OnClick",function() if r.hit then Desk.SelectActivity(ui,r.hit.id) end end)
        ui.attRuns[i]=r
    end
    ui.attEmpty=label(at,(GW.L.UI_FE47BCADEF0E or "No recent runs or events. Activities appear here from an hour before they start through 30 days after."),22,100,240,120,"help")
    ui.attPrev=button(at,"Previous",8,400,112,function() ui.attPage=math.max(1,ui.attPage-1); paint(ui) end)
    ui.attNext=button(at,"Next",132,400,112,function() ui.attPage=ui.attPage+1; paint(ui) end)
    local ap=inset(at,296,82,558,348); ui.attPanel=ap
    ui.attTitle=label(ap,(GW.L.UI_EC25FD0355AC or "Pick a run or event"),32,16,490,25,"section")
    ui.attBy=label(ap,"",32,45,490,22,"help")
    ui.attNames={}
    for i=1,8 do
        local r=CreateFrame("Frame",nil,ap); r:SetSize(490,25); r:SetPoint("TOPLEFT",32,-75-(i-1)*27)
        r.name=label(r,"",0,4,340,20,"body")
        r.btn=C.Check(r,(GW.L.UI_4E9F7A31EEF4 or "Present"),function(on)
            if r.hit then ui.attMarked[r.hit]=on; ui.attDirty=true; paint(ui) end
        end)
        r.btn:SetPoint("TOPLEFT",350,0); r.btn:SetWidth(130)
        ui.attNames[i]=r
    end
    ui.namesPrev=button(ap,"<",32,302,40,function() ui.namesPage=math.max(1,ui.namesPage-1); paint(ui) end)
    ui.namesNext=button(ap,">",80,302,40,function() ui.namesPage=ui.namesPage+1; paint(ui) end)
    ui.attAdd=C.EditBox(ap,210,26,48); ui.attAdd:SetPoint("TOPLEFT",132,-302)
    ui.attAddBtn=button(ap,"Add name",354,302,150,function()
        local n=D().Welcome.Clean(ui.attAdd:GetText(),48)
        if n~="" then ui.attMarked[n]=true; ui.attCandidates[#ui.attCandidates+1]=n; ui.attDirty=true; ui.attAdd:SetText(""); ui.namesPage=math.ceil(#ui.attCandidates/8); paint(ui) end
    end)
    ui.markGroup=button(at,"Mark my group",296,440,175,function()
        if not ui.attSelected then return end
        local g=D().Attendance.GroupNames(); local have={}
        for _,n in ipairs(ui.attCandidates or {}) do have[string.lower(n)]=true end
        for _,n in ipairs(g) do
            ui.attMarked[n]=true
            if not have[string.lower(n)] then ui.attCandidates[#ui.attCandidates+1]=n; have[string.lower(n)]=true end
        end
        table.sort(ui.attCandidates,function(a,b) return string.lower(a)<string.lower(b) end)
        ui.attDirty=true; paint(ui)
    end)
    ui.attReload=button(at,"Reload list",480,440,140,function() if ui.attSelected then Desk.SelectActivity(ui,ui.attSelected) end end)
    ui.attSave=button(at,"Save and share",634,440,220,function()
        local names={}; for n,yes in pairs(ui.attMarked or {}) do if yes then names[#names+1]=n end end
        if #names>40 then ui.deskMsg="At most 40 people can be marked for a run."; paint(ui); return end
        local ok,why=D().Attendance.Save(ui.attSelected,names); result(ui,ok,why,"Attendance shared with the officers.")
        if ok then ui.attDirty=false end; paint(ui)
    end,"purple")

    local ru=ui.deskFrames.rules
    deskHeading(ru,"Guild Rules","nav_chronicle")
    local note=label(ru,(GW.L.UI_C3114AD80251 or "Rules stay within WoW’s guild permissions."),350,46,498,22,"help")
    if note.SetJustifyH then note:SetJustifyH("RIGHT") end
    ui.rulePills={}; ui.ruleChoice=D().GuildRules.Get()
    local specs={
        {key="post",title="Post activities",help="Keep the game's organizer permissions, or limit posting to officers.",items={{"game","Game permissions"},{"officers","Officers only"}}},
        {key="reqMax",title="Requests end within",help="A cap for new requests and extensions; current requests keep their existing end time.",items={{"1d","1 day"},{"3d","3 days"},{"1w","1 week"},{"2w","2 weeks"}}},
        {key="tpl",title="Save templates",help="Who can save their own activity templates. Built-in templates stay available to everyone.",items={{"all","Everyone"},{"officers","Officers only"}}},
        {key="tidy",title="Tidy finished items",help="Remove past activities and finished requests after this long. Weekly series stay.",items={{3,"3 days"},{7,"1 week"},{14,"2 weeks"},{30,"30 days"}}},
    }
    for i,spec in ipairs(specs) do
        local p=inset(ru,4,80+(i-1)*82,850,76)
        label(p,spec.title,30,12,250,24,"section"); label(p,spec.help,30,43,790,26,"help")
        local x=280; ui.rulePills[spec.key]={}
        for _,v in ipairs(spec.items) do
            local key,val=spec.key,v[1]
            local b=C.FilterPill(p,v[2],function() ui.ruleChoice[key]=val; ui.rulesDirty=true; paint(ui) end)
            b:SetPoint("TOPLEFT",x,-10); x=x+b:FittedWidth()+8; b._value=val; ui.rulePills[key][#ui.rulePills[key]+1]=b
        end
    end
    ui.rulesBy=label(ru,"",8,420,590,40,"help")
    ui.rulesSave=button(ru,"Save guild rules",644,432,210,function()
        local ok,why=D().GuildRules.Save(ui.ruleChoice); result(ui,ok,why,"Guild rules saved and shared.")
        if ok then ui.rulesDirty=false end; paint(ui)
    end,"purple")
    ui.deskStatus=label(f,"",8,480,840,24,"help")
end
function Desk.SelectActivity(ui,id)
    ui.attSelected=id; ui.namesPage=1; ui.attMarked={}; ui.attDirty=false
    ui.attCandidates=D().Attendance.Candidates(id,false)
    for _,n in ipairs(ui.attCandidates) do ui.attMarked[n]=D().Attendance.IsPresent(id,n) end
    paint(ui)
end
function Desk.Refresh(ui)
    if not ui or not ui.root:IsShown() then return end
    local off=GW.Permissions.IsOfficer()
    if not off then if ui.desk then ui.desk:Hide() end; return end
    if ui.deskView=="tools" or not ui.deskView then if ui.desk then ui.desk:Hide() end; return end
    build(ui); ui.desk:Show()
    for id,f in pairs(ui.deskFrames) do C.SetShown(f,id==ui.deskView) end
    if ui.deskView=="desk" then
        refreshOverview(ui)
    elseif ui.deskView=="todo" then
        local list=D().Todo.List(); local pages=math.max(1,math.ceil(#list/5)); ui.taskPage=math.min(ui.taskPage,pages)
        for i,r in ipairs(ui.taskRows) do
            local e=list[(ui.taskPage-1)*5+i]; C.SetShown(r,e~=nil and not ui.taskEditing)
            if e then
                r.hit=e; r.icon:SetTexture(Theme.Icon(e.state=="d" and "btn_check" or "tip_gem"))
                Theme.SetText(r.title,e.title,"section"); Theme.SetTextColor(r.title,e.state=="d" and Theme.Color.gold or (Theme.Color.goldBright or Theme.Color.gold))
                Theme.SetText(r.note,(e.owner~="" and (e.owner.." — ") or "Unclaimed — ")..(e.note~="" and e.note or day(e.at)),"help")
                r.take:SetText(e.owner==(GW.Compat.GetPlayerName() or "") and (GW.L.UI_24F096B221F9 or "Return") or (GW.L.UI_56806A1FFDDE or "Take")); r.done:SetText(e.state=="d" and (GW.L.UI_61E05DA2A472 or "Reopen") or (GW.L.UI_E9B450D14BC2 or "Done"))
            end
        end
        C.SetShown(ui.taskEmpty,#list==0 and not ui.taskEditing); C.SetShown(ui.taskEditor,ui.taskEditing)
        C.SetShown(ui.taskAdd,not ui.taskEditing); C.SetShown(ui.taskCount,not ui.taskEditing)
        C.SetShown(ui.taskPrev,ui.taskPage>1 and not ui.taskEditing); C.SetShown(ui.taskNext,ui.taskPage<pages and not ui.taskEditing)
        Theme.SetText(ui.taskCount,string.format((GW.L.UI_98DB4F21823C or "%d open — page %d of %d"),D().Todo.OpenCount(),ui.taskPage,pages),"help")
    elseif ui.deskView=="attendance" then
        local list=D().Attendance.Recent(); local pages=math.max(1,math.ceil(#list/6)); ui.attPage=math.min(ui.attPage,pages)
        for i,r in ipairs(ui.attRuns) do
            local e=list[(ui.attPage-1)*6+i]; C.SetShown(r,e~=nil)
            if e then
                r.hit=e
                C.SetShown(r.selected,ui.attSelected==e.id)
                Theme.SetText(r.title,e.title,"body")
                Theme.SetText(r.sub,dayShort(e.at)..(e.taken and " — recorded" or " — not yet"),"help")
            end
        end
        C.SetShown(ui.attEmpty,#list==0); C.SetShown(ui.attPrev,ui.attPage>1); C.SetShown(ui.attNext,ui.attPage<pages)
        local selected=ui.attSelected~=nil; local rec=selected and D().Attendance.Get(ui.attSelected)
        local act=selected and D().Activities.Get(ui.attSelected)
        Theme.SetText(ui.attTitle,act and act.title or (rec and rec.title) or (GW.L.UI_EC25FD0355AC or "Pick a run or event"),"section")
        Theme.SetText(ui.attBy,ui.attDirty and (GW.L.UI_5D350EB6BA57 or "Unsaved changes — press Save and share.") or (rec and ("Recorded by "..rec.by..". Update the list if needed.") or "Tick only the people who actually showed up."),"help")
        local names=ui.attCandidates or {}; local np=math.max(1,math.ceil(#names/8)); ui.namesPage=math.min(ui.namesPage,np)
        for i,r in ipairs(ui.attNames) do
            local n=names[(ui.namesPage-1)*8+i]; C.SetShown(r,n~=nil and selected)
            if n then
                r.hit=n
                Theme.SetText(r.name,n,"body")
                Theme.SetTextColor(r.name,ui.attMarked[n] and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.white)
                r.btn:SetChecked(ui.attMarked[n])
            end
        end
        C.SetShown(ui.namesPrev,selected and ui.namesPage>1); C.SetShown(ui.namesNext,selected and ui.namesPage<np)
        C.SetShown(ui.attAdd,selected); C.SetShown(ui.attAddBtn,selected); C.SetShown(ui.markGroup,selected); C.SetShown(ui.attSave,selected); C.SetShown(ui.attReload,selected)
    else
        if not ui.rulesDirty then ui.ruleChoice=D().GuildRules.Get() end
        for key,list in pairs(ui.rulePills) do
            -- Text size can change after this lazy page was built. Refit the
            -- labels and reposition neighbours together so the row stays clear.
            local x=280
            for _,p in ipairs(list) do
                p:SetSelected(ui.ruleChoice[key]==p._value)
                p:SetText(p.label:GetText())
                p:ClearAllPoints()
                p:SetPoint("TOPLEFT",x,-10)
                x=x+p:FittedWidth()+8
            end
        end
        local r=D().GuildRules.Get(); Theme.SetText(ui.rulesBy,r.by and ("Last changed by "..r.by..", "..day(r.at)) or (GW.L.UI_996B21BD8E13 or "Using defaults. Nothing changes until an officer saves."),"help")
    end
    Theme.SetText(ui.deskStatus,ui.deskMsg or (GW.L.UI_46526A3C15F9 or "Only officers can open this workspace. Private and officer member notes are never shared."),"help")
end
function Desk.SetView(ui,id)
    if not GW.Permissions.IsOfficer() then return end
    ui.deskView=id; ui.deskMsg=nil
    GW.Officer.Refresh(ui)
end
