-- Guild Gate diplomacy. Public officer records are separate from private notes/inbox.
local ADDON,GW=...
GW.Data=GW.Data or {};local D={};GW.Data.Diplomacy=D
D.STANDINGS={allied=true,friendly=true,neutral=true,avoid=true}
D.FACTIONS={Alliance=true,Horde=true,Other=true,Unknown=true}
local function now()return time and time()or 0 end
local function me()return GW.Compat.GetPlayerName()or ""end
local function clone(t)if type(t)~="table"then return t end local o={}for k,v in pairs(t)do o[k]=clone(v)end return o end
local function clean(v,n,required)
 if GW.Compat.Plain then v=GW.Compat.Plain(v)end
 if type(v)~="string"then return required and nil or ""end
 if #v>n or v:find("[%z\1-\8\11\12\14-\31|]")or(required and not v:find("%S"))then return nil end return v
end
local function integer(n)return type(n)=="number"and n>=1 and n<=2147483647 and n==math.floor(n)end
local function same(a,b)return GW.Permissions.SameIdentity(a,b)end
local function normalized(s)return type(s)=="string"and s:lower():gsub("^%s+",""):gsub("%s+$","")or ""end
local function bucket()
 local b=GW.Storage.GuildBucket();if not b then return end
 b.diplomacy=b.diplomacy or {contacts={},agreements={},joint={}}
 local d=b.diplomacy;d.contacts=d.contacts or {};d.agreements=d.agreements or {};d.joint=d.joint or {};return d
end
local function private()
 local k=GW.Identity.GuildKey();local ch=GW.Storage.char;if not k or not ch then return end
 ch.diplomacyPrivate=ch.diplomacyPrivate or {};ch.diplomacyPrivate[k]=ch.diplomacyPrivate[k]or {notes={},inbox={}}
 return ch.diplomacyPrivate[k]
