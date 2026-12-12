-- Guild Diplomacy: explicit, addressed exchanges. Never uses the guild-state
-- protocol or exports private notes. A whisper proves a character sender, NOT
-- that character's guild/rank: officers must confirm the saved representative.
local ADDON, GW = ...
local DS = {}
GW.DiplomacySync = DS
DS.PREFIX = 'GWDP'
DS.VERSION = 1
local unpack = unpack or table.unpack
local MAX_BYTES, CHUNK, MAX_PARTS = 255, 180, 32
local MAX_QUEUE, MAX_BUFFERS, TTL = 8, 32, 90
local queue, buffers, completed = {}, {}, {}
local busy, initialized, prefixReady, sequence = false, false, false, 0
local epoch, currentGuild, lastError = 0, nil, nil
local pumping
local snapshotActive=false
local refreshSent,refreshAnswered=-1000,-1000

local function plain(v)
    if GW.Compat and GW.Compat.Plain then return GW.Compat.Plain(v) end
    return v
end
local function model() return GW.Data and GW.Data.Diplomacy end
local function clock()
    local f = GetTime or time
    if type(f) == 'function' then local ok,n=pcall(f); if ok and type(n)=='number' then return n end end
    return 0
end
local function stamp()
    if type(time)=='function' then local ok,n=pcall(time);if ok and type(n)=='number' then return math.floor(n) end end
    return math.floor(clock())
end
local function guildKey()
    if not (GW.Identity and GW.Identity.GuildKey) then return nil end
    local k=plain(GW.Identity.GuildKey())
    return type(k)=='string' and k~='' and k or nil
end
local function officer()
    return GW.Permissions and GW.Permissions.IsOfficer and GW.Permissions.IsOfficer()==true
end
local function notify()
    if GW.Events and GW.Events.Dispatch then GW.Events.Dispatch('GW_DIPLOMACY') end
end
local function fail(why)
    lastError=why or 'unavailable'; notify(); return false,lastError
end
-- Do not use NamesEqual: its realm-stripping behavior is too broad here.
local function normalize(name)
    name=plain(name)
    if type(name)~='string' or name=='' or #name>96 or name:find('[%c|%%]') then return nil end
    name=name:match('^%s*(.-)%s*$')
    local who,realm=name:match('^([^%-]+)%-(.+)$')
    if not who then
        who=name
        realm=GW.Compat and GW.Compat.GetRealmName and plain(GW.Compat.GetRealmName())
    end
    if type(realm)~='string' or realm=='' or who:find('%s') then return nil end
    realm=realm:gsub('%s','')
    if realm=='' then return nil end
    return string.lower(who..'-'..realm)
end
DS.NormalizeName=normalize
local function same(a,b)
    local x,y=normalize(a),normalize(b)
    return x~=nil and y~=nil and x==y
end
local function localSender(sender)
    local me=GW.Compat and GW.Compat.GetPlayerName and GW.Compat.GetPlayerName()
    return same(sender,me)
end
local function officerSender(sender)
    if not normalize(sender) then return false end
    if localSender(sender) then return officer() end
    local M=GW.Data and GW.Data.Members
    if not (M and M.All and GW.Permissions and GW.Permissions.IsOfficerName) then return false end
    for _,m in ipairs(M.All() or {}) do
        if same(sender,m.name) then
            return GW.Permissions.IsOfficerName(m.name)==true
        end
    end
    return false
end
local function contactFor(sender)
    local D=model()
    if not (D and D.Contacts) then return nil end
    for _,c in ipairs(D.Contacts() or {}) do
        if c.representative==true and same(sender,c.mainContact) then return c end
    end
end
local function contactById(id)
    local D=model();local c=D and D.GetContact and D.GetContact(id)
    if not (c and c.representative==true and normalize(c.mainContact)) then return nil end
    return c
end
local function agreement(id)
    local D=model();if not D then return nil end
    local a=D.GetAgreement and D.GetAgreement(id)
    if a then return a end
    if D.GetIncoming then a=D.GetIncoming(id);if a then return a end end
    for _,v in ipairs(D.Inbox and D.Inbox() or {}) do if v.id==id then return v end end
