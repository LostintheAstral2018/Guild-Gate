-- Guild Gate — Week 19 community views inside the Guild Hall: Polls,
-- Mentors and Recruiting. Built the first time one is opened; no
-- timers, no native windows, nothing sent to chat.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local C, Theme = GW.Components, GW.Theme
local Cm = {}
GW.Community = Cm
Cm.VIEWS = { polls = true, mentors = true, recruit = true }
local function D() return GW.Data end
local function label(f,text,x,y,w,h,style)
    local l=C.Label(f,text,style or "body",Theme.Color.gold)
    l:SetPoint("TOPLEFT",x,-y); l:SetSize(w,h)
    if l.SetWordWrap then l:SetWordWrap(true) end
    if l.SetJustifyV then l:SetJustifyV("TOP") end
    if l.SetJustifyH then l:SetJustifyH("LEFT") end
    return l
end
local function button(f,text,x,y,w,fn)
    local b=C.Button(f,text,w,26,fn,"purple"); b:SetPoint("TOPLEFT",x,-y); return b
end
local function inset(f,x,y,w,h)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", x, -y)
    p:SetSize(w, h)
    GW.Lita.PaintInset(p)
    if GW.Lita.HomePanel then GW.Lita.HomePanel(p, 18) end
    return p
end

local function sectionHeader(f, title, detail)
    local caption = label(f, title, 192, 8, 278, 23, "section")
    caption:SetWidth(278)
    local hint = label(f, detail, 480, 9, 360, 24, "help")
    hint:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -9)
    hint:SetJustifyH("RIGHT")
end
local function pill(f,text,x,y,fn)
    local p=C.FilterPill(f,text,fn); p:SetPoint("TOPLEFT",x,-y); return p,x+p:FittedWidth()+8
end
local function day(t)
    if not t or not GW.Time then return "" end
    local p=GW.Time.LocalParts(t); return string.format("%s %d",GW.Time.MonthShort(p.month),p.day)
end
local function left(secs)
    if secs<=0 then return "ended" end
    if secs<3600 then return "less than an hour left" end
    if secs<86400 then return math.floor(secs/3600).." hours left" end
    local d=math.floor(secs/86400); return d..(d==1 and " day left" or " days left")
end
local REASONS={
    ["no-guild"]="You are not in a guild.", question="Write a short question.", options="Give at least two different options.",
    ["too-many"]="You already have two open polls. Close one first.", denied="Only the poll's author or an officer can do that.",
    ["vote-order"]="That vote changed too quickly to share again before the deadline.",
    closed="That poll has ended.", missing="That's no longer here.", officer="The game has not granted you officer permissions.",
    topics="Pick at least one topic.", name="Enter a player name.", same="Pick two different people.", already="They're already paired.",
}
local function say(ui,ok,why,text) ui.msg=ok and text or (REASONS[why] or "Could not save that change.") end
local function paint(ui) if GW.GuildHall then GW.GuildHall.Refresh(ui) end end
local function off() return GW.Permissions.IsOfficer() end
local function colorName(fs,name)
    local m=GW.Data.Members and GW.Data.Members.Get and GW.Data.Members.Get(name)
    if m and m.classFile and GW.Compat.ClassColor then
        local r,g,b=GW.Compat.ClassColor(m.classFile); if r then fs:SetTextColor(r,g,b); return end
    end
    Theme.SetTextColor(fs,Theme.Color.white)
end

