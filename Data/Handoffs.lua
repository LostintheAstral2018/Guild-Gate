-- Organizer handoff uses a successor post. Existing protocol authors stay
-- immutable: an accepted recipient authors the new post, and the original
-- organizer closes the old one. Old clients can read both ordinary records.
-- No officer notes, approval requests or character-private data are copied.
local _, GW = ...
local H, A, P = {}, GW.Data.Activities, GW.Permissions
GW.Data.Handoffs = H
local MAX = 2147483647
local fields = {"id","rev","kind","title","description","when","where","capacity",
    "author","state","startAt","size","levelMin","levelMax","recur","template"}

local function me() return GW.Compat.GetPlayerName() end
local function guild() return GW.Identity.GuildKey() end
local function same(a,b) return P.SameIdentity(a,b) end
local function integer(v)
    v=tonumber(v)
    return v and v>=1 and v<=MAX and v==math.floor(v) and v or nil
end
local function copy(v)
    if type(v)~="table" then return v end
    local out={}
    for k,x in pairs(v) do out[k]=copy(x) end
    return out
end
local function notify() if A._Notify then A._Notify() end end
local function active(a)
    return a and not a._cacheRelay and not a.provisional and not a.completedAt and a.state~="cancelled"
end
local function eligible(a,name)
    return P.IsGuildMemberName(name) and not same(a.author,name) and A.SeatOf(a,name)=="going"
end

