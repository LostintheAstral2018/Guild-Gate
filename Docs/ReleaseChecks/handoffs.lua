local root=...
local checks=0
local function check(ok,label) checks=checks+1;assert(ok,label) end
local epoch=1800000000
time=function() return math.floor(epoch) end
GetTime=function() return epoch end
local timers,bus,clients,history={},{},{},{}
local members={{name="Alice"},{name="Bob"},{name="Cara"}}
local function fixture(name,legacy)
    local GW={VERSION="0.1.17",PREFIX="GWYS",Data={},L={}}
    local b={activities={},requests={},peers={}}
    GW._guild="test-guild";GW._online=true;GW._canPost=true
    GW.Compat={GetPlayerName=function() return name end,GetRealmName=function() return "Realm" end,
        IsInGuild=function() return GW._guild~=nil end,Plain=function(v) return v end,
        Can=function() return GW._canPost end,GetPlayerGuildInfo=function() return {name="Guild",realm="Realm"} end,
        After=function(delay,fn) timers[#timers+1]={at=epoch+delay,fn=fn} end,
        SendAddonMessage=function(_,msg,channel)
            history[#history+1]={msg=msg,sender=name,channel=channel}
            bus[#bus+1]={msg=msg,sender=name,channel=channel,guild=GW._guild}
            return true
        end}
    GW.Permissions=nil
    GW.Identity={GuildKey=function() return GW._guild end}
    GW.Storage={char={},GuildBucket=function() return b,GW._guild end}
    GW.Data.Members={All=function() return members end}
    GW.Shell={IsShown=function() return GW._online end}
    GW.Events={Dispatch=function() end}
    GW.Time={Sanitize=function(t) return tonumber(t) end}
    GW.Plural=function(n,_,_,one,many) return string.format(n==1 and one or many,n) end
    for _,f in ipairs({"Core/Permissions.lua","Data/ActivityStore.lua","Data/Cohosts.lua","Core/Sync.lua","Data/Roster.lua","Data/Handoffs.lua"}) do
        if not legacy or f~="Data/Handoffs.lua" then assert(loadfile(root.."/"..f))("GuildWaystation",GW) end
    end
    GW._bucket=b;clients[name]=GW
    return GW
end
local function drain()
    local guard=0
    while #bus>0 or #timers>0 do
        guard=guard+1;assert(guard<20000,"network did not settle")
        while #bus>0 do
            local p=table.remove(bus,1)
            for name,GW in pairs(clients) do
                if GW._online and GW._guild==p.guild and name~=p.sender
                    and not (GW._dropCommit and p.msg:match('^1|HC|')) then
                    GW.Sync.ApplyMessage(p.msg,p.sender,p.channel)
                end
            end
        end
        table.sort(timers,function(a,b) return a.at<b.at end)
        local t=table.remove(timers,1)
        if t then epoch=t.at;t.fn() end
    end
end
local alice,bob,cara=fixture("Alice"),fixture("Bob"),fixture("Cara")
local function seed(id,approval)
    for _,g in pairs(clients) do
        assert(g.Data.Activities.Create({id=id,author="Alice",title="Guild run",description="Bring potions",
            where="Westfall",when="Tonight",capacity=3,size=5,needs={tank=1,healer=1,damage=1},
            startAt=epoch+3600,recur="weekly",approvalRequired=approval,
            signups={{name="Alice",role="tank"},{name="Bob",role="healer"},{name="Cara",role="damage"}}},
            {remote=true,silent=true}))
        local a=g.Data.Activities._Raw(id)
        a.roster={rev=2,by="Alice",slots={[1]="Alice",[2]="Bob"},bench={"Cara"}}
        a.cohost={rev=1,state="active",name="Bob",activityRev=1}
    end
end
seed("a1")
alice.Storage.char.privateNotes={secret="private-secret"}
alice.Data.Activities._Raw("a1")._approvalRequests={private={state="approved",note="private-secret"}}
check(not bob.Data.Handoffs.Offer("a1","test-guild",0,"Cara"),"non-owner cannot offer")
check(not alice.Data.Handoffs.Offer("a1","other-guild",0,"Bob"),"guild mismatch rejected")
check(not alice.Data.Handoffs.Offer("a1","test-guild",0,"Outsider"),"outsider rejected")
check(alice.Data.Handoffs.Offer("a1","test-guild",0,"Bob"),"owner offers")
drain()
local h=bob.Data.Handoffs.Get("a1")
check(h and h.state=="offered" and not h.stale,"recipient gets exact offer")
check(not cara.Data.Handoffs.Respond("a1","test-guild",h.rev,true),"other attendee cannot accept")
check(not bob.Data.Handoffs.Respond("a1","test-guild",h.rev+1,true),"stale offer rejected")
check(bob.Data.Handoffs.Respond("a1","test-guild",h.rev,true),"recipient accepts")
drain()
local successor=bob.Data.Activities.Get(h.newId)
check(successor and successor.author=="Bob","accepted recipient owns successor")
check(successor.title=="Guild run" and successor.description=="Bring potions","details preserved")
check(#successor.signups==3 and successor.signups[3].role=="damage","attendees and roles preserved")
check(successor.roster.by=="Bob" and successor.roster.slots[2]=="Bob" and successor.roster.bench[1]=="Cara","roster preserved with new authority")
check(not bob.Data.Activities._Raw(h.newId)._approvalRequests and not bob.Storage.char.privateNotes,"private requests and character notes are not copied")
check(successor.recur=="weekly" and successor.series==h.newId,"weekly series moves to new authority")
check(bob.Data.Activities.CanEdit(successor),"new organizer can edit")
check(not alice.Data.Activities.CanEdit(alice.Data.Activities.Get(h.newId)),"former organizer cannot edit successor")
for _,g in pairs(clients) do
    check(g.Data.Activities.Get("a1").state=="cancelled","old post closes on every client")
    check(g.Data.Activities.Get(h.newId).author=="Bob","guild clients converge on new organizer")
end
check(not bob.Data.Cohosts.CanAssist(h.newId,"Alice"),"co-host grant not inherited")
check(alice.Data.Handoffs.Get("a1").state=="complete","receipt confirms completion to donor")
local commit
for _,p in ipairs(history) do
    check(#p.msg<=255 and p.channel=="GUILD","bounded guild-only messages")
    if p.msg:match("^1|HC|") then commit=p.msg end
    check(not p.msg:find("private-secret",1,true),"private data excluded")
end
check(commit~=nil,"commit exercised through production transport")
check(bob.Sync.ApplyMessage(commit,"Alice","GUILD"),"duplicate commit acknowledged")
drain()
local count=0;for _ in pairs(bob._bucket.activities) do count=count+1 end
check(count==2,"duplicate commit creates no duplicate event")
check(not bob.Sync.ApplyMessage(commit,"Cara","GUILD"),"forged sender cannot hand off")
seed("decline")
assert(alice.Data.Handoffs.Offer("decline","test-guild",0,"Bob"));drain()
local d=bob.Data.Handoffs.Get("decline")
check(bob.Data.Handoffs.Respond("decline","test-guild",d.rev,false),"recipient declines")
drain()
check(alice.Data.Activities.Get("decline").state~="cancelled" and alice.Data.Handoffs.Get("decline").state=="none","decline preserves owner and event")
seed("stale")
assert(alice.Data.Handoffs.Offer("stale","test-guild",0,"Bob"));drain()
bob.Data.Activities._Raw("stale").roster.rev=3
check(not bob.Data.Handoffs.Respond("stale","test-guild",1,true),"changed roster blocks stale acceptance")
assert(alice.Data.Handoffs.Revoke("stale","test-guild",1));drain()
check(bob.Data.Handoffs.Get("stale").state=="none","revocation reaches recipient")
seed("permission")
assert(alice.Data.Handoffs.Offer("permission","test-guild",0,"Bob"));drain()
bob._canPost=false
check(not bob.Data.Handoffs.Respond("permission","test-guild",1,true),"recipient needs posting permission")
bob._canPost=true
seed("offline",true)
assert(alice.Data.Handoffs.Offer("offline","test-guild",0,"Bob"));drain()
alice._online=false
assert(bob.Data.Handoffs.Respond("offline","test-guild",1,true));drain()
check(alice.Data.Activities.Get("offline").state~="cancelled","offline donor does not transfer early")
alice._online=true
for _,p in ipairs(bob.Data.Handoffs.SnapshotFields()) do bob.Sync.SendRaw(p) end
drain()
local off=bob.Data.Handoffs.Get("offline")
check(off.state=="complete" and bob.Data.Activities.Get(off.newId).approvalRequired,"reopen retries approval-only handoff")
local old=alice.Data.Activities._Raw("offline")
check(old.author=="Alice","historical author stays immutable")
seed("guildswitch")
assert(alice.Data.Handoffs.Offer("guildswitch","test-guild",0,"Bob"));drain()
bob._guild="other-guild"
check(not bob.Data.Handoffs.Respond("guildswitch","test-guild",1,true),"guild switch cannot leak response")
bob._guild="test-guild"
local before=#history
check(not alice.Sync.SendControlBatch({{1,"HO","oversize",1,string.rep("x",300)}}),"oversized batch fails before admission")
drain();check(#history==before,"failed batch sends no partial operation")
seed('late-commit')
assert(alice.Data.Handoffs.Offer('late-commit','test-guild',0,'Bob'));drain()
bob._dropCommit=true
assert(bob.Data.Handoffs.Respond('late-commit','test-guild',1,true));drain()
check(alice.Data.Handoffs.Get('late-commit').state=='committed','lost commit remains explicitly unfinished')
check(not bob.Data.Activities.Get(bob.Data.Handoffs.Get('late-commit').newId),'lost commit does not invent a successor')
bob._dropCommit=false
for _,p in ipairs(alice.Data.Handoffs.SnapshotFields()) do alice.Sync.SendRaw(p) end
drain()
check(alice.Data.Handoffs.Get('late-commit').state=='complete','reopen commit retry recovers after disconnect')
seed('pending',true)
alice.Data.Activities._Raw('pending')._approvalRequests={pending={name='Cara',seq=1,state='pending',at=epoch}}
check(not alice.Data.Handoffs.Offer('pending','test-guild',0,'Bob'),'unanswered approvals must be reviewed before offer')
local legacy=fixture('Dana',true)
seed('large')
for _,g in pairs(clients) do
    local a=g.Data.Activities._Raw('large')
    a.capacity,a.size=40,40
    for i=4,60 do a.signups[#a.signups+1]={name='Guildmate'..i,role='damage',note='Bring potions'} end
    for i=1,40 do a.roster.slots[i]=a.signups[i].name end
    a.roster.bench={}
    for i=41,60 do a.roster.bench[#a.roster.bench+1]=a.signups[i].name end
end
assert(alice.Data.Handoffs.Offer('large','test-guild',0,'Bob'));drain()
assert(bob.Data.Handoffs.Respond('large','test-guild',1,true));drain()
local large=bob.Data.Handoffs.Get('large')
check(#legacy.Data.Activities.Get(large.newId).signups==60,'legacy peer receives full 40-player roster plus 20 waiting')
check(legacy.Data.Activities.Get('large').state=='cancelled','legacy peer closes original post without new handoff messages')
check(bob.Data.Activities.Get(large.newId).roster.slots[40]=='Guildmate40','fortieth assigned player preserved')
check(#bob.Data.Activities.Get(large.newId).roster.bench==20,'all twenty bench entries preserved')
print(checks.." handoff assertions passed (four simulated clients including one legacy peer, production stores and transport)")