end
function D.CanManage()return GW.Permissions.IsOfficer()==true end
function D.OurGuildName()local s=GW.Data.Guild and GW.Data.Guild.Snapshot and GW.Data.Guild.Snapshot();return s and(s.guildName or s.name)or GW.Identity.GuildKey()or ""end
local seq=0;local function newId(p)seq=seq+1;return p..now().."-"..seq.."-"..math.random(1000,9999)end
local function notify()if GW.Events then GW.Events.Dispatch("GW_DIPLOMACY")end end
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end return n end
local function publish(kind,r)notify();if GW.DiplomacySync then GW.DiplomacySync.BroadcastRecord(kind,D.Export(kind,r))end end
local function visible(r)return r and not r.removed and(r.visible~=false or D.CanManage())end
local function rows(t,filter)local out={}for _,r in pairs(t or {})do if not r.removed and(not filter or filter(r))then out[#out+1]=clone(r)end end;table.sort(out,function(a,b)return(a.guildName or a.title or a.id)<(b.guildName or b.title or b.id)end);return out end
function D.Contacts()local b=bucket();return b and rows(b.contacts,visible)or {}end
function D.GetContact(id)local b=bucket();local r=b and b.contacts[id];return visible(r)and clone(r)or nil end
function D.FindContactBySender(sender)
 local b=bucket();if not b then return end
 for _,r in pairs(b.contacts)do if not r.removed and r.representative==true and r.mainContact:find("-",1,true)and same(r.mainContact,sender)then return clone(r)end end
end
function D.SaveContact(f,id)
 if not D.CanManage()then return nil,"officer"end
 local b=bucket();if not b then return nil,"no-guild"end
 local old=id and b.contacts[id];if id and not old then return nil,"missing"end
 if not old and count(b.contacts)>=100 then return nil,"limit"end
 if not clean(f.guildName,80,true)or not clean(f.mainContact,40,true)or not GW.Permissions.PlayerKey(f.mainContact)or not clean(f.interests,180)then return nil,"contact"end
 if not D.STANDINGS[f.standing]or not D.FACTIONS[f.faction]then return nil,"choice"end
 if f.representative and not f.mainContact:find("-",1,true)then return nil,"qualified"end
 local r={id=old and old.id or newId("c"),guildName=f.guildName,mainContact=f.mainContact,interests=f.interests or "",faction=f.faction,standing=f.standing,
 representative=f.representative==true,visible=f.visible~=false,revision=(old and old.revision or 0)+1,by=me(),updated=now()}
 b.contacts[r.id]=r;publish("contact",r);return clone(r)
end
function D.RemoveContact(id)
 if not D.CanManage()then return false,"officer"end local b=bucket();local r=b and b.contacts[id];if not r then return false,"missing"end
 r.removed=true;r.revision=r.revision+1;r.by=me();r.updated=now();publish("contact",r);return true
end
function D.GetPrivateNote(id)if not D.CanManage()or not D.GetContact(id)then return ""end local p=private();return p and p.notes[id]or ""end
function D.SavePrivateNote(id,value)
 if not D.CanManage()then return false,"officer"end if not D.GetContact(id)then return false,"missing"end
 local p=private();if not p or not clean(value,1000)then return false,"note"end p.notes[id]=value;notify();return true
end
function D.Inbox(contactId)
 if not D.CanManage()then return {}end
 local p=private()
 return p and rows(p.inbox,contactId and function(r)return r.contactId==contactId end)or {}
end
function D.PendingProposalCounts()
 local counts,total={},0
 if not D.CanManage()then return counts,total end
 local p=private()
 local b=bucket()
 if p and b then
  for _,r in pairs(p.inbox)do
   local c=b.contacts[r.contactId]
   if r.state=="received"and not r.removed and c and not c.removed then
    counts[r.contactId]=(counts[r.contactId]or 0)+1
    total=total+1
   end
  end
 end
 return counts,total
end
function D.GetIncoming(id)if not D.CanManage()then return end local p=private();return p and clone(p.inbox[id])end
function D.GetAgreement(id)local b=bucket();local r=b and b.agreements[id];if r and D.GetContact(r.contactId)then return clone(r)end return D.GetIncoming(id)end
function D.Agreements(contactId)local b=bucket();return b and rows(b.agreements,function(r)return(not contactId or r.contactId==contactId)and D.GetContact(r.contactId)~=nil end)or {}end
function D.CreateProposal(contactId,title,terms)
 if not D.CanManage()then return nil,"officer"end local b=bucket();local c=D.GetContact(contactId);if not b or not c then return nil,"missing"end
 if not c.representative then return nil,"representative"end if not clean(title,80,true)or not clean(terms,600,true)then return nil,"terms"end
 if count(b.agreements)>=200 then return nil,"limit"end
 local r={id=newId("a"),contactId=contactId,title=title,terms=terms,state="draft",originGuild=D.OurGuildName(),remoteGuild=c.guildName,revision=1,changeRev=1,localAccepted=true,remoteAccepted=false,by=me(),updated=now()}
 b.agreements[r.id]=r;publish("agreement",r);return clone(r)
end
function D.ReceiveProposal(r,sender)
 if not D.CanManage()then return false,"officer"end local c=D.FindContactBySender(sender);local p=private();if not c or not p then return false,"contact"end
 if type(r)~="table"or not clean(r.id,64,true)or not integer(r.revision)or not clean(r.title,80,true)or not clean(r.terms,600,true)
 or normalized(r.originGuild)~=normalized(c.guildName)or normalized(r.remoteGuild)~=normalized(D.OurGuildName())then return false,"proposal"end
 for _,v in pairs(p.inbox)do if v.contactId==c.id and v.remoteId==r.id then return v.revision==r.revision and v.title==r.title and v.terms==r.terms,"duplicate"end end
 local b=bucket();for _,v in pairs(b.agreements)do if v.contactId==c.id and v.remoteId==r.id then return v.revision==r.revision and v.title==r.title and v.terms==r.terms,"duplicate"end end
 if count(p.inbox)>=100 then return false,"limit"end
 local v={id=newId("i"),remoteId=r.id,contactId=c.id,title=r.title,terms=r.terms,state="received",originGuild=r.originGuild,remoteGuild=r.remoteGuild,revision=r.revision,changeRev=1,remoteAccepted=true,localAccepted=false,receivedBy=sender,updated=now()}
 p.inbox[v.id]=v;notify();return true
end
function D.BeginDecision(id,decision)
 if not D.CanManage()then return nil,"officer"end local p=private();local b=bucket();local r=(b and b.agreements[id])or(p and p.inbox[id]);if not r then return nil,"missing"end
 local c=D.GetContact(r.contactId);if not c or not c.representative then return nil,"contact"end
 if decision=="accept"then
  if not r.remoteId or(r.state~="received"and r.state~="accept-pending")or not same(c.mainContact,r.receivedBy or c.mainContact)then return nil,"state"end
  r=clone(r);r.localAccepted=true;r.state="accept-pending";b.agreements[id]=r;p.inbox[id]=nil
 elseif decision=="reject"then if r.state~="received"and r.state~="reject-pending"then return nil,"state"end;r.state="reject-pending"
 elseif decision=="revoke"then if r.state~="accepted"and r.state~="revoke-pending"then return nil,"state"end;r.state="revoke-pending"
 else return nil,"decision"end
 r.changeRev=(r.changeRev or 1)+1;r.by=me();r.updated=now();if b.agreements[id]then publish("agreement",r)else notify()end;return clone(r)
end
function D.AcceptIncoming(id)return D.BeginDecision(id,"accept")end
function D.MarkSent(id,op)
 if not D.CanManage()then return false,"officer"end local b=bucket();local p=private();local r=(b and b.agreements[id])or(p and p.inbox[id]);if not r then return false,"missing"end
 if op=="propose"then if r.state~="draft"and r.state~="proposed"then return false,"state"end;r.state="proposed"
 elseif op=="accept"then if r.state~="accept-pending"or not r.localAccepted or not r.remoteAccepted then return false,"state"end;r.state="accepted"
 elseif op=="reject"then if r.state~="reject-pending"then return false,"state"end;r.state="declined";r.localAccepted=false
 elseif op=="revoke"then if r.state~="revoke-pending"then return false,"state"end;r.state="revoked";r.localAccepted=false
 else return false,"operation"end
 r.changeRev=(r.changeRev or 1)+1;r.updated=now();r.by=me();if b.agreements[id]then publish("agreement",r)else notify()end;return true
end
function D.ReceiveDecision(r,sender)
 if not D.CanManage()then return false,"officer"end if type(r)~="table"then return false,"bad"end
 local c=D.FindContactBySender(sender);local b=bucket();if not c or not b then return false,"contact"end
 local a=b.agreements[r.id];if not a then for _,v in pairs(b.agreements)do if v.remoteId==r.id and v.contactId==c.id then a=v;break end end end
 if not a or a.contactId~=c.id or a.revision~=r.revision or a.title~=r.title or a.terms~=r.terms or a.originGuild~=r.originGuild or a.remoteGuild~=r.remoteGuild then return false,"binding"end
 if r.decision=="accept"then if a.state~="proposed"and a.state~="accepted"then return false,"state"end;a.remoteAccepted=true;a.acceptedBy=sender;a.state=a.localAccepted and "accepted"or "received"
 elseif r.decision=="reject"then if a.state~="proposed"and a.state~="declined"then return false,"state"end;a.remoteAccepted=false;a.state="declined"
 elseif r.decision=="revoke"then if a.state~="accepted"and a.state~="revoke-pending"and a.state~="revoked"then return false,"state"end;a.remoteAccepted=false;a.state="revoked"
 else return false,"decision"end
 a.changeRev=(a.changeRev or 1)+1;a.updated=now();publish("agreement",a);return true
end
function D.JointActivities(contactId)local b=bucket();return b and rows(b.joint,function(r)return(not contactId or r.contactId==contactId)and D.GetContact(r.contactId)~=nil end)or {}end
function D.SaveJointActivity(f,id)
 if not D.CanManage()then return nil,"officer"end local b=bucket();local c=D.GetContact(f.contactId);if not b or not c then return nil,"missing"end
 local old=id and b.joint[id];if id and not old then return nil,"missing"end;if not old and count(b.joint)>=200 then return nil,"limit"end
 if not clean(f.title,80,true)or not clean(f.when,80,true)or not clean(f.where,80)or not clean(f.details,400)then return nil,"activity"end
 local r={id=old and old.id or newId("j"),contactId=c.id,title=f.title,when=f.when,where=f.where or "",details=f.details or "",state=f.state=="cancelled"and "cancelled"or "planned",revision=(old and old.revision or 0)+1,by=me(),updated=now()}
 b.joint[r.id]=r;publish("joint",r);return clone(r)
end
local FIELDS={contact={"id","guildName","faction","mainContact","interests","standing","representative","visible","revision","by","updated","removed"},agreement={"id","contactId","title","terms","state","originGuild","remoteGuild","remoteId","revision","changeRev","localAccepted","remoteAccepted","acceptedBy","by","updated","removed"},joint={"id","contactId","title","when","where","details","state","revision","by","updated","removed"}}
function D.Export(kind,r)local fs=FIELDS[kind];if not fs or type(r)~="table"then return end local o={}for _,k in ipairs(fs)do if type(r[k])~="table"then o[k]=r[k]end end return o end
-- Officer snapshot access includes contact tombstones without exposing private storage.
-- Contacts must arrive before their linked records; stable IDs make the order repeatable.
function D.GetShared(kind,id)
 if not D.CanManage()then return end
 local b=bucket();local tab=b and(kind=="contact"and b.contacts or kind=="agreement"and b.agreements or kind=="joint"and b.joint)
 local r=tab and tab[id];if not r then return end
 if kind~="contact"then local c=b.contacts[r.contactId];if not c or c.removed then return end end
 return D.Export(kind,r)
end
function D.SharedRecords(includeHidden)
 if not D.CanManage()then return {}end
 local b=bucket();if not b then return {}end
 local result={}
 for _,kind in ipairs({"contact","agreement","joint"})do
  local tab=kind=="contact"and b.contacts or kind=="agreement"and b.agreements or b.joint
  local ids={};for id in pairs(tab)do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids)do
   local r=D.GetShared(kind,id);local c=r and(kind=="contact"and r or b.contacts[r.contactId])
   if c and(c.visible~=false or includeHidden==true)then
    result[#result+1]={kind=kind,record=r}
    if #result>600 then return nil,"too-many-records"end
   end
  end
 end
 return result
end
-- Equal revisions can arise when two officers edit offline. Pick the same
-- winner on every client rather than whichever packet happened to arrive first.
local function conflictKey(kind,r)
 local pieces={r.removed==true and "1"or "0"}
 for _,field in ipairs(FIELDS[kind])do
  local value=r[field];local text=type(value)..":"..tostring(value)
  pieces[#pieces+1]=#text..":"..text
 end
 return table.concat(pieces,";")
end
-- A proposal's identity and terms are immutable. New terms require a new
-- proposal and fresh acceptance, never just a larger sharing counter.
local AGREEMENT_STATES={draft=true,proposed=true,received=true,["accept-pending"]=true,["reject-pending"]=true,["revoke-pending"]=true,accepted=true,declined=true,revoked=true}
local NEXT_STATE={
 draft={proposed=true,accepted=true,declined=true,["revoke-pending"]=true,revoked=true},
 proposed={accepted=true,declined=true,["revoke-pending"]=true,revoked=true},
 received={["accept-pending"]=true,accepted=true,["reject-pending"]=true,declined=true,["revoke-pending"]=true,revoked=true},
 ["accept-pending"]={accepted=true,["revoke-pending"]=true,revoked=true},
 ["reject-pending"]={declined=true},accepted={["revoke-pending"]=true,revoked=true},
 ["revoke-pending"]={revoked=true},declined={},revoked={},
}
local function agreementShape(r)
 if not AGREEMENT_STATES[r.state]or type(r.localAccepted)~="boolean"or type(r.remoteAccepted)~="boolean"then return false end
 if r.remoteId~=nil and(type(r.remoteId)~="string"or not clean(r.remoteId,64))then return false end
 local incoming=type(r.remoteId)=="string"and r.remoteId~=""
 if r.state=="draft"or r.state=="proposed"then return not incoming and r.localAccepted and not r.remoteAccepted end
 if r.state=="received"or r.state=="reject-pending"then return incoming and not r.localAccepted and r.remoteAccepted end
 if r.state=="accept-pending"then return incoming and r.localAccepted and r.remoteAccepted end
 if r.state=="accepted"or r.state=="revoke-pending"then return r.localAccepted and r.remoteAccepted end
 return not(r.localAccepted and r.remoteAccepted) -- declined/ended cannot retain mutual acceptance
end
local function sameProposal(a,b)
 for _,k in ipairs({"contactId","revision","title","terms","originGuild","remoteGuild"})do if a[k]~=b[k]then return false end end
 return(a.remoteId or "")== (b.remoteId or "")
end
function D.ApplyShared(kind,record,sender,channel)
 if not GW.Permissions.IsOfficerName(sender)then return false,"officer"end
 local r=D.Export(kind,record);local b=bucket();if not r or not b or not clean(r.id,64,true)or not integer(r.revision)then return false,"bad"end
 if channel~="GUILD"and channel~="OFFICER"then return false,"channel"end
 local c=kind~="contact"and b.contacts[r.contactId]or r
 if not c or(kind~="contact"and c.removed)then return false,"missing"end;if c.visible==false and channel~="OFFICER"then return false,"private"end
 local tab=kind=="contact"and b.contacts or kind=="agreement"and b.agreements or kind=="joint"and b.joint;if not tab then return false,"kind"end
 if kind=="contact"then
  if not clean(r.guildName,80,true)or not clean(r.mainContact,40,true)or not GW.Permissions.PlayerKey(r.mainContact)or not clean(r.interests,180)or not D.STANDINGS[r.standing]or not D.FACTIONS[r.faction]then return false,"contact"end
 elseif kind=="agreement"then
  if not clean(r.title,80,true)or not clean(r.terms,600,true)or not integer(r.changeRev)or not clean(r.originGuild,120,true)or not clean(r.remoteGuild,120,true)then return false,"agreement"end
  if not agreementShape(r)then return false,"agreement-state"end
 else if(r.state~="planned"and r.state~="cancelled")or not clean(r.title,80,true)or not clean(r.when,80,true)or not clean(r.where,80)or not clean(r.details,400)then return false,"joint"end end
 local old=tab[r.id];local rev=kind=="agreement"and r.changeRev or r.revision;local prev=old and(kind=="agreement"and old.changeRev or old.revision)or 0
 if kind=="agreement"and old and not sameProposal(old,r)then return false,"proposal-binding"end
 if rev<prev or(rev==prev and old and conflictKey(kind,r)<=conflictKey(kind,old))then return true,"older"end
 if kind=="agreement"and old and r.state~=old.state and not(NEXT_STATE[old.state]and NEXT_STATE[old.state][r.state])then return false,"agreement-transition"end
 if not old and count(tab)>=200 then return false,"limit"end
 tab[r.id]=r;notify();return true
end
D.StatusText={draft="Draft — not sent",proposed="Proposed — waiting for the other guild",received="Their proposal — awaiting your decision",["accept-pending"]="Accepted here — confirmation needs sending",["reject-pending"]="Declined here — confirmation needs sending",["revoke-pending"]="Ending here — confirmation needs sending",accepted="Both agreed — acceptance sent",declined="Declined",revoked="Ended",planned="Planned here — not a confirmed booking",cancelled="Cancelled"}