-- ---------------------------------------------------------------- polls
local function buildPolls(ui,f)
    sectionHeader(f, "Guild Polls", "One vote each, changeable until the poll ends. The list shows totals.")
    ui.pollRows={}
    for i=1,6 do
        local r=inset(f,4,74+(i-1)*58,300,54)
        r.title=label(r,"",30,7,250,20,"body"); if r.title.SetWordWrap then r.title:SetWordWrap(false) end
        r.sub=label(r,"",30,29,250,18,"help")
        r.click=CreateFrame("Button",nil,r); r.click:SetAllPoints(); r.click:SetScript("OnClick",function() if r.hit then ui.pollSel=r.hit.id; ui.msg=nil; paint(ui) end end)
        ui.pollRows[i]=r
    end
    ui.pollEmpty=label(f,(GW.L.UI_0F6F7486F78A or "No polls yet. Press New poll to ask the guild something."),24,90,270,80,"help")
    ui.pollPrev=button(f,"Previous",4,428,110,function() ui.pollPage=math.max(1,(ui.pollPage or 1)-1); paint(ui) end)
    ui.pollNext=button(f,"Next",122,428,110,function() ui.pollPage=(ui.pollPage or 1)+1; paint(ui) end)
    local pp=inset(f,316,74,542,350); ui.pollPanel=pp
    ui.pollQ=label(pp,"",32,16,480,44,"section")
    ui.pollBy=label(pp,"",32,62,480,20,"help")
    ui.pollOpts={}
    for i=1,4 do
        local o=CreateFrame("Frame",nil,pp); o:SetSize(480,56); o:SetPoint("TOPLEFT",32,-90-(i-1)*52)
        o.text=label(o,"",0,2,300,20,"body")
        o.count=label(o,"",0,24,140,18,"help")
        o.barBg=o:CreateTexture(nil,"ARTWORK"); o.barBg:SetPoint("TOPLEFT",140,-28); o.barBg:SetSize(200,8); Theme.SetColorTexture(o.barBg,{0.12, 0.06, 0.23},1)
        o.bar=o:CreateTexture(nil,"OVERLAY"); o.bar:SetPoint("TOPLEFT",140,-28); o.bar:SetSize(1,8); Theme.SetColorTexture(o.bar,Theme.Color.amethystBright or Theme.Color.gold,1)
        o.btn=button(o,"Vote",356,8,124,function()
            if ui.pollSel then
                local mine=D().Polls.MyVote(ui.pollSel)
                local ok,why=D().Polls.Vote(ui.pollSel,mine==i and 0 or i); say(ui,ok,why,mine==i and "Vote cleared." or "Vote shared with the guild."); paint(ui)
            end
        end)
        ui.pollOpts[i]=o
    end
    ui.pollClose=button(pp,"Close poll",32,306,150,function() local ok,why=D().Polls.Close(ui.pollSel); say(ui,ok,why,"Poll closed."); paint(ui) end)
    ui.pollRemove=button(pp,"Remove",190,306,120,function() local ok,why=D().Polls.Remove(ui.pollSel); say(ui,ok,why,"Poll removed."); if ok then ui.pollSel=nil end; paint(ui) end)
    ui.pollNew=button(f,"New poll",698,432,160,function() ui.pollEditing=true; ui.msg=nil; paint(ui) end)
    local ed=inset(f,4,74,854,350); ui.pollEditor=ed
    label(ed,(GW.L.UI_833EF8863A56 or "New guild poll"),40,18,760,24,"section")
    label(ed,(GW.L.UI_002FF598115D or "Question"),40,58,90,22); ui.pollQEdit=C.EditBox(ed,650,26,60); ui.pollQEdit:SetPoint("TOPLEFT",150,-54)
    ui.pollOptEdits={}
    for i=1,4 do
        label(ed,(GW.L.UI_ED9A16FD7004 or "Option ")..i,40,96+(i-1)*36,100,22)
        local e=C.EditBox(ed,320,26,20); e:SetPoint("TOPLEFT",150,-92-(i-1)*36); ui.pollOptEdits[i]=e
    end
    label(ed,(GW.L.UI_5309446108CD or "Two to four options, 20 letters each. Leave the rest empty."),490,96,330,60,"help")
    label(ed,(GW.L.UI_CC77AB794032 or "Lasts"),40,246,90,22)
    ui.pollHours=72; ui.pollHourPills={}
    local x=150
    for _,v in ipairs({{24,"1 day"},{72,"3 days"},{168,"1 week"}}) do
        local h=v[1]; local p; p,x=pill(ed,v[2],x,242,function() ui.pollHours=h; paint(ui) end); p._value=h; ui.pollHourPills[#ui.pollHourPills+1]=p
    end
    button(ed,"Start poll",150,296,170,function()
        local opts={}; for i=1,4 do opts[i]=ui.pollOptEdits[i]:GetText() end
        local ok,res=D().Polls.Create(ui.pollQEdit:GetText(),opts,ui.pollHours); say(ui,ok,res,"Poll shared with the guild.")
        if ok then ui.pollSel=res; ui.pollEditing=false; ui.pollQEdit:SetText(""); for i=1,4 do ui.pollOptEdits[i]:SetText("") end end; paint(ui)
    end)
    button(ed,"Cancel",330,296,110,function() ui.pollEditing=false; paint(ui) end)
end
local function refreshPolls(ui)
    local list=D().Polls.List(); local pages=math.max(1,math.ceil(#list/6)); ui.pollPage=math.min(ui.pollPage or 1,pages)
    if not (ui.pollSel and D().Polls.Get(ui.pollSel)) then ui.pollSel=list[1] and list[1].id or nil end
    local ed=ui.pollEditing; local t=GW.Time.Now()
    for i,r in ipairs(ui.pollRows) do
        local p=list[(ui.pollPage-1)*6+i]; C.SetShown(r,p~=nil and not ed)
        if p then
            r.hit=p; local open=D().Polls.IsOpen(p,t); local _,total=D().Polls.Results(p.id)
            Theme.SetText(r.title,(ui.pollSel==p.id and "> " or "")..p.question,"body")
            Theme.SetTextColor(r.title,open and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.gold)
            Theme.SetText(r.sub,(open and left(D().Polls.EndsAt(p)-t) or "Ended "..day(math.min(D().Polls.EndsAt(p),t)))..string.format((GW.L.UI_6E9F01DD4196 or " — %d vote%s"),total,total==1 and "" or "s"),"help")
        end
    end
    C.SetShown(ui.pollEmpty,#list==0 and not ed); C.SetShown(ui.pollPrev,ui.pollPage>1 and not ed); C.SetShown(ui.pollNext,ui.pollPage<pages and not ed)
    C.SetShown(ui.pollEditor,ed); C.SetShown(ui.pollNew,not ed)
    local p=ui.pollSel and D().Polls.Get(ui.pollSel); C.SetShown(ui.pollPanel,p~=nil and not ed)
    if ed then for _,b in ipairs(ui.pollHourPills) do b:SetSelected(b._value==ui.pollHours) end end
    if not p then return end
    local open=D().Polls.IsOpen(p,t); local counts,total=D().Polls.Results(p.id); local mine=D().Polls.MyVote(p.id)
    Theme.SetText(ui.pollQ,p.question,"section")
    Theme.SetText(ui.pollBy,string.format((GW.L.UI_4CD9D8B19905 or "Asked by %s, %s — %s"),p.by,day(p.at),open and left(D().Polls.EndsAt(p)-t) or "ended"),"help")
    for i,o in ipairs(ui.pollOpts) do
        local text=p.options[i]; C.SetShown(o,text~=nil)
        if text then
            local n=counts[i] or 0
            Theme.SetText(o.text,text,"body"); Theme.SetTextColor(o.text,mine==i and (Theme.Color.goldBright or Theme.Color.gold) or Theme.Color.white)
            Theme.SetText(o.count,string.format((GW.L.UI_11E76CA1F0ED or "%d vote%s"),n,n==1 and "" or "s"),"help")
            o.bar:SetWidth(math.max(1,math.floor(200*(total>0 and n/total or 0))))
            o.btn:SetText(mine==i and (GW.L.UI_10A2416102E3 or "Undo vote") or (GW.L.UI_64F872914186 or "Vote")); C.SetShown(o.btn,open)
        end
    end
    local can=D().Polls.CanManage(p.id)
    C.SetShown(ui.pollClose,can and open); C.SetShown(ui.pollRemove,can)
end

-- ---------------------------------------------------------------- mentors
local function mentorIdentity(ui)
    if ui.mineLoggedOut or not GW.Compat.IsInGuild() then return nil, nil end
    local guild, player = GW.Identity.GuildKey(), GW.Compat.GetPlayerName()
    if not guild or not player or player == "" then return nil, nil end
    return guild, player
end

local function syncMentorDraft(ui)
    local guild, player = mentorIdentity(ui)
    if guild ~= ui.mineGuild or player ~= ui.minePlayer then
        ui.mineGuild, ui.minePlayer = guild, player
        ui.mineLoaded, ui.mineDirty, ui.mineNeedsInput = nil, false, true
        ui.mineRole, ui.mineTopics = "l", 0
        ui.mineNote:SetText("")
    end
    return guild
end

local function isMentorDraftCurrent(ui)
    local guild, player = mentorIdentity(ui)
    return guild ~= nil and guild == ui.mineGuild and player == ui.minePlayer
end

local function beginMentorEdit(ui)
    if ui.view ~= "mentors" or not ui.root:IsShown() or not isMentorDraftCurrent(ui) then return false end
    ui.mineDirty, ui.mineNeedsInput = true, false
    return true
end

local function buildMentors(ui,f)
    sectionHeader(f, "Mentoring", "Opt in as a learner or helper, see who is listed, and browse current pairs.")
    local me=inset(f,4,74,854,136); ui.mineBox=me
    label(me,(GW.L.UI_85DB4AF95000 or "My role"),28,14,78,22,"label")
    ui.mineRole="l"; ui.mineTopics=0; ui.rolePills={}; ui.topicPills={}
    ui.mineGuild, ui.minePlayer = mentorIdentity(ui)
    local x=110
    for _,v in ipairs({{"m","I can help"},{"l","I'd like help"},{"x","Not now"}}) do
        local id=v[1]; local p; p,x=pill(me,v[2],x,10,function()
            if beginMentorEdit(ui) then ui.mineRole=id; paint(ui) end
        end); p._value=id; ui.rolePills[#ui.rolePills+1]=p
    end
    label(me,(GW.L.UI_564F8C6E76FB or "With"),40,50,60,22,"help")
    x=110
    for i,t in ipairs(D().Mentors.TOPICS) do
        local k=i; local p; p,x=pill(me,t,x,46,function()
            if not beginMentorEdit(ui) then return end
            local bit=2^(k-1); if D().Polls.Has(ui.mineTopics,k) then ui.mineTopics=ui.mineTopics-bit else ui.mineTopics=ui.mineTopics+bit end
            paint(ui)
        end); p._k=k; ui.topicPills[#ui.topicPills+1]=p
    end
    label(me,(GW.L.UI_2C924E308820 or "Note"),40,90,60,22,"help"); ui.mineNote=C.EditBox(me,470,26,60); ui.mineNote:SetPoint("TOPLEFT",110,-86)
    local noteBox = ui.mineNote:GetEditBox()
    noteBox:HookScript("OnTextChanged",function(_, userInput)
        if userInput then beginMentorEdit(ui) end
    end)
    if GW.Events and GW.Events.On then
        GW.Events.On("PLAYER_GUILD_UPDATE",function() syncMentorDraft(ui) end,"mentor-draft")
        GW.Events.On("PLAYER_LOGOUT",function()
            ui.mineLoggedOut = true
            syncMentorDraft(ui)
        end,"mentor-draft")
    end
    ui.mineSave=button(me,"Save and share",640,86,180,function()
        if ui.view ~= "mentors" or not ui.root:IsShown() then return end
        if not isMentorDraftCurrent(ui) or ui.mineNeedsInput then
            syncMentorDraft(ui)
            ui.msg=GW.L.CHR_DRAFT_GUILD_CHANGED or "Draft closed. Open the composer again when your guild is available."
            paint(ui)
            return
        end
        local ok,why=D().Mentors.SetMine(ui.mineRole,ui.mineTopics,ui.mineNote:GetText()); say(ui,ok,why,ui.mineRole=="x" and "You're no longer listed." or "Shared with the guild.")
        if ok then ui.mineDirty=false; ui.mineLoaded=nil end; paint(ui)
    end)
    local pl=inset(f,4,216,520,214); ui.peopleBox=pl
    ui.peopleTitle=label(pl,"",40,12,440,22,"section")
    ui.peopleFilter={}
    x=140
    for _,v in ipairs({{"match","Matches for me"},{"all","Everyone"}}) do
        local id=v[1]; local p; p,x=pill(pl,v[2],x,178,function() ui.peopleView=id; ui.peoplePage=1; paint(ui) end); p._value=id; ui.peopleFilter[#ui.peopleFilter+1]=p
    end
    ui.peopleRows={}
    for i=1,4 do
        local r=CreateFrame("Frame",nil,pl); r:SetSize(460,30); r:SetPoint("TOPLEFT",40,-44-(i-1)*32)
        r.name=label(r,"",0,2,210,20,"body"); if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.info=label(r,"",216,3,104,20,"help"); if r.info.SetWordWrap then r.info:SetWordWrap(false) end
        r.pick=button(r,"Pick",326,0,112,function() if r.hit then if r.hit.role=="m" then ui.pickMentor=r.hit.name else ui.pickLearner=r.hit.name end; paint(ui) end end)
        ui.peopleRows[i]=r
    end
    ui.peopleEmpty=label(pl,"",40,48,440,60,"help")
    ui.peoplePrev=button(pl,"<",40,178,40,function() ui.peoplePage=math.max(1,(ui.peoplePage or 1)-1); paint(ui) end)
    ui.peopleNext=button(pl,">",88,178,40,function() ui.peoplePage=(ui.peoplePage or 1)+1; paint(ui) end)
    local pr=inset(f,530,216,328,214); ui.pairBox=pr
    label(pr,(GW.L.UI_4076D08D65AB or "Pairs"),40,12,200,22,"section")
    ui.pairRows={}
    for i=1,2 do
        local r=CreateFrame("Frame",nil,pr); r:SetSize(260,40); r:SetPoint("TOPLEFT",40,-40-(i-1)*42)
        r.text=label(r,"",0,1,190,20,"body"); if r.text.SetWordWrap then r.text:SetWordWrap(false) end
        r.sub=label(r,"",0,20,190,18,"help"); if r.sub.SetWordWrap then r.sub:SetWordWrap(false) end
        r.btn=button(r,"End",196,6,64,function() if r.hit then local ok,why=D().Mentors.EndPair(r.hit.id); say(ui,ok,why,"Pair ended."); paint(ui) end end)
        ui.pairRows[i]=r
    end
    ui.pairPrev=button(pr,"<",40,124,40,function() ui.pairPage=math.max(1,(ui.pairPage or 1)-1); paint(ui) end)
    ui.pairNext=button(pr,">",88,124,40,function() ui.pairPage=(ui.pairPage or 1)+1; paint(ui) end)
    ui.pairCount=label(pr,"",138,130,160,20,"help")
    ui.pairEmpty=label(pr,"",40,44,260,60,"help")
    ui.pickText=label(f,"",534,434,320,42,"help")
    ui.pairBtn=button(pr,"Pair them",40,176,130,function()
        local ok,why=D().Mentors.Pair(ui.pickMentor,ui.pickLearner); say(ui,ok,why,"Pair shared with the guild.")
        if ok then ui.pickMentor,ui.pickLearner=nil,nil end; paint(ui)
    end)
    ui.pickClear=button(pr,"Clear",178,176,90,function() ui.pickMentor,ui.pickLearner=nil,nil; paint(ui) end)
end
local function refreshMentors(ui)
    local Mn=D().Mentors; local mine=syncMentorDraft(ui) and Mn.Mine(); local o=off()
    -- Load my entry only when it changed, so a refresh never wipes what I'm typing.
    local rev=mine and mine.rev or 0
    if not ui.mineDirty and ui.mineLoaded~=rev then
        ui.mineLoaded=rev
        ui.mineRole=(mine and mine.role~="x" and mine.role) or (mine and "x") or "l"; ui.mineTopics=mine and mine.topics or 0
        ui.mineNote:SetText(mine and mine.note or "")
    end
    for _,p in ipairs(ui.rolePills) do p:SetSelected(p._value==ui.mineRole) end
    for _,p in ipairs(ui.topicPills) do p:SetSelected(D().Polls.Has(ui.mineTopics,p._k)); C.SetShown(p,ui.mineRole~="x") end
    local listed=mine and (mine.role=="m" or mine.role=="l")
    ui.peopleView=ui.peopleView or (listed and "match" or "all")
    for _,p in ipairs(ui.peopleFilter) do p:SetSelected(p._value==ui.peopleView) end
    local rows={}
    if ui.peopleView=="match" then
        for _,m in ipairs(Mn.Matches()) do rows[#rows+1]={e=m.entry,info=table.concat(m.shared,", ")} end
    else
        for _,e in ipairs(Mn.List()) do rows[#rows+1]={e=e,info=(e.role=="m" and "Can help: " or "Would like help: ")..table.concat(Mn.TopicWords(e.topics),", ")} end
    end
    Theme.SetText(ui.peopleTitle,ui.peopleView=="match" and (mine and mine.role=="m" and "Who'd like your help" or "Who can help you") or (GW.L.UI_15CF47DCBC70 or "Everyone listed"),"section")
    local pages=math.max(1,math.ceil(#rows/4)); ui.peoplePage=math.min(ui.peoplePage or 1,pages)
    for i,r in ipairs(ui.peopleRows) do
        local row=rows[(ui.peoplePage-1)*4+i]; C.SetShown(r,row~=nil)
        if row then
            r.hit=row.e; Theme.SetText(r.name,row.e.name,"body"); colorName(r.name,row.e.name)
            Theme.SetText(r.info,row.info,"help"); C.SetShown(r.pick,o)
            r.pick:SetText(row.e.role=="m" and (GW.L.UI_29ABD43A9DB1 or "Pick mentor") or (GW.L.UI_66154383191B or "Pick learner"))
        end
    end
    local emptyText=(ui.peopleView=="match" and not listed) and "Say whether you can help or would like help, and pick a topic, to see matches."
        or (ui.peopleView=="match" and "No matches yet. Try Everyone, or add another topic.") or "Nobody has signed up yet."
    Theme.SetText(ui.peopleEmpty,#rows==0 and emptyText or "","help")
    C.SetShown(ui.peoplePrev,ui.peoplePage>1); C.SetShown(ui.peopleNext,ui.peoplePage<pages)
    local pairs_=Mn.Pairs(not o)
    local pairPages=math.max(1,math.ceil(#pairs_/2))
    ui.pairPage=math.min(math.max(1,ui.pairPage or 1),pairPages)
    C.SetShown(ui.pairPrev,ui.pairPage>1); C.SetShown(ui.pairNext,ui.pairPage<pairPages)
    Theme.SetText(ui.pairCount,#pairs_>2 and (ui.pairPage.." / "..pairPages) or "","help")
    for i,r in ipairs(ui.pairRows) do
        local p=pairs_[(ui.pairPage-1)*2+i]; C.SetShown(r,p~=nil)
        if p then r.hit=p; Theme.SetText(r.text,p.mentor,"body"); Theme.SetText(r.sub,(GW.L.UI_7212C54044FC or "helping ")..p.learner,"help"); C.SetShown(r.btn,Mn.CanEnd(p)) end
    end
    Theme.SetText(ui.pairEmpty,#pairs_==0 and (o and "No pairs yet. Pick a mentor and a learner on the left." or "Officers can pair you with someone. Your pairs show here.") or "","help")
    C.SetShown(ui.pickText,o); C.SetShown(ui.pairBtn,o); C.SetShown(ui.pickClear,o and (ui.pickMentor or ui.pickLearner) and true or false)
    Theme.SetText(ui.pickText,string.format((GW.L.UI_0E09F2E85DE3 or "Mentor: %s\nLearner: %s"),ui.pickMentor or "pick one",ui.pickLearner or "pick one"),"help")
    if ui.pairBtn.SetEnabledLook then ui.pairBtn:SetEnabledLook(ui.pickMentor~=nil and ui.pickLearner~=nil) end
end

-- ---------------------------------------------------------------- recruiting
local function buildRecruit(ui,f)
    label(f, (GW.L.UI_BAA41E9B20BB or "Recruitment"), 12, 42, 230, 24, "section")
    ui.recHelp = label(f, "", 248, 44, 598, 24, "help")
    ui.recHelp:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -44)
    local ed=inset(f,4,68,854,256); ui.recEditor=ed
    ui.recChoice=D().Recruit.Get(); ui.recPills={}
    local function row(y,title,key,items,multi,wrapAt)
        label(ed,title,40,y+4,110,22,"section")
        local x=160; ui.recPills[key]={}
        for i,text in ipairs(items) do
            if wrapAt and i==wrapAt then x=160; y=y+30 end
            local k=i; local p; p,x=pill(ed,text,x,y,function()
                local c=ui.recChoice
                if multi then local bit=2^(k-1); if D().Polls.Has(c[key],k) then c[key]=c[key]-bit else c[key]=c[key]+bit end
                else c.open=(k==1) end
                ui.recDirty=true; paint(ui)
            end); p._k=k; ui.recPills[key][#ui.recPills[key]+1]=p
        end
    end
    row(12,"Recruiting","open",{"Open","Closed"},false)
    row(42,"Classes","classes",D().Recruit.CLASS_NAMES,true,6)
    row(104,"Roles","roles",D().Recruit.ROLES,true)
    row(136,"Focus","focus",D().Recruit.FOCUS,true)
    label(ed,(GW.L.UI_58A809111F18 or "Raid nights"),40,178,120,22,"section"); ui.recSchedule=C.EditBox(ed,260,26,30); ui.recSchedule:SetPoint("TOPLEFT",160,-174)
    label(ed,(GW.L.UI_B37456C4530B or "Contact"),450,178,90,22,"section"); ui.recContact=C.EditBox(ed,230,26,48); ui.recContact:SetPoint("TOPLEFT",546,-174)
    label(ed,(GW.L.UI_3FFB811F9BE6 or "About us"),40,214,120,22,"section"); ui.recPitch=C.EditBox(ed,470,26,70); ui.recPitch:SetPoint("TOPLEFT",160,-210)
    ui.recSave=button(ed,"Save and share",650,210,170,function()
        local c=ui.recChoice; c.schedule=ui.recSchedule:GetText(); c.pitch=ui.recPitch:GetText(); c.contact=ui.recContact:GetText()
        local ok,why=D().Recruit.Save(c); say(ui,ok,why,"Recruiting page shared with the guild."); if ok then ui.recDirty=false; ui.recLoaded=nil end; paint(ui)
    end)
    local sm=inset(f,4,68,854,256); ui.recSummary=sm
    ui.recLines={}
    for i=1,5 do ui.recLines[i]=label(sm,"",40,18+(i-1)*44,780,40,"body") end
    local mb=inset(f,4,328,854,100); ui.recMsgBox=mb
    label(mb,(GW.L.UI_3E9E6DC06F0F or "Prepared message"),40,10,300,22,"section")
    ui.recCount=label(mb,"",550,12,260,20,"help"); if ui.recCount.SetJustifyH then ui.recCount:SetJustifyH("RIGHT") end
    ui.recMsg=label(mb,"",40,32,780,62,"body"); Theme.SetTextColor(ui.recMsg,Theme.Color.white)
    ui.recCopy=C.EditBox(f,1,1,255); ui.recCopy:SetPoint("TOPLEFT",4,-440); ui.recCopy:Hide()
    ui.recSelect=button(f,"Select to copy",4,432,180,function()
        local msg=D().Recruit.BuildMessage(); if not msg then return end
        ui.recCopy:SetSize(520,26); ui.recCopy:Show(); ui.recCopy:SetText(msg); ui.recCopy:SetFocus()
        local eb=ui.recCopy.GetEditBox and ui.recCopy:GetEditBox(); if eb and eb.HighlightText then pcall(eb.HighlightText,eb) end
        ui.recCopyMsg=msg; ui.msg="Selected. Press Ctrl+C to copy, then paste it into chat."; paint(ui)
    end)
    ui.recTrade=button(f,"Prepare chat message",640,432,200,function()
        local ok=D().Recruit.PutInChatBox(""); ui.msg=ok and "In your chat box. Choose the channel, check the message, then press Enter yourself." or "Couldn't open the chat box. Use Select to copy instead."; paint(ui)
    end)
end
local function refreshRecruit(ui)
    local Rc=D().Recruit; local r=Rc.Get(); local o=off()
    if not ui.recDirty and ui.recLoaded~=r.rev then
        ui.recLoaded=r.rev
        ui.recChoice=r; ui.recSchedule:SetText(r.schedule); ui.recPitch:SetText(r.pitch); ui.recContact:SetText(r.contact)
    end
    local c=ui.recChoice
    for key,list in pairs(ui.recPills) do
        for _,p in ipairs(list) do
            if key=="open" then p:SetSelected((p._k==1)==(c.open and true or false)) else p:SetSelected(D().Polls.Has(c[key],p._k)) end
        end
    end
    C.SetShown(ui.recEditor,o); C.SetShown(ui.recSummary,not o)
    Theme.SetText(ui.recHelp,o and (GW.L.UI_34FE2FEE38DF or "Say what the guild wants. Guild Gate prepares a message; you choose where to post it.")
        or (GW.L.UI_14432C3BFEEB or "What the guild is looking for, set by your officers. Nothing is posted for you."),"help")
    if not o then
        local function list(mask,names) local out={}; for _,i in ipairs(D().Polls.Bits(mask,#names)) do out[#out+1]=names[i] end; return #out>0 and table.concat(out,", ") or "Any" end
        local lines={
            r.rev==0 and "Your officers haven't set up the recruiting page yet." or ("Recruiting: "..(r.open and "open" or "closed for now")),
            "Classes: "..list(r.classes,Rc.CLASS_NAMES).."    Roles: "..list(r.roles,Rc.ROLES),
            "Focus: "..list(r.focus,Rc.FOCUS)..(r.schedule~="" and ("    Raid nights: "..r.schedule) or ""),
            r.pitch~="" and r.pitch or "",
            r.contact~="" and ("Contact: "..r.contact) or "",
        }
        for i,l in ipairs(ui.recLines) do Theme.SetText(l,lines[i] or "","body") end
    end
    local msg=Rc.BuildMessage(o and c or r)
    Theme.SetText(ui.recMsg,msg or (o and "Set Recruiting to Open and save to get a message." or "Not recruiting right now, so there's no message to share."),"body")
    Theme.SetText(ui.recCount,msg and string.format((GW.L.UI_67B2E4FFE712 or "%d of %d characters"),#msg,Rc.MAX_MESSAGE) or "","help")
    local live=Rc.BuildMessage(r)~=nil
    C.SetShown(ui.recSelect,live); C.SetShown(ui.recTrade,live)
    -- The copy box stays open until the message changes.
    if ui.recCopyMsg and ui.recCopyMsg~=Rc.BuildMessage(r) then ui.recCopy:Hide(); ui.recCopyMsg=nil end
end

local builders={polls=buildPolls,mentors=buildMentors,recruit=buildRecruit}
local refreshers={polls=refreshPolls,mentors=refreshMentors,recruit=refreshRecruit}
Cm.STATUS={
    polls="Guild polls show only the counts. Nothing is posted to chat.",
    mentors="Mentoring is a friendly match-up, not a score. Contact each other in game.",
    recruit="Guild Gate never posts to chat for you. Messages are 255 characters at most.",
}
-- Make (once) and return the frame for a community view.
function Cm.Ensure(ui,id)
    if not Cm.VIEWS[id] then return nil end
    ui.frames=ui.frames or {}
    if not ui.frames[id] then
        local f=CreateFrame("Frame",nil,ui.root); f:SetAllPoints(); ui.frames[id]=f
        builders[id](ui,f)
    end
    return ui.frames[id]
end
function Cm.Refresh(ui,id)
    local f=Cm.Ensure(ui,id); if not f then return end
    refreshers[id](ui)
end
