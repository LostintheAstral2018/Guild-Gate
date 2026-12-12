-- 42.4-only regression checks; real modules, simulated transport.
unpack=table.unpack
local root='/workspace/scratch/948fcf4ffec9/addon-recovery/working/GuildWaystation'
local count=0
local only=os.getenv("GW_TEST_ONLY")
local function check(v,m)count=count+1;assert(v,m)end
local function load(f,g)assert(loadfile(root..'/'..f))('GuildWaystation',g)end
local tick=1800000000
time=function()return tick end;GetTime=function()return tick end
local function fixture()
 local env={guild='A',open=false,timers={},sent={},native={}}
 local buckets={A={activities={},requests={},peers={}},B={activities={},requests={},peers={}}}
 local g={L={},Data={},VERSION='0.1.0-alpha.42.4',PREFIX='GWYS',Print=function()end,NoteError=function(k,e) error(k..':'..tostring(e)) end}
 CreateFrame=function()return {SetScript=function()end,RegisterEvent=function(_,e)check(not e:match('^GW_'),'private event registered natively');env.native[e]=true end}end
 g.Compat={HasNS=function(n,f)return n=='C_EventUtils' and f=='IsEventValid' end,PCallNS=function(n,f,e)return true,not e:match('^GW_') and e~='INVALID_EVENT' end,Plain=function(v)return v end,IsInGuild=function()return env.guild~=nil end,GetPlayerName=function()return 'Viewer' end,GetRealmName=function()return 'Realm' end,NamesEqual=function(a,b)return a==b end,After=function(t,fn)env.timers[#env.timers+1]=fn end,RegisterPrefix=function()return true end,Can=function()return false end,RankIsOfficer=function(rank)return rank==1 end,SendAddonMessage=function(prefix,msg,ch)env.sent[#env.sent+1]={guild=env.guild,msg=msg,ch=ch};return true end}
 g.Storage={GuildBucket=function()return buckets[env.guild],env.guild end,char={}}
 g.Identity={PlayerKey=function()return 'player' end,GuildKey=function()return env.guild end}
 g.Data.Members={All=function()return {{name='Organizer-Realm',rankIndex=3},{name='Relay-Realm',rankIndex=3},{name='Officer-Realm',shortName='Officer',rankIndex=1},{name='Member-Realm',rankIndex=3}}end}
 g.Shell={IsShown=function()return env.open end,Refresh=function()env.paints=(env.paints or 0)+1 end}
 load('Core/Events.lua',g);load('Core/Permissions.lua',g);load('Data/ActivityStore.lua',g);load('Data/RequestStore.lua',g);load('Core/Sync.lua',g)
 return g,buckets.A,env,buckets
end

local function request(id,rev,n)
 local r={id=id or 'large',rev=rev or 1,author='Organizer-Realm',title=string.rep('T',55),category='other',state='open',window=string.rep('W',35),description=string.rep('D',175),offers={}}
 for i=1,(n or 70)do r.offers[i]={name='Player'..i..'-Realm',state=i==1 and 'accepted' or 'offered'}end
 r.accepted=n==0 and nil or 'Player1-Realm'
 return r
end
local function send(g,list,sender)
 local ok,why
 for _,m in ipairs(list)do check(#m<=255,'wire over 255');ok,why=g.Sync.ApplyMessage(m,sender or 'Organizer-Realm','GUILD');check(ok,'part refused '..tostring(why))end
 return ok,why
end
local function fields(m)
 local out={};for f in (m..'|'):gmatch('(.-)|')do out[#out+1]=f end;return out
end
local function change(m,i,val)local f=fields(m);f[i]=tostring(val);return table.concat(f,'|')end
-- Complete text must trigger multipart even when the protected list is small.
if not only or only=="text" then
 local g,b=fixture();local r=request('text',1,0);r.title='Symbols | and \\ plus '..string.rep('é',15);r.description=string.rep('D|\\',50)
 local list=assert(g.Sync.RequestMessages(r));check(#list>1,'long optional text silently trimmed')
 local ok,why=send(g,list);check(why=='request-complete','no completion acknowledgement')
 local saved=b.requests.text;check(saved.title==r.title and saved.description==r.description and saved.window==r.window,'full text not preserved')
 check(g.Sync._RequestParts()==0,'completed assembly retained')
 local small=request('small',1,0);small.title='Short';small.window='';small.description='';small.accepted=nil
 local ms=assert(g.Sync.RequestMessages(small));check(#ms==1 and ms[1]:match('^1|R|'),'legacy small R changed');send(g,ms)
 print('PASS full text preservation and unchanged small-record wire format')
end
-- Out of order and duplicate packets, one atomic final store update, all offers.
if not only or only=="assembly" then
 local g,b=fixture();local r=request();local list=assert(g.Sync.RequestMessages(r));check(#list>5,'large sample too small')
 for i=#list,2,-1 do check(g.Sync.ApplyMessage(list[i],'Organizer-Realm','GUILD'),'reverse part refused');check(b.requests.large==nil,'partial created visible request')end
 check(g.Sync.ApplyMessage(list[2],'Organizer-Realm','GUILD'),'identical duplicate refused')
 check(g.Sync.ApplyMessage(list[1],'Organizer-Realm','GUILD'),'final part failed')
 local s=b.requests.large;check(#s.offers==70 and s.accepted==r.accepted and s.author==r.author,'full offer record changed')
 for i=1,70 do check(s.offers[i].name==r.offers[i].name and s.offers[i].state==r.offers[i].state,'offer changed')end
 print('PASS out-of-order complete assembly, duplicate tolerance, no partial visible data, all offers retained')
end
-- Existing records survive omission, mixed senders, same revision conflicts and corruption.
if not only or only=="conflict" then
 local g,b=fixture();local original=request('mix',1,0);original.title='Original';original.description='';original.window='';send(g,assert(g.Sync.RequestMessages(original)))
 local a=request('mix',2,40);local c=request('mix',2,40);c.description='Different '..c.description
 local ma,mc=assert(g.Sync.RequestMessages(a)),assert(g.Sync.RequestMessages(c))
 check(fields(ma[1])[5]~=fields(mc[1])[5],'different content shared token')
 for i=1,#ma-1 do check(g.Sync.ApplyMessage(ma[i],'Organizer-Realm','GUILD'),'partial A')end
 check(g.Sync.ApplyMessage(mc[#mc],'Organizer-Realm','GUILD'),'partial C')
 check(g.Sync.ApplyMessage(ma[#ma],'Relay-Realm','GUILD'),'other sender stage')
 check(b.requests.mix.title=='Original','partial mixed record overwritten')
 local bad=ma[#ma]:sub(1,-2)..'X';local ok=g.Sync.ApplyMessage(bad,'Organizer-Realm','GUILD');check(not ok,'checksum corruption accepted')
 check(b.requests.mix.title=='Original','corrupt record changed saved state')
 send(g,ma);check(b.requests.mix.rev==2 and #b.requests.mix.offers==40,'retry after corruption failed')
 local f=fields(ma[1]);f[8]=f[8]..'X';check(g.Sync.ApplyMessage(ma[1],'Officer-Realm','GUILD'),'officer initial part');check(not g.Sync.ApplyMessage(table.concat(f,'|'),'Officer-Realm','GUILD'),'conflicting duplicate accepted')
 print('PASS missing/mixed/corrupt parts leave existing data intact; complete retry succeeds')
end
-- Final store authority, newer record and pending member action always win.
if not only or only=="authority" then
 local g,b=fixture();local r=request('auth',1,2);send(g,assert(g.Sync.RequestMessages(r)))
 local newer=request('auth',2,40);local msgs=assert(g.Sync.RequestMessages(newer))
 for i=1,#msgs-1 do check(g.Sync.ApplyMessage(msgs[i],'Relay-Realm','GUILD'),'relay staging denied too early')end
 check(not g.Sync.ApplyMessage(msgs[#msgs],'Relay-Realm','GUILD'),'non-author complete overwrite accepted')
 check(b.requests.auth.rev==1,'unauthorized modified existing request')
 send(g,msgs,'Officer-Realm');check(b.requests.auth.rev==2,'officer update failed')
 local old=request('auth',1,40);send(g,assert(g.Sync.RequestMessages(old)));check(b.requests.auth.rev==2,'stale multipart replaced newer')
 local offline=request('cache',1,30);send(g,assert(g.Sync.RequestMessages(offline)),'Relay-Realm');check(b.requests.cache._cacheRelay=='Relay-Realm','offline cache lost')
 local pending=request('pending',1,3);local pm=assert(g.Sync.RequestMessages(pending));check(g.Sync.ApplyMessage('1|U|pending|Player2-Realm','Player2-Realm','GUILD'),'pending withdraw not parked');send(g,pm)
 check(not g.Data.Requests.HasOffer(b.requests.pending,'Player2-Realm'),'parked withdrawal not replayed after assembly')
 print('PASS existing author/officer/offline rules, stale revision safety and parked withdrawal replay')
end
-- Timeouts, guild change, bad envelope and per-record/concurrent/aggregate limits.
if not only or only=="bounds" then
 local g,b,e=fixture();local list=assert(g.Sync.RequestMessages(request('expired',1,30)))
 check(g.Sync.ApplyMessage(list[1],'Organizer-Realm','GUILD'),'initial expiry stage');tick=tick+301
 check(g.Sync._RequestParts()==0,'expired assembly retained');check(g.Sync.ApplyMessage(list[#list],'Organizer-Realm','GUILD'),'post-expiry part denied');check(not b.requests.expired,'expired incomplete stored')
 e.guild='B';g.Sync.Resume();check(g.Sync._RequestParts()==0,'old guild partial survived');e.guild='A';g.Sync.Resume()
 check(not g.Sync.ApplyMessage(change(list[1],7,257),'Organizer-Realm','GUILD'),'too many parts accepted')
 check(not g.Sync.ApplyMessage(change(list[1],6,0),'Organizer-Realm','GUILD'),'zero part accepted')
 check(not g.Sync.ApplyMessage(change(list[1],5,'16385.1'),'Organizer-Realm','GUILD'),'oversized declared bytes')
 check(not g.Sync.ApplyMessage(list[1],'Organizer-Realm','WHISPER'),'multipart whisper accepted')
 local big=request('big',1,201);check(not g.Sync.RequestMessages(big),'more than200 offers encoded')
 for i=1,16 do local m=assert(g.Sync.RequestMessages(request('pending'..i,1,20)));check(g.Sync.ApplyMessage(m[1],'Organizer-Realm','GUILD'),'bounded stage refused')end
 local seventeenth=assert(g.Sync.RequestMessages(request('seventeenth',1,20)));check(not g.Sync.ApplyMessage(seventeenth[1],'Organizer-Realm','GUILD'),'concurrent cap exceeded')
 local n,bytes=g.Sync._RequestParts();check(n==16 and bytes<=65536,'staging limits exceeded')
 tick=tick+301;check(g.Sync._RequestParts()==0,'expiry failed to release capacity')
 print('PASS expiry, guild isolation, malformed envelope rejection and bounded staging')
end
-- Real broadcast + dump paths queue and deliver every part beyond64 active slots.
if not only or only=="queues" then
 local g,b,e=fixture();g.Compat.MAX_MESSAGE=180;local r=request('hugequeue',1,200)
 for i=1,200 do r.offers[i].name=string.rep('M',30)..i..'-Realm' end
 local list=assert(g.Sync.RequestMessages(r));check(#list>64,'queue sample must exceed64 parts')
 local ok,why=g.Sync.BroadcastRequest(r);check(ok and why=='queued','multipart broadcast failed');check(g.Sync._QueueLength()==#list,'multipart tail dropped')
 e.open=true;g.Sync.Resume();for i=1,1000 do local fn=table.remove(e.timers,1);if not fn then break end;tick=tick+1;fn()end
 check(#e.sent==#list,'broadcast did not send all pieces')
 local rx,rb=fixture();for _,m in ipairs(e.sent)do check(rx.Sync.ApplyMessage(m.msg,'Organizer-Realm','GUILD'),'queued part reception failed')end
 check(#rb.requests.hugequeue.offers==200,'largest supported offers lost')
 local dg,db,de=fixture();dg.Compat.MAX_MESSAGE=180;dg.Compat.GetPlayerName=function()return 'Organizer-Realm' end;db.requests.hugequeue=r;de.open=true;local dumped=dg.Sync._DumpNow();check(dumped,'snapshot dump failed')
 for i=1,1000 do local fn=table.remove(de.timers,1);if not fn then break end;tick=tick+1;fn()end
 local got=0;for _,m in ipairs(de.sent)do if m.msg:match('^1|u|hugequeue|')then got=got+1 end end;check(got==#list,'snapshot dump lost multipart tail')
 print('PASS real broadcast/snapshot queue paths deliver every piece beyond64 slots')
end
if not only or only=="edges" then
 local g,b,e=fixture();local r=request('retry',1,30);local msgs=assert(g.Sync.RequestMessages(r))
 check(g.Sync.ApplyMessage(msgs[1],'Organizer-Realm','GUILD'),'initial retry fragment');tick=tick+301;check(g.Sync._RequestParts()==0,'expired group not cleared')
 send(g,msgs);check(b.requests.retry and #b.requests.retry.offers==30,'same snapshot retry blocked by dedupe')
 local legacy,lb=fixture();assert(loadfile('/workspace/scratch/948fcf4ffec9/addon-recovery/deep-review/guild-before-42.4/Core/Sync.lua'))('GuildWaystation',legacy)
 for _,m in ipairs(msgs)do legacy.Sync.ApplyMessage(m,'Organizer-Realm','GUILD')end
 check(lb.requests.retry==nil,'42.3 receiver ingested partial unsupported format')
 local gm,bm=fixture();local refused=false
 for group=1,16 do
  for part=1,20 do
   local m='1|u|mem'..group..'|1|16384.1|'..part..'|100|'..string.rep('x',200)
   check(gm.Sync.ApplyMessage(m,'Organizer-Realm','GUILD'),'staging below aggregate cap refused')
  end
 end
 for group=1,16 do
  local ok,why=gm.Sync.ApplyMessage('1|u|mem'..group..'|1|16384.1|21|100|'..string.rep('x',200),'Organizer-Realm','GUILD')
  if not ok and why=='parts-limit' then refused=true end
  local _,bytes=gm.Sync._RequestParts();check(bytes<=65536,'aggregate memory cap exceeded')
 end
 check(refused,'aggregate cap never enforced')
 print('PASS same-snapshot retry after expiry, old receiver safely ignores multipart, aggregate64KB limit')
end
print('PASS '..count..' multipart-request focused assertions')