-- A bounded consistency fingerprint, never an authentication credential.
-- Authority always comes from the actual guild-channel sender.
function H.Fingerprint(a)
    local values={}
    local function add(v)
        local s=v==nil and "" or tostring(v)
        values[#values+1]=#s..":"..s
    end
    for _,k in ipairs(fields) do add(a[k]) end
    for _,role in ipairs({"tank","healer","damage"}) do add(a.needs and a.needs[role]) end
    add(a.approvalRequired and "yes" or "no")
    add(#(a.signups or {}))
    for _,s in ipairs(a.signups or {}) do
        local entry=A.ParseSignup(s) or {}
        add(entry.name);add(entry.role);add(entry.status);add(entry.note)
    end
    local r=a.roster or {}
    add(r.rev or 0)
    for i=1,40 do add(r.slots and (r.slots[i] or r.slots[tostring(i)])) end
    add(#(r.bench or {}))
    for _,name in ipairs(r.bench or {}) do add(name) end
    local text=table.concat(values,";")
    local hash=7
    for i=1,#text do hash=(hash*131+text:byte(i))%MAX end
    return tostring(hash)
end

local function packet(op,a,h,answer)
    return {GW.Sync.PROTO,op,a.id,h.rev,h.activityRev,h.target,a.author,guild(),h.hash,h.newId,
        answer or h.state}
end
local function raw(id) return type(id)=="string" and A._Raw(id) or nil end

function H.Get(id)
    local a=raw(id)
    local h=a and a.handoff
    if not h then return nil end
    return {rev=h.rev,state=h.state,target=h.target,newId=h.newId,reply=h.reply,error=h.error,
        stale=h.state=="offered" and H.Fingerprint(A.Get(id))~=h.hash}
end
function H.CanManage(id)
    local a=raw(id)
    return a and not a._cacheRelay and same(a.author,me())
        and (active(a) or (a.handoff and a.handoff.state=="committed")) and true or false
end
function H.Candidates(id)
    local a=raw(id)
    local out={}
    if a and H.CanManage(id) and active(a) then
        for _,s in ipairs(A.Seats(a).going) do
            if eligible(a,s.name) then out[#out+1]={id=s.name,label=s.name} end
        end
        table.sort(out,function(x,y) return x.label<y.label end)
    end
    return out
end

function H.Offer(id,expectedGuild,expectedRevision,target)
    local a=raw(id)
    if not expectedGuild or guild()~=expectedGuild or not active(a) or not H.CanManage(id)
        or not eligible(a,target) then return false,"denied" end
    local previous=a.handoff
    if (previous and previous.rev or 0)~=expectedRevision then return false,"changed" end
    if #(A.ApprovalQueue(id) or {})>0 then return false,"requests" end
    local rev=(previous and previous.rev or 0)+1
    if rev>=MAX then return false,"limit" end
    local snapshot=A.Get(id)
    if not integer(snapshot.rev) or snapshot.rev>=MAX or #(snapshot.signups or {})>200 then return false,"limit" end
    local h={rev=rev,state="offered",activityRev=snapshot.rev,target=target,
        hash=H.Fingerprint(snapshot),snapshot=snapshot}
    h.newId="ggH"..string.format("%08x",tonumber(h.hash))..string.format("%08x",rev)
    if raw(h.newId) then return false,"collision" end
    if not GW.Sync.SendRaw(packet("HO",a,h)) then return false,"sharing" end
    a.handoff=h
    notify()
    return true
end
function H.Revoke(id,expectedGuild,rev)
    local a=raw(id)
    local h=a and a.handoff
    if not h or guild()~=expectedGuild or not H.CanManage(id) or h.rev~=rev
        or h.state~="offered" or rev>=MAX-1 then return false,"changed" end
    local nextH=copy(h)
    nextH.rev,nextH.state,nextH.reply=rev+1,"none",nil
    if not GW.Sync.SendRaw(packet("HO",a,nextH)) then return false,"sharing" end
    a.handoff=nextH;notify();return true
end
function H.Respond(id,expectedGuild,rev,accept)
    local a=raw(id)
    local h=a and a.handoff
    if not h or guild()~=expectedGuild or h.rev~=rev or h.state~="offered"
        or h.reply or not active(a) or not same(h.target,me()) or not eligible(a,me())
        or H.Fingerprint(A.Get(id))~=h.hash then return false,"changed" end
    if accept and not A.CanCreate() then return false,"permission" end
    if accept and raw(h.newId) then return false,"collision" end
    local reply=accept and "yes" or "no"
    if not GW.Sync.SendRaw(packet("HR",a,h,reply)) then return false,"sharing" end
    h.reply=reply;notify();return true
end

local function context(p)
    if #p~=11 or not guild() or p[8]~=guild() or not integer(p[4]) or not integer(p[5])
        or not P.PlayerKey(p[6]) or not P.PlayerKey(p[7]) or not P.IsGuildMemberName(p[6])
        or not P.IsGuildMemberName(p[7]) or type(p[9])~="string" or #p[9]>10 or not p[9]:match("^%d+$")
        or type(p[10])~="string" or #p[10]~=19 or not p[10]:match("^ggH%x+$") then return end
    local a=raw(p[3])
    if not a or a._cacheRelay or not same(a.author,p[7]) then return end
    return a,a.handoff
end
local function matches(h,p)
    return h and h.rev==integer(p[4]) and h.activityRev==integer(p[5])
        and same(h.target,p[6]) and h.hash==p[9] and h.newId==p[10]
end
function H.ApplyOffer(p,sender)
    local a,h=context(p)
    if not a or not same(sender,a.author) or (p[11]~="offered" and p[11]~="none") then return false,"denied" end
    if h and integer(p[4])<=h.rev then return true,"older" end
    if p[11]=="offered" then
        if not active(a) or not eligible(a,p[6]) or a.rev~=integer(p[5])
            or H.Fingerprint(A.Get(a.id))~=p[9] then return false,"changed" end
    end
    a.handoff={rev=integer(p[4]),activityRev=integer(p[5]),state=p[11],target=p[6],
        hash=p[9],newId=p[10],snapshot=p[11]=="offered" and A.Get(a.id) or nil}
    notify();return true
end
function H.ApplyReply(p,sender)
    local a,h=context(p)
    if not a or not matches(h,p) or not same(a.author,me()) or not same(sender,h.target)
        or (p[11]~="yes" and p[11]~="no") then return false,"denied" end
    if h.state=="committed" then
        return GW.Sync.SendControlBatch({packet("HC",a,h,"commit"),
            {GW.Sync.PROTO,"X",a.id,a.rev,a.author}})
    end
    if h.state=="complete" then return true,"complete" end
    if not active(a) or h.state~="offered" or not eligible(a,sender)
        or H.Fingerprint(A.Get(a.id))~=h.hash then return false,"changed" end
    if #(A.ApprovalQueue(a.id) or {})>0 then return false,"requests" end
    if p[11]=="no" then return H.Revoke(a.id,guild(),h.rev) end
    if not GW.Sync.SendControlBatch({packet("HC",a,h,"commit"),
        {GW.Sync.PROTO,"X",a.id,a.rev+1,a.author}}) then return false,"sharing" end
    h.state="committed"
    a.state,a.rev="cancelled",a.rev+1
    a.updated=time and time() or a.updated
    notify();return true
end

local function publish(a,old,h)
    local messages=GW.Sync.ActivityMessages(a,"C")
    if #messages==0 then return false end
    if a.roster and GW.Data.Roster then
        for _,p in ipairs(GW.Data.Roster.Messages(a)) do messages[#messages+1]=p end
    end
    messages[#messages+1]=packet("HA",old,h,"received")
    return GW.Sync.SendControlBatch(messages)
end
function H.ApplyCommit(p,sender)
    local a,h=context(p)
    if not a or not matches(h,p) or not same(sender,a.author) or not same(h.target,me())
        or h.reply~="yes" or p[11]~="commit" or not h.snapshot
        or H.Fingerprint(h.snapshot)~=h.hash then return false,"denied" end
    local existing=raw(h.newId)
    if existing then
        local source=existing.handoffFrom
        if not source or source.id~=a.id or source.rev~=h.rev or not same(existing.author,me())
            or not same(source.author,a.author) then return false,"collision" end
        return publish(existing,a,h)
    end
    if not A.CanCreate() then h.error="permission";notify();return false,"permission" end
    local nextAct=copy(h.snapshot)
    nextAct.id,nextAct.rev,nextAct.author=h.newId,1,me()
    nextAct.series=nextAct.recur and h.newId or nil
    nextAct.provisional,nextAct.myApproval=nil,nil
    if nextAct.roster then nextAct.roster.by=me() end
    -- Create silently, then admit the whole publication. Roll back an
    -- unsent successor if sharing is unavailable; the accepted reply stays
    -- durable so the original organizer can retry the same commit.
    local result,why=A.Create(nextAct,{remote=true,silent=true})
    if not result or why=="dup" or why=="older" then return false,why end
    local saved=raw(h.newId)
    saved.roster=copy(nextAct.roster)
    saved.handoffFrom={id=a.id,author=a.author,rev=h.rev,guild=guild()}
    saved.source="local"
    if not publish(saved,a,h) then
        local b=GW.Storage.GuildBucket()
        if b and b.activities[h.newId]==saved then b.activities[h.newId]=nil end
        h.error="sharing";notify()
        return false,"sharing"
    end
    a.state="cancelled"
    a.rev=math.max(a.rev,h.activityRev+1)
    h.state,h.error="complete",nil
    notify();return true
end
function H.ApplyAck(p,sender)
    local a,h=context(p)
    if not a or not matches(h,p) or not same(a.author,me()) or not same(sender,h.target)
        or p[11]~="received" or (h.state~="committed" and h.state~="complete") then return false,"denied" end
    h.state="complete";notify();return true
end

-- Offers/replies/commits persist in guild-scoped activity records and retry on
-- the ordinary reopen/hello snapshot. A queued message is never called sent.
function H.SnapshotFields()
    local out={}
    local b=GW.Storage.GuildBucket()
    for _,a in pairs(b and b.activities or {}) do
        local h=a.handoff
        if h then
            if same(a.author,me()) then
                if active(a) and (h.state=="offered" or h.state=="none") then out[#out+1]=packet("HO",a,h)
                elseif h.state=="committed" then out[#out+1]=packet("HC",a,h,"commit") end
            elseif active(a) and same(h.target,me()) and h.reply and h.state=="offered" then
                out[#out+1]=packet("HR",a,h,h.reply)
            end
        end
    end
    return out
end

for op,fn in pairs({HO=H.ApplyOffer,HR=H.ApplyReply,HC=H.ApplyCommit,HA=H.ApplyAck}) do
    local handler=fn
    GW.Sync.RegisterOp(op,function(p,sender,self) if self then return true,"self" end return handler(p,sender) end)
end