end
local function count(t) local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function reportTransfer(q,ok,why)
    if q.report then
        local handled,err=pcall(q.report,ok,why)
        if not handled and GW.NoteError then GW.NoteError('diplomacy-send-status',err) end
    end
end
local function resetGuild()
    local k=guildKey()
    if k~=currentGuild then
        local previous=queue
        epoch=epoch+1;currentGuild=k;queue={};buffers={};completed={};busy=false;snapshotActive=false
        -- Refresh limits belong to the current guild, not the previous one.
        refreshSent,refreshAnswered=-1000,-1000
        for _,q in ipairs(previous)do reportTransfer(q,false,'authority-or-contact-changed') end
    end
    return k
end
local function prune()
    local t=clock()
    for k,v in pairs(buffers)do if t-v.at>TTL then buffers[k]=nil end end
    for k,v in pairs(completed)do if t-v>300 then completed[k]=nil end end
end

-- Only these fields can ever cross the wire. Unknown/private fields are ignored.
local SCHEMA={
    proposal={'id','title','terms','originGuild','remoteGuild','revision'},
    decision={'id','title','terms','originGuild','remoteGuild','revision','decision'},
    contact={'id','guildName','faction','mainContact','interests','standing','representative','visible','revision','removed','by','updated'},
    agreement={'id','contactId','title','terms','state','originGuild','remoteGuild','remoteId','revision','changeRev','localAccepted','remoteAccepted','acceptedBy','by','updated','removed'},
    joint={'id','contactId','title','when','where','details','state','revision','by','updated','removed'},
}
local LIMIT={id=120,contactId=120,remoteId=120,title=120,terms=1200,details=1200,originGuild=120,remoteGuild=120,guildName=120,mainContact=96,interests=240,standing=40,faction=40,state=40,acceptedBy=96,by=96,when=120,where=120,decision=12}
local BOOL={representative=true,visible=true,localAccepted=true,remoteAccepted=true,removed=true}
local NUM={revision=true,changeRev=true,updated=true}
local function esc(s) return (s:gsub('%%','%%25'):gsub('|','%%7C'):gsub('\n','%%0A'):gsub('\r','%%0D')) end
local function unesc(s)
    -- Reject malformed encodings rather than interpreting a truncated record.
    if s:gsub('%%[%x][%x]',''):find('%',1,true) then return nil end
    return (s:gsub('%%(%x%x)',function(h)return string.char(tonumber(h,16))end))
end
local function field(k,v)
    v=plain(v)
    if BOOL[k] then return v==true and '1' or '0' end
    if NUM[k] then
        if v==nil then return '' end
        local n=tonumber(v)
        if not n or n~=n or n<0 or n>1e12 or n~=math.floor(n) then return nil end
        return tostring(n)
    end
    if v==nil then return '' end
    if type(v)~='string' or #v>(LIMIT[k] or 120) or v:find('%z') then return nil end
    return v
