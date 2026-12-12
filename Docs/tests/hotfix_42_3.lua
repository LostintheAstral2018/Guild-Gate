-- Only changed-path checks for 42.3; real addon modules, mocked game transport.
unpack=table.unpack
local root='/workspace/scratch/948fcf4ffec9/addon-recovery/working/GuildWaystation'
local count=0
local only=os.getenv("GW_TEST_ONLY")
local function check(v,m) count=count+1;assert(v,m) end
local function load(f,g) assert(loadfile(root..'/'..f))('GuildWaystation',g) end
time=function()return 1800000000 end;GetTime=function()return 100 end
local function fixture()
 local env={guild='A',open=false,timers={},sent={},native={}}
 local buckets={A={activities={},requests={},peers={}},B={activities={},requests={},peers={}}}
 local g={L={},Data={},VERSION='0.1.0-alpha.42.3',PREFIX='GWYS',Print=function()end,NoteError=function(k,e) error(k..':'..tostring(e)) end}
 CreateFrame=function()return {SetScript=function()end,RegisterEvent=function(_,e)check(not e:match('^GW_'),'private event registered natively');env.native[e]=true end}end
 g.Compat={HasNS=function(n,f)return n=='C_EventUtils' and f=='IsEventValid' end,PCallNS=function(n,f,e)return true,not e:match('^GW_') and e~='INVALID_EVENT' end,Plain=function(v)return v end,IsInGuild=function()return env.guild~=nil end,GetPlayerName=function()return 'Viewer' end,GetRealmName=function()return 'Realm' end,NamesEqual=function(a,b)return a==b end,After=function(t,fn)env.timers[#env.timers+1]=fn end,RegisterPrefix=function()return true end,Can=function()return false end,RankIsOfficer=function(rank)return rank==1 end,SendAddonMessage=function(prefix,msg,ch)env.sent[#env.sent+1]={guild=env.guild,msg=msg,ch=ch};return true end}
 g.Storage={GuildBucket=function()return buckets[env.guild],env.guild end,char={}}
 g.Identity={PlayerKey=function()return 'player' end,GuildKey=function()return env.guild end}
 g.Data.Members={All=function()return {{name='Organizer-Realm',rankIndex=3},{name='Relay-Realm',rankIndex=3},{name='Officer-Realm',shortName='Officer',rankIndex=1},{name='Member-Realm',rankIndex=3}}end}
 g.Shell={IsShown=function()return env.open end,Refresh=function()env.paints=(env.paints or 0)+1 end}
 load('Core/Events.lua',g);load('Core/Permissions.lua',g);load('Data/ActivityStore.lua',g);load('Data/RequestStore.lua',g);load('Core/Sync.lua',g)
 return g,buckets.A,env,buckets
end
local function act(id,rev) return {id=id or 'a1',rev=rev or 1,author='Organizer-Realm',title='Activity',kind='events',capacity=20,state='open',when='',where='',signups={}} end
local function req(id,rev) return {id=id or 'r1',rev=rev or 1,author='Organizer-Realm',title='Request',category='other',state='open',window='',offers={}} end
local function receive(g,r,sender,ch) return g.Sync.ApplyMessage(assert(g.Sync.EncodeActivity(r,'C')),sender or 'Organizer-Realm',ch or 'GUILD') end
local function request(g,r,sender,ch) return g.Sync.ApplyMessage(assert(g.Sync.EncodeRequest(r,'R')),sender or 'Organizer-Realm',ch or 'GUILD') end
if not only or only=="callbacks" then
 local g,b,e=fixture();e.open=true;load('Core/Addon.lua',g)
 -- Actual UI listener and actual Reminder registration share the private bus.
 load('Core/Reminders.lua',g);local reminders=0;g.Reminders.Reschedule=function()reminders=reminders+1 end;g.Reminders.Start();reminders=0
 check(g.Events.On('INVALID_EVENT',function()end)==false,'invalid game event accepted')
 check(g.Events.On('COMBAT_LOG_EVENT_UNFILTERED',function()end)==false,'denied game event accepted')
 g.Data.Activities.Create(act(),{remote=true})
 check((e.paints or 0)>0,'activity change did not refresh open shell')
 check(reminders>0,'activity change did not notify reminders')
 print('PASS private callbacks reach real shell/reminder registrations; native invalid and denied events blocked')
end
if not only or only=="authority" then
 local g,b=fixture();check(receive(g,act()),'author create')
 for _,ch in ipairs({'WHISPER','PARTY','RAID','UNKNOWN'})do check(not receive(g,act('bad'..ch), 'Organizer-Realm',ch),'bad transport accepted '..ch)end
 check(not g.Sync.ApplyMessage(assert(g.Sync.EncodeActivity(act('nilchannel'))),'Organizer-Realm',nil),'nil transport accepted')
 local forged=act('a1',900);forged.title='Forged'
 check(not receive(g,forged,'Relay-Realm'),'guild peer overwrote activity')
 check(b.activities.a1.title=='Activity','activity changed')
 check(not receive(g,forged,'Organizer-Otherrealm'),'cross realm short-name author collision')
 check(not g.Permissions.IsOfficerName('Officer-Otherrealm'),'cross realm officer collision')
 check(receive(g,act('a1',2),'Officer-Realm'),'trusted officer denied')
 check(receive(g,act('cached',800),'Relay-Realm'),'offline cache import denied')
 check(b.activities.cached._cacheRelay=='Relay-Realm','cache not marked provisional')
 check(receive(g,act('cached',2)),'author could not correct provisional high revision')
 check(b.activities.cached.rev==2 and not b.activities.cached._cacheRelay,'provisional not corrected')
 check(not receive(g,act('unknown'), 'Outsider-Realm'),'unknown cache sender accepted')
 local invalid=act('invalid');invalid.author='Unknown-Realm';check(not receive(g,invalid,'Relay-Realm'),'unknown cached author accepted')
 check(request(g,req()),'request author create')
 check(not request(g,req('r1',900),'Relay-Realm'),'peer overwrote request')
 check(request(g,req('cachedr',400),'Relay-Realm'),'request offline cache')
 check(request(g,req('cachedr',2)),'request author correction')
 check(b.requests.cachedr.rev==2,'request revision correction')
 check(request(g,req('r1',2),'Officer-Realm'),'request officer update')
 print('PASS transport boundary, canonical author/officer identity, provisional offline caches and authoritative correction')
end
if not only or only=="participation" then
 local g,b=fixture();local a=act();a.signups={{name='Member-Realm',role='damage'}};check(receive(g,a),'activity import')
 check(g.Data.Activities.Withdraw('a1',{name='Member-Realm',sender='Member-Realm',remote=true}),'withdraw')
 check(receive(g,a),'equal snapshot ignored')
 a.rev=3;check(receive(g,a),'newer author snapshot accepted')
 check(not g.Data.Activities.IsSigned(b.activities.a1,'Member-Realm'),'snapshot resurrected withdrawal')
 check(not g.Data.Activities.MergeSignups('a1',{{name='Member-Realm'}},'Relay-Realm',3),'unauthorized signup chunk')
 check(g.Data.Activities.MergeSignups('a1',{{name='Member-Realm'}},'Organizer-Realm',3),'authorized chunk denied')
 check(not g.Data.Activities.IsSigned(b.activities.a1,'Member-Realm'),'chunk resurrected withdrawal')
 check(not g.Data.Activities.MergeSignups('a1',{{name='Member-Realm'}},'Organizer-Realm',1),'stale chunk accepted')
 check(g.Data.Activities.SignUp('a1',{name='Member-Realm',sender='Member-Realm',remote=true,role='healer'}),'explicit rejoin denied')
 a.rev=4;check(receive(g,a),'new snapshot');check(g.Data.Activities._SignupOf(b.activities.a1,'Member-Realm').role=='healer','snapshot overwrote direct role')
 local r=req();r.offers={{name='Member-Realm',state='offered'}};check(request(g,r),'request import')
 check(g.Data.Requests.WithdrawOffer('r1',{name='Member-Realm',sender='Member-Realm',remote=true}),'offer withdrawal')
 r.rev=10;check(request(g,r),'new request snapshot');check(not g.Data.Requests.HasOffer(b.requests.r1,'Member-Realm'),'snapshot resurrected withdrawn offer')
 check(g.Data.Requests.Offer('r1',{name='Member-Realm',sender='Member-Realm',remote=true}),'explicit offer denied')
 print('PASS withdrawal markers, authorized same-revision chunks, stale-chunk rejection, explicit rejoin and direct role preservation')
end
if not only or only=="guildchange" then
 local g,b,e,bs=fixture();g.Sync.Init();local a=act('queued');a.author='Viewer';a.title='Old guild private activity';g.Sync.BroadcastActivity(a)
 check(g.Sync._QueueLength()>0,'queue not prepared');e.guild='B';g.Events.Dispatch('PLAYER_GUILD_UPDATE');e.open=true;g.Sync.Resume()
 for i=1,20 do local fn=table.remove(e.timers,1);if not fn then break end;fn()end
 for _,v in ipairs(e.sent)do check(not v.msg:find('Old guild private activity',1,true),'old guild queue leaked')end
 check(bs.A==b,'old saved bucket changed')
 -- Old scheduled callback must not revive state after a transition.
 e.guild='A';g.Sync.Resume();g.Sync.BroadcastActivity(a);local timers=e.timers;e.timers={};e.guild='B';g.Sync.Resume()
 for _,fn in ipairs(timers)do fn()end
 for _,v in ipairs(e.sent)do if v.guild=='B' then check(not v.msg:find('Old guild private activity',1,true),'old timer leaked')end end
 print('PASS paused queue and scheduled callbacks cleared on real guild change; old saved bucket retained')
end
if not only or only=="packing" then
 local g,b=fixture();local a=act('long');a.title=string.rep('|',30);a.when=string.rep('W',35);a.where=string.rep('L',35);a.description=string.rep('D',100)
 for i=1,12 do a.signups[i]={name='Playername'..i..'-Realm',role='damage',status='tentative',note=string.rep('\\',20)}end
 local msgs=g.Sync.ActivityMessages(a);check(#msgs>1,'long activity did not use parts')
 for _,m in ipairs(msgs)do check(#m<=255,'oversized activity part');check(g.Sync.ApplyMessage(m,'Relay-Realm','GUILD'),'long cache part rejected')end
 local saved=b.activities.long;check(saved.author==a.author and saved.kind==a.kind and saved.capacity==a.capacity and saved.state==a.state,'essential fields changed')
 check(#saved.signups==13,'signup entries lost')
 for i=1,12 do local s=g.Data.Activities._SignupOf(saved,'Playername'..i..'-Realm');check(s and s.role=='damage' and s.status=='tentative' and s.note==g.Data.Activities.CleanNote(a.signups[i].note),'signup corrupted')end
 print('PASS escaped long activity multi-part round trip preserves organizer/state/type/capacity and all whole signup entries')
end
if not only or only=="limits" then
 local g,b,e=fixture()
 local r=req('huge');for i=1,30 do r.offers[i]={name='LongMembername'..i..'-Realm',state='offered'}end
 local ok,why=g.Sync.BroadcastRequest(r)
 check(not ok and why=='size','oversized request claimed queued')
 check(g.Sync._QueueLength()==0,'oversized request queued')
 check(g.Sync.StatusText():find('could not be shared',1,true),'unsent request status hidden')
 local a=act('missingauthor');local m=g.Sync.EncodeActivity(a):gsub('Organizer%-Realm','')
 check(not g.Sync.ApplyMessage(m,'Relay-Realm','GUILD'),'blank organizer became relay')
 check(g.Sync.ApplyMessage('1|W|pending|Member-Realm','Member-Realm','GUILD'),'early withdrawal not parked')
 check(g.Sync._Parked()==1,'missing early operation');e.guild='B';g.Events.Dispatch('PLAYER_GUILD_UPDATE');g.Sync.Resume()
 check(g.Sync._Parked()==0,'old guild parked operation survived')
 e.guild='A';g.Sync.Resume();local q=act('sameguild');q.author='Viewer';g.Sync.BroadcastActivity(q);local before=g.Sync._QueueLength();g.Sync.Init();g.Events.Dispatch('PLAYER_GUILD_UPDATE')
 check(g.Sync._QueueLength()>=before,'same guild roster event dropped queue')
 print('PASS oversized requests remain local with clear notice, blank authors refused, parked work scoped and same-guild queues retained')
end
print('PASS '..count..' focused assertions for Guild Gate 42.3')
