-- Focused regressions only. Run with run_lua.py outside WoW.
local root = ...
local failures, checks = 0, 0
local function check(ok, label)
 checks = checks + 1
 if not ok then failures = failures + 1; print('FAIL: ' .. label) end
end
local function fixture(count)
 local GW = { VERSION='0.1.0-alpha.42.2', PREFIX='GWYS', L={}, Data={} }
 local epoch, timers, sent, open = 1800000000, {}, {}, true
 time = function() return epoch end
 GetTime = time
 GW.Shell = { IsShown=function() return open end }
 GW.Storage = { GuildBucket=function() return {peers={}} end }
 GW.Compat = {
  IsInGuild=function() return true end, GetPlayerName=function() return 'Alice' end,
  SendAddonMessage=function(_,msg,channel) sent[#sent+1]={msg=msg,channel=channel}; return true end,
  After=function(delay,fn) timers[#timers+1]={at=epoch+delay,fn=fn} end,
 }
 local acts={}
 for i=1,count do acts[i]={id='a'..i,author='Alice',rev=1,title='Activity '..i,signups={}} end
 GW.Data.Activities={ Query=function() return acts end }
 assert(loadfile(root..'/Core/Sync.lua'))('GuildWaystation',GW)
 local function advance()
  table.sort(timers,function(a,b)return a.at<b.at end)
  local t=table.remove(timers,1)
  if not t then return false end
  epoch=t.at;t.fn();return true
 end
 local function drain()
  local i=0
  while advance() do i=i+1;assert(i<5000,'timer did not finish') end
 end
 return GW, sent, advance, drain, function(v)open=v end
end
local GW=fixture(0)
check(GW.Sync.CompareVersions('0.1.0-alpha.42.2','0.1.0-alpha.42.1')==1,'new hotfix sorts newer')
check(GW.Sync.CompareVersions('0.1.0-alpha.42','0.1.0-alpha.42.1')==-1,'base alpha sorts before hotfix')
check(GW.Sync.CompareVersions('0.1.0-alpha.42.1','0.1.0-alpha.42.1')==0,'identical versions match')
check(GW.Sync.CompareVersions('0.1.0','0.1.0-alpha.999.99')==1,'release sorts after prerelease')
check(GW.Sync.CompareVersions('0.1.0-beta.1','0.1.0-alpha.42.2')==1,'beta sorts after alpha')
check(GW.Sync.CompareVersions('0.1.0-alpha.42broken','0.1.0')==nil,'malformed version rejected')
do
 local gw,sent,advance,drain,setOpen=fixture(100)
 gw.Sync._DumpNow()
 gw.Sync._DumpNow() -- repeated hello must not discard or duplicate backlog
 for i=1,5 do advance() end
 setOpen(false);gw.Sync.Pause();drain()
 local stopped=#sent
 check(stopped<100,'snapshot can pause while window closed')
 gw.Sync.SendRaw({1,'P','check','test'}) -- ordinary queued operation survives backlog
 setOpen(true);gw.Sync.Resume();drain()
 local seen,duplicates={},0
 for _,item in ipairs(sent) do
  local id=item.msg:match('^1|C|([^|]+)|')
  if id then if seen[id] then duplicates=duplicates+1 end;seen[id]=true end
  check(#item.msg<=255,'message cap')
  check(item.channel=='GUILD','guild channel preserved')
 end
 local n=0;for _ in pairs(seen) do n=n+1 end
 check(n==100,'all 100 activity snapshots sent (beyond active queue cap)')
 check(duplicates==0,'repeated snapshot request does not duplicate pending records')
 check(#sent==101,'ordinary message also sent')
 check(gw.Sync._QueueLength()==0,'all queued work drains')
end
do
 local gw,sent,_,drain,setOpen=fixture(100)
 setOpen(false);gw.Sync._DumpNow();drain()
 check(#sent==0,'closed window does not send snapshot')
 setOpen(true);gw.Sync.Resume();drain()
 check(#sent==100,'closed snapshot resumes completely')
end
print(string.format('%d checks, %d failures',checks,failures))
assert(failures==0,'regressions failed')