end
local function encode(kind,r)
    local keys=SCHEMA[kind];if not keys or type(r)~='table' then return nil end
    local out={kind}
    for _,k in ipairs(keys)do local s=field(k,r[k]);if s==nil then return nil end;out[#out+1]=esc(s) end
    local text=table.concat(out,'|')
    if #text>CHUNK*MAX_PARTS then return nil end
    return text
end
local function split(s)
    local out={};for x in (s..'|'):gmatch('(.-)|')do out[#out+1]=x end;return out
end
local function decode(s)
    local p=split(s);local keys=SCHEMA[p[1]];if not keys or #p~=#keys+1 then return nil end
    local r={}
    for i,k in ipairs(keys)do
        local v=unesc(p[i+1]);if v==nil then return nil end
        if BOOL[k] then if v~='0' and v~='1' then return nil end;r[k]=v=='1'
        elseif NUM[k] then if v~='' then r[k]=tonumber(v);if r[k]==nil or field(k,r[k])==nil then return nil end end
        else if field(k,v)==nil then return nil end;r[k]=v end
    end
    if r.id=='' or not r.revision or r.revision<1 then return nil end
    return p[1],r
end

local function sendTransfer(kind,r,channel,target,done,report)
    if not resetGuild() then return fail('no-guild') end
    if not officer() then return fail('officer-required') end
    if not prefixReady then return fail('unavailable') end
    if #queue>=MAX_QUEUE then return fail('busy') end
    local text=encode(kind,r);if not text then return fail('invalid-or-too-long') end
    local contactGuild
    if channel=='WHISPER' then
        local c=contactById(r.contactId)
        if not c or not same(c.mainContact,target) then return fail('confirm-contact') end
        contactGuild=c.guildName
    end
    sequence=sequence+1
    local id=tostring(stamp())..'-'..tostring(sequence)
    local n=math.ceil(#text/CHUNK);local parts={}
    for i=1,n do
        parts[i]=table.concat({DS.VERSION,id,i,n,text:sub((i-1)*CHUNK+1,i*CHUNK)},'|')
        if #parts[i]>MAX_BYTES then return fail('too-long') end
    end
    local q={parts=parts,index=1,key=currentGuild,channel=channel,target=target,done=done,report=report,kind=kind,contactId=(kind=='contact' and r.id or r.contactId),contactGuild=contactGuild}
    queue[#queue+1]=q
    lastError=nil;pumping();if q.failure then return false,q.failure end;return true,'queued'
end
pumping=function()
    if busy then return end
    resetGuild()
    if #queue==0 then return end
    local q=queue[1]
    -- Visibility may change while earlier multipart records occupy the queue.
    -- Never send an unsent public payload after its contact becomes hidden or
    -- removed. A removal marker itself must still reach its intended channel.
    if q.channel=='GUILD' or q.channel=='OFFICER' then
        local D=model()
        local c=D and D.GetShared and D.GetShared('contact',q.contactId)
        if not c or (q.kind~='contact' and c.removed) or (q.channel=='GUILD' and c.visible==false) then
            q.failure='record-visibility-changed';table.remove(queue,1);fail(q.failure);return pumping()
        end
    end
    local contactChanged=false
    if q.channel=='WHISPER' then
        local c=contactById(q.contactId)
        contactChanged=not c or c.guildName~=q.contactGuild or not same(c.mainContact,q.target)
    end
    if not officer() or q.key~=guildKey() or contactChanged then
        q.failure='authority-or-contact-changed';table.remove(queue,1);reportTransfer(q,false,q.failure);fail(q.failure);return pumping()
    end
    local ok,why=false,'unavailable'
    if GW.Compat and GW.Compat.SendAddonMessage then
        ok,why=GW.Compat.SendAddonMessage(DS.PREFIX,q.parts[q.index],q.channel,q.target)
    end
    if not ok then
        q.failure=why or 'send-failed';table.remove(queue,1);reportTransfer(q,false,q.failure);fail(q.failure)
    else
        q.index=q.index+1
        if q.index>#q.parts then
            table.remove(queue,1)
            if q.done then
                local worked,result=pcall(q.done)
                if not worked and GW.NoteError then GW.NoteError('diplomacy-send',result) end
                if worked and result then reportTransfer(q,true)
                else reportTransfer(q,false,'local-status-failed') end
            else
                reportTransfer(q,true)
            end
        end
    end
    if #queue==0 then return end
    if not (GW.Compat and GW.Compat.After) then
        local pending=queue
        queue={}
        for _,transfer in ipairs(pending)do
            transfer.failure='timer-unavailable'
            reportTransfer(transfer,false,transfer.failure)
        end
        return fail('timer-unavailable')
    end
    busy=true;local token=epoch
    GW.Compat.After(1,function()if token~=epoch then return end;busy=false;pumping()end)
end

function DS.SendProposal(id,report)
    local D=model();local a=agreement(id)
    if not a or (a.state~='draft' and a.state~='proposed') or (a.remoteId and a.remoteId~='') then return fail('not-a-draft') end
    local c=contactById(a.contactId);if not c then return fail('confirm-contact') end
    local r={id=a.id,title=a.title,terms=a.terms,originGuild=a.originGuild,remoteGuild=a.remoteGuild,revision=a.revision,contactId=a.contactId}
    return sendTransfer('proposal',r,'WHISPER',c.mainContact,function()if D.MarkSent then return D.MarkSent(id,'propose')end end,report)
end
function DS.SendDecision(id,decision,report)
    if decision~='accept' and decision~='reject' and decision~='revoke' then return fail('decision') end
    local D=model();local a=agreement(id);if not a then return fail('missing') end
    if decision=='accept' and a.localAccepted~=true then return fail('accept-locally-first') end
    local pending={accept='accept-pending',reject='reject-pending',revoke='revoke-pending'}
    if a.state~=pending[decision] then return fail('decision-not-pending') end
    local c=contactById(a.contactId);if not c then return fail('confirm-contact') end
    local r={id=(a.remoteId and a.remoteId~='' and a.remoteId) or a.id,title=a.title,terms=a.terms,originGuild=a.originGuild,remoteGuild=a.remoteGuild,revision=a.revision,decision=decision,contactId=a.contactId}
    return sendTransfer('decision',r,'WHISPER',c.mainContact,function()if D.MarkSent then return D.MarkSent(id,decision)end end,report)
end
function DS.BroadcastRecord(kind,record)
    if kind~='contact' and kind~='agreement' and kind~='joint' then return fail('kind') end
    local c=kind=='contact' and record or (model() and model().GetContact and model().GetContact(record.contactId))
    if not c then return fail('missing-contact') end
    return sendTransfer(kind,record,c.visible==false and 'OFFICER' or 'GUILD',nil)
end

-- Explicit same-guild refresh; never sent at login and never cross-guild.
local function guildMember(sender)
    for _,m in ipairs(GW.Data.Members.All() or {}) do if same(sender,m.name) then return true end end
    return false
end
function DS.RequestGuildRecords()
    if not resetGuild() or not prefixReady then return fail('unavailable') end
    if clock()-refreshSent<60 then return fail('please-wait') end
    local ok,why=GW.Compat.SendAddonMessage(DS.PREFIX,'REFRESH1','GUILD')
    if ok then refreshSent=clock();return true end
    return fail(why)
end
local function answerRefresh(sender)
    if not officer() or not guildMember(sender) then return false,'authority' end
    if snapshotActive or clock()-refreshAnswered<60 then return false,'please-wait' end
    local D=model();if not D then return false,'unavailable' end
    local requesterOfficer=officerSender(sender)
    if not (D.SharedRecords and D.GetShared) then return false,'unavailable' end
    local list,why=D.SharedRecords(requesterOfficer)
    if not list then return false,why or 'unavailable' end
    -- Model limits bound records; no raw storage or private tables are exported.
    if #list>600 then return false,'too-many-records' end
    refreshAnswered=clock();snapshotActive=true
    local token=epoch;local index=1
    local function nextRecord()
        if token~=epoch then return end
        if not officer() or not guildMember(sender) then snapshotActive=false;return end
        if #queue==0 then
            local item=list[index]
            if not item then snapshotActive=false;return end
            index=index+1
            local kind=item.kind
            local current=D.GetShared(kind,item.record.id)
            local c=current and (kind=='contact' and current or D.GetShared('contact',current.contactId))
            if c and (c.visible~=false or officerSender(sender)) then DS.BroadcastRecord(kind,D.Export(kind,current)) end
        end
        GW.Compat.After(1,nextRecord)
    end
    nextRecord();return true,'responding'
end

function DS.Receive(prefix,msg,channel,sender)
    prefix,msg,channel,sender=plain(prefix),plain(msg),plain(channel),plain(sender)
    if prefix~=DS.PREFIX or type(msg)~='string' or #msg>MAX_BYTES then return false,'prefix-or-size' end
    if not resetGuild() then return false,'no-guild' end
    if channel~='WHISPER' and channel~='GUILD' and channel~='OFFICER' then return false,'channel' end
    if not normalize(sender) or localSender(sender) then return false,'sender' end
    if msg=='REFRESH1' then
        if channel~='GUILD' then return false,'channel' end
        return answerRefresh(sender)
    end
    local contact
    if channel=='WHISPER' then
        if not officer() then return false,'officer-required' end
        contact=contactFor(sender);if not contact then return false,'unknown-contact' end
    elseif not officerSender(sender) then return false,'not-guild-officer'
    elseif channel=='OFFICER' and not officer() then return false,'officer-required' end
    local ver,id,part,total,chunk=msg:match('^(%d+)|([%d%-]+)|(%d+)|(%d+)|(.*)$')
    part,total=tonumber(part),tonumber(total)
    if tonumber(ver)~=DS.VERSION or not id or #id>40 or not part or not total or part<1 or part>total or total>MAX_PARTS or #chunk>CHUNK then return false,'envelope' end
    prune()
    local key=currentGuild..'\n'..channel..'\n'..normalize(sender)..'\n'..id
    if completed[key] then return true,'duplicate' end
    local b=buffers[key]
    if not b then
        if count(buffers)>=MAX_BUFFERS then return false,'busy' end
        local source=currentGuild..'\n'..channel..'\n'..normalize(sender)..'\n'
        local n=0;for k in pairs(buffers)do if k:sub(1,#source)==source then n=n+1 end end
        if n>=8 then return false,'sender-busy' end
        b={parts={},n=0,total=total,at=clock()};buffers[key]=b
    end
    if b.total~=total then buffers[key]=nil;return false,'conflicting-parts' end
    if b.parts[part] and b.parts[part]~=chunk then buffers[key]=nil;return false,'conflicting-part' end
    if not b.parts[part] then b.parts[part]=chunk;b.n=b.n+1 end
    if b.n<total then return true,'part' end
    buffers[key]=nil
    local kind,r=decode(table.concat(b.parts));if not kind then return false,'payload' end
    local D=model();if not D then return false,'unavailable' end
    local ok,why
    if channel=='WHISPER' then
        -- Contact ids are local, never accepted from a remote payload.
        r.contactId=contact.id
        if kind=='proposal' and D.ReceiveProposal then ok,why=D.ReceiveProposal(r,sender)
        elseif kind=='decision' and D.ReceiveDecision then ok,why=D.ReceiveDecision(r,sender)
        else return false,'operation-channel' end
    else
        if kind~='contact' and kind~='agreement' and kind~='joint' then return false,'operation-channel' end
        if not D.ApplyShared then return false,'unavailable' end
        local c=kind=='contact' and r or (D.GetContact and D.GetContact(r.contactId))
        if not c then return false,'missing-contact' end
        if c.visible==false and channel~='OFFICER' then return false,'private-channel' end
        ok,why=D.ApplyShared(kind,r,sender,channel)
    end
    if ok then
        if count(completed)>=128 then completed={} end
        completed[key]=clock();notify()
    end
    return ok,why
end
function DS.Init()
    if initialized then return prefixReady end
    initialized=true;resetGuild()
    if GW.Compat and GW.Compat.RegisterPrefix then prefixReady=GW.Compat.RegisterPrefix(DS.PREFIX)==true end
    if GW.Events and GW.Events.On then
        GW.Events.On('CHAT_MSG_ADDON',function(_,prefix,msg,channel,sender)
            local ok,err=pcall(DS.Receive,prefix,msg,channel,sender)
            if not ok and GW.NoteError then GW.NoteError('diplomacy-receive',err) end
        end,'diplomacy')
        GW.Events.On('PLAYER_GUILD_UPDATE',resetGuild,'diplomacy')
    end
    return prefixReady
end
function DS.LastError() return lastError end
function DS.PendingCount() return #queue end
function DS.Available() return prefixReady end
