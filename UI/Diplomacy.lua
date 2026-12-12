-- Lazy Guild Hall diplomacy screen. Uses existing gold controls and scrolling inputs.
local ADDON,GW=...
local C,T=GW.Components,GW.Theme;local U={};GW.Diplomacy=U
local function data()return GW.Data.Diplomacy end
local function label(f,t,x,y,w,h,style)local l=C.Label(f,t,style or "body",T.Color.gold);l:SetPoint("TOPLEFT",x,-y);l:SetSize(w,h);if l.SetWordWrap then l:SetWordWrap(true)end;if l.SetJustifyH then l:SetJustifyH("LEFT")end;if l.SetJustifyV then l:SetJustifyV("TOP")end;return l end
local function btn(f, text, x, y, width, action, height)
 local button = C.Button(f, text, width, height or 26, action, "purple")
 button:SetPoint("TOPLEFT", x, -y)
 return button
end

local function panel(frame)
 GW.Lita.PaintInset(frame)
 if GW.Lita.HomePanel then GW.Lita.HomePanel(frame, 18) end
end
local function refresh(ui)GW.GuildHall.Refresh(ui)end
local errors={["please-wait"]="Please wait one minute before refreshing again.",unavailable="Guild sharing is not available right now.",officer="The game has not granted you officer permissions.",contact="Enter a guild, a valid player name and shorter interests.",qualified="Use the contact's full Name-Realm before confirming them.",representative="An officer must confirm the other guild's main contact first.",terms="Add a short title and clear terms (up to 600 characters).",activity="Add a title and time; keep details under 400 characters.",limit="This list has reached its saved-record limit. Existing records are preserved.",missing="That entry is no longer available.",state="That decision is no longer available.",note="Private notes can contain up to 1,000 characters.",choice="Choose one of the listed options."}
local function result(ui,ok,why,success)ui.msg=ok and success or(errors[why]or "Could not complete that action. Check the contact and try again.")end
local sendErrors={
 ["authority-or-contact-changed"]="Sending stopped because your permissions or the contact changed.",
 ["confirm-contact"]="Confirm the other guild's main contact before sending.",
 ["send-failed"]="The game did not finish sending this. Check the contact and try again.",
 ["timer-unavailable"]="The game could not continue sending. Try again.",
 ["local-status-failed"]="The message was sent, but Guild Gate could not update its status. Check the agreement before retrying.",
 busy="Guild Gate is busy sending other updates. Try again in a moment.",
}
function U.SendStatus(ui)
 local request=ui.dipSend
 if request and ui.dipMode=="agreements" and ui.dipContact==request.contact and GW.Identity.GuildKey()==request.guild then
  return "Sending to the confirmed contact…"
 end
end
local function send(ui,id,op)
 local S=GW.DiplomacySync
 if not S then result(ui,false,"unavailable");refresh(ui);return end
 local guild=GW.Identity.GuildKey()
 local current=ui.dipSend
 if current and current.guild==guild then
  if current.id~=id then ui.msg=sendErrors.busy;refresh(ui) end
  return
 end
 local request={id=id,guild=guild,contact=ui.dipContact}
 ui.dipSend=request
 ui.msg=nil
 local function finished(ok,why)
  if ui.dipSend~=request then return end
  ui.dipSend=nil
  if GW.Identity.GuildKey()~=request.guild or ui.view~="diplomacy"
   or ui.dipMode~="agreements" or ui.dipContact~=request.contact then return end
  ui.msg=ok and "Sent to the confirmed contact. They may not have read it yet."
   or sendErrors[why] or "The send did not finish. Check the contact and try again."
  refresh(ui)
 end
 local ok,why
 if op=="propose"then ok,why=S.SendProposal(id,finished)else ok,why=S.SendDecision(id,op,finished)end
 if not ok then finished(false,why) elseif ui.dipSend==request then refresh(ui) end
end
local function openEditor(ui,kind,record)
 ui.dipEdit=kind;ui.dipEditId=record and record.id;ui.dipEditContact=ui.dipContact;ui.dipEditState=record and record.state;ui.dipRemove=nil;ui.msg=nil;local e=ui.dip
 for i=1,4 do e.inputs[i]:SetText("")end
 if kind=="contact"then
  e.inputs[1]:SetText(record and record.guildName or "");e.inputs[2]:SetText(record and record.mainContact or "");e.inputs[3]:SetText(record and record.interests or "")
  ui.dipFaction=record and record.faction or "Unknown";ui.dipStanding=record and record.standing or "neutral";e.confirm:SetChecked(record and record.representative or false);e.memberVisible:SetChecked(not record or record.visible~=false)
 elseif kind=="note"then e.inputs[3]:SetText(data().GetPrivateNote(ui.dipContact))
 elseif kind=="agreement"then e.inputs[1]:SetText(record and record.title or "");e.inputs[3]:SetText(record and record.terms or "")
 elseif kind=="joint"then e.inputs[1]:SetText(record and record.title or "");e.inputs[2]:SetText(record and record.when or "");e.inputs[4]:SetText(record and record.where or "");e.inputs[3]:SetText(record and record.details or "")end
 refresh(ui)
end
function U.Ensure(ui)
 if ui.dip then return end
 local f=CreateFrame("Frame",nil,ui.root);f:SetAllPoints();ui.frames.diplomacy=f
 local e={root=f,rows={}};ui.dip=e;ui.dipMode="contacts";ui.dipPage=1;ui.dipItem=1
 local pageTitle = label(f, (GW.L.UI_99D29B46B4D0 or "Diplomacy"), 192, 8, 260, 24, "section")
 pageTitle:SetWordWrap(false)
 local pageHint = label(f, (GW.L.UI_2B32F30F4787 or "Manage guild contacts, agreements, and joint plans."), 480, 9, 360, 22, "help")
 pageHint:SetJustifyH("RIGHT")
 e.modes = {}
 for i, spec in ipairs({{"contacts", "Contacts"}, {"agreements", "Agreements"}, {"joint", "Joint plans"}}) do
  local id = spec[1]
  local pill = C.FilterPill(f, spec[2], function()
   ui.dipMode = id; ui.dipEdit = nil; ui.dipItem = 1; refresh(ui)
  end)
  pill:SetPoint("TOPLEFT", 12 + (i - 1) * 142, -76)
  pill.viewID = id
  e.modes[i] = pill
 end
 e.contacts = CreateFrame("Frame", nil, f)
 e.contacts:SetPoint("TOPLEFT", 4, -112)
 e.contacts:SetSize(232, 324)
 panel(e.contacts)
 e.contactsTitle = label(e.contacts, (GW.L.UI_18A496F49025 or "Guild contacts"), 14, 8, 204, 23, "section")
 local contactRule = T.GiltRule(e.contacts, 2, "ARTWORK", 1)
 contactRule:SetPoint("TOPLEFT", 12, -30); contactRule:SetPoint("TOPRIGHT", -12, -30)
 for i = 1, 6 do
  local row = btn(e.contacts, "", 9, 38 + (i - 1) * 43, 214, function()
   local contact = e.rows[i].hit
   if contact then
    ui.dipContact = contact.id; ui.dipItem = 1; ui.dipEdit = nil; ui.msg = nil; refresh(ui)
   end
  end, 39)
  local name = row.label
  if name then
   name:ClearAllPoints()
   name:SetPoint("TOPLEFT", 40, -5)
   name:SetPoint("TOPRIGHT", -9, -5)
   name:SetJustifyH("LEFT")
   name:SetWordWrap(false)
  end
  row.emblem = row:CreateTexture(nil, "OVERLAY")
  row.emblem:SetTexture(T.Icon("nav_hall"))
  row.emblem:SetSize(21, 21); row.emblem:SetPoint("LEFT", 10, 1)
  row.standing = label(row, "", 40, 21, 163, 16, "help")
  row.standing:SetWordWrap(false)
  e.rows[i] = row
 end
 e.empty = label(e.contacts, (GW.L.UI_DABA7B5E60F4 or "No guild contacts yet. An officer can add one."), 20, 48, 192, 90, "help")
 e.prev=btn(f,"Previous",8,410,104,function()ui.dipPage=math.max(1,ui.dipPage-1);refresh(ui)end)
 e.next=btn(f,"Next",122,410,108,function()ui.dipPage=ui.dipPage+1;refresh(ui)end)
 e.add=btn(f,"Add guild",8,445,105,function()openEditor(ui,"contact")end)
 e.refresh=btn(f,"Refresh",122,445,108,function()local S=GW.DiplomacySync;local ok,why=false,"unavailable";if S and S.RequestGuildRecords then ok,why=S.RequestGuildRecords()end;result(ui,ok,why,"Asked online officers for your guild records.");refresh(ui)end)
 e.panel=CreateFrame("Frame",nil,f);e.panel:SetPoint("TOPLEFT",246,-112);e.panel:SetSize(610,324);panel(e.panel)
 e.hero = e.panel:CreateTexture(nil, "BACKGROUND", 1)
 e.hero:SetTexture(T.Media("header_astral_sanctum"))
 e.hero:SetPoint("TOPRIGHT", -10, -9); e.hero:SetSize(210, 70)
 e.hero:SetTexCoord(0.55, 0.96, 0, 1); e.hero:SetAlpha(0.42)
 local detailRule = T.GiltRule(e.panel, 2, "ARTWORK", 1)
 detailRule:SetPoint("TOPLEFT", 16, -83); detailRule:SetPoint("TOPRIGHT", -16, -83)
 e.title=label(e.panel,"",20,12,390,24,"section");e.summary=label(e.panel,"",20,42,362,40,"help")
 e.body=C.EditBox(e.panel,570,174,1600);e.body:SetPoint("TOPLEFT",20,-92);e.body:SetMultiLine(true)
 -- Read-only selectable/scrollable text; editing is only through explicit forms.
 e.body.edit:SetScript("OnTextChanged",function()if not e.setting and e.readText and e.body:GetText()~=e.readText then e.setting=true;e.body:SetText(e.readText);e.setting=false end end)
 e.actions={};for i=1,3 do local ix=i;e.actions[i]=btn(e.panel,"",20+(i-1)*190,282,180,function()if e.actions[ix].run then e.actions[ix].run()end end)end
 e.itemPrev=btn(f,"Previous item",246,445,150,function()ui.dipItem=math.max(1,ui.dipItem-1);refresh(ui)end)
 e.itemNext=btn(f,"Next item",404,445,150,function()ui.dipItem=ui.dipItem+1;refresh(ui)end)
 e.new=btn(f,"",586,445,270,function()openEditor(ui,ui.dipMode=="joint"and "joint"or "agreement")end)
 e.editor=CreateFrame("Frame",nil,f);e.editor:SetPoint("TOPLEFT",246,-112);e.editor:SetSize(610,324);panel(e.editor)
 e.formTitle=label(e.editor,"",20,10,570,24,"section");e.inputs={};e.labels={}
 for i=1,4 do local heights={26,26,80,26};e.labels[i]=label(e.editor,"",20,40,110,24,"help");e.inputs[i]=C.EditBox(e.editor,i==3 and 570 or 440,heights[i],i==3 and 1000 or 80);if i==3 then e.inputs[i]:SetMultiLine(true)end end
 e.faction=btn(e.editor,"",20,204,175,function()local list={"Unknown","Alliance","Horde","Other"};for i,v in ipairs(list)do if v==ui.dipFaction then ui.dipFaction=list[i%#list+1];break end end;refresh(ui)end)
 e.standing=btn(e.editor,"",204,204,175,function()local list={"neutral","friendly","allied","avoid"};for i,v in ipairs(list)do if v==ui.dipStanding then ui.dipStanding=list[i%#list+1];break end end;refresh(ui)end)
 e.confirm=C.Check(e.editor,(GW.L.UI_83EC6E4888F6 or "I confirm this person represents that guild."));e.confirm:SetPoint("TOPLEFT",20,-237)
 e.memberVisible=C.Check(e.editor,(GW.L.UI_6E6956D059EC or "Visible to guild members"));e.memberVisible:SetPoint("TOPLEFT",20,-264)
 e.formHelp=label(e.editor,"",20,238,570,38,"help")
 e.save=btn(e.editor,"Save",390,294,95,function()
  local kind=ui.dipEdit;local r,why
  if not kind then return end
  if not data().CanManage()then result(ui,false,"officer");refresh(ui);return end
  if kind=="contact"and ui.dipEditId and not data().GetContact(ui.dipEditId)then ui.dipEdit=nil;result(ui,false,"missing");refresh(ui);return end
  if kind~="contact"and(not data().GetContact(ui.dipEditContact)or ui.dipContact~=ui.dipEditContact)then ui.dipEdit=nil;result(ui,false,"missing");refresh(ui);return end
  if kind=="contact"then r,why=data().SaveContact({guildName=e.inputs[1]:GetText(),mainContact=e.inputs[2]:GetText(),interests=e.inputs[3]:GetText(),faction=ui.dipFaction,standing=ui.dipStanding,representative=e.confirm:GetChecked(),visible=e.memberVisible:GetChecked()},ui.dipEditId);if r then ui.dipContact=r.id end
  elseif kind=="note"then r,why=data().SavePrivateNote(ui.dipContact,e.inputs[3]:GetText())
  elseif kind=="agreement"then r,why=data().CreateProposal(ui.dipContact,e.inputs[1]:GetText(),e.inputs[3]:GetText())
  else
   local state=ui.dipEditState
   if ui.dipEditId then
    local current;for _,item in ipairs(data().JointActivities(ui.dipEditContact))do if item.id==ui.dipEditId then current=item;break end end
    if not current then ui.dipEdit=nil;result(ui,false,"missing");refresh(ui);return end
    state=current.state
   end
   r,why=data().SaveJointActivity({contactId=ui.dipContact,title=e.inputs[1]:GetText(),when=e.inputs[2]:GetText(),where=e.inputs[4]:GetText(),details=e.inputs[3]:GetText(),state=state},ui.dipEditId)end
  result(ui,r,why,kind=="note"and "Private note saved on this character only."or kind=="agreement"and "Proposal saved as a draft. Use Send proposal when ready."or "Saved.")
  if r then
   if kind=="agreement" or kind=="joint" then ui.dipFocusItem=r.id end
   ui.dipEdit=nil
  end
  refresh(ui)
 end)
 btn(e.editor,"Cancel",495,294,95,function()ui.dipEdit=nil;refresh(ui)end)
end
local function place(input,label,x,y,w,text)
 input:ClearAllPoints();input:SetPoint("TOPLEFT",x,-y);label:ClearAllPoints();label:SetPoint("TOPLEFT",20,-y-3);label:SetText(text);C.SetShown(input,true);C.SetShown(label,text~="")
end
function U.Refresh(ui)
 U.Ensure(ui);local e=ui.dip;local D=data();local off=D.CanManage();local contacts=D.Contacts();local pages=math.max(1,math.ceil(#contacts/6));ui.dipPage=math.min(ui.dipPage,pages)
 if ui.dipEdit and not off then ui.dipEdit=nil;ui.msg=errors.officer end
 if ui.dipEdit=="contact"and ui.dipEditId and not D.GetContact(ui.dipEditId)then ui.dipEdit=nil;ui.msg=errors.missing end
 if ui.dipEdit and ui.dipEdit~="contact"and not D.GetContact(ui.dipEditContact)then ui.dipEdit=nil;ui.msg=errors.missing end
 if not D.GetContact(ui.dipContact)then ui.dipContact=contacts[1]and contacts[1].id;ui.dipRemove=nil end
 local contact=D.GetContact(ui.dipContact)
 local awaiting,total=D.PendingProposalCounts()
 local agreementLabel=total>0 and ("Agreements ("..total..")")or "Agreements"
 if e.agreementLabel~=agreementLabel then
  e.modes[2]:SetText(agreementLabel)
  e.agreementLabel=agreementLabel
 end
 for _, pill in ipairs(e.modes) do pill:SetSelected(pill.viewID == ui.dipMode) end
 T.SetText(e.contactsTitle, string.format((GW.L.UI_F1F899DB0435 or "Guild contacts (%d)"), #contacts), "section")
 for i, row in ipairs(e.rows) do
  local record = contacts[(ui.dipPage - 1) * 6 + i]
  row.hit = record
  C.SetShown(row, record ~= nil)
  if record then
   local selected = record.id == ui.dipContact
   row:SetText((selected and "› " or "") .. record.guildName)
   row.emblem:SetAlpha(selected and 1 or 0.65)
   local count=awaiting[record.id]
   local suffix=count and (" • "..count)or ""
   T.SetText(row.standing, "Our label: " .. record.standing .. suffix, "help")
   T.SetTextColor(row.standing, selected and T.Color.gold or T.Color.silver)
  end
 end
 C.SetShown(e.empty,#contacts==0);C.SetShown(e.prev,ui.dipPage>1);C.SetShown(e.next,ui.dipPage<pages);C.SetShown(e.add,off)
 local editing=off and ui.dipEdit~=nil;C.SetShown(e.editor,editing);C.SetShown(e.panel,not editing);C.SetShown(e.new,off and contact~=nil and ui.dipMode~="contacts"and not editing)
 C.SetShown(e.itemPrev,false);C.SetShown(e.itemNext,false);for _,b in ipairs(e.actions)do b.run=nil;b:Hide()end
 if editing then
  local k=ui.dipEdit;e.formTitle:SetText(k=="contact"and (GW.L.UI_6805E269C4F4 or "Guild contact")or k=="note"and (GW.L.UI_B96FE54C6BB2 or "Private conversation note")or k=="joint"and (GW.L.UI_32289E0FC7A4 or "Plan a joint activity")or (GW.L.UI_DD9C3BDCE1C6 or "Propose an agreement"))
  for i=1,4 do e.inputs[i]:Hide();e.labels[i]:Hide()end
  C.SetShown(e.faction,k=="contact");C.SetShown(e.standing,k=="contact");C.SetShown(e.confirm,k=="contact");C.SetShown(e.memberVisible,k=="contact");C.SetShown(e.formHelp,k~="contact")
  if k=="contact"then place(e.inputs[1],e.labels[1],140,40,440,"Guild name");place(e.inputs[2],e.labels[2],140,76,440,"Name-Realm");place(e.inputs[3],e.labels[3],20,128,570,"");e.labels[3]:SetPoint("TOPLEFT",20,-105);e.labels[3]:SetText((GW.L.UI_3FC547328759 or "Interests"));e.labels[3]:Show();e.faction:SetText((GW.L.UI_477D5FBB4174 or "Faction: ")..ui.dipFaction);e.standing:SetText((GW.L.UI_EB797343DDB2 or "Our label: ")..ui.dipStanding)
  elseif k=="note"then place(e.inputs[3],e.labels[3],20,46,570,"");e.formHelp:SetText((GW.L.UI_A2BC3A91DCF8 or "Private: saved on this character only. Never sent to either guild. Up to 1,000 characters."))
  elseif k=="agreement"then place(e.inputs[1],e.labels[1],140,40,440,"Title");place(e.inputs[3],e.labels[3],20,90,570,"");e.formHelp:SetText((GW.L.UI_E04DAB70554C or "Write the exact terms (up to 600 characters). Saving does not send or create a mutual agreement."))
  else place(e.inputs[1],e.labels[1],140,40,440,"Activity");place(e.inputs[2],e.labels[2],140,75,440,"When");place(e.inputs[4],e.labels[4],140,110,440,"Where");place(e.inputs[3],e.labels[3],20,146,570,"");e.formHelp:SetText((GW.L.UI_559BBCF79AD2 or "Add up to 400 characters. This shares your plan; it does not add an event to the game calendar."))end
  e.inputs[3]:SetSize(570,k=="contact"and 64 or k=="note"and 180 or k=="agreement"and 140 or 80)
  if e.inputs[3]._fitEdit then e.inputs[3]._fitEdit()end
  return
 end
 local function action(i,text,fn)if off then local b=e.actions[i];b:SetText(text);b.run=fn;b:Show()end end
 local title,summary,body="Choose a guild","Officers can add and maintain contacts.",""
 if contact then
  title=contact.guildName
  if ui.dipMode=="contacts"then
   summary=contact.faction.." • Our label: "..contact.standing.." • "..(contact.visible==false and "Officers only"or "Visible to members")
   body="Main contact: "..contact.mainContact.."\n\nInterests: "..contact.interests.."\n\n"..(contact.representative and "Your officers confirmed this representative. The game does not verify their rank in another guild."or "Representative not confirmed. No direct proposals can be sent yet.").."\n\nFriendly / allied labels are your guild's view. Only accepted proposals count as agreements."
   action(1,"Edit contact",function()openEditor(ui,"contact",contact)end);action(2,"Private notes",function()openEditor(ui,"note")end);action(3,"Remove contact",function()if ui.dipRemove==contact.id then local ok,why=D.RemoveContact(contact.id);result(ui,ok,why,"Contact removed.");ui.dipRemove=nil else ui.dipRemove=contact.id;ui.msg="Press Remove contact again to confirm. Saved agreements remain in history."end;refresh(ui)end)
  else
   local items=ui.dipMode=="joint"and D.JointActivities(contact.id)or D.Agreements(contact.id)
   if ui.dipMode=="agreements"and off then for _,r in ipairs(D.Inbox(contact.id))do items[#items+1]=r end end
   if ui.dipFocusItem then
    for i,item in ipairs(items)do if item.id==ui.dipFocusItem then ui.dipItem=i;break end end
    ui.dipFocusItem=nil
   end
   ui.dipItem=math.min(math.max(1,ui.dipItem),math.max(1,#items));local r=items[ui.dipItem];e.new:SetText(ui.dipMode=="joint"and (GW.L.UI_2CA6DA4BB600 or "New joint plan")or (GW.L.UI_13F7E9D42DA7 or "New proposal"))
   C.SetShown(e.itemPrev,ui.dipItem>1);C.SetShown(e.itemNext,ui.dipItem<#items)
   summary=r and ((D.StatusText[r.state]or r.state).." • "..ui.dipItem.." of "..#items)or "Nothing recorded with this guild yet."
   if r then
    title=r.title
    if ui.dipMode=="joint"then body="When: "..r.when.."\nWhere: "..r.where.."\n\n"..r.details
     action(1,"Edit plan",function()openEditor(ui,"joint",r)end)
     if r.state~="cancelled"then
      action(2,"Invite by proposal",function()
       local current=D.GetShared("joint",r.id)
       if not current or current.contactId~=contact.id or current.state=="cancelled"then
        result(ui,false,"state");refresh(ui);return
       end
       local draft,why=D.CreateProposal(contact.id,current.title,"When: "..current.when.."; Where: "..current.where..". "..current.details)
       result(ui,draft,why,"Invitation saved as a proposal draft.")
       if draft then ui.dipMode="agreements";ui.dipFocusItem=draft.id end
       refresh(ui)
      end)
      action(3,"Cancel plan",function()
       local current=D.GetShared("joint",r.id)
       if not current or current.contactId~=contact.id or current.state=="cancelled"then
        result(ui,false,"state");refresh(ui);return
       end
       current.state="cancelled"
       local ok,why=D.SaveJointActivity(current,current.id)
       result(ui,ok,why,"Plan cancelled.");refresh(ui)
      end)
     end
    else
     body=r.terms.."\n\n"..(r.state=="accepted"and "Both representatives agreed. A successful send is not proof the other player read it."or "No mutual agreement is claimed while a decision or confirmation is pending.")
     if r.state=="draft"or r.state=="proposed"then action(1,"Send proposal",function()send(ui,r.id,"propose")end)
     elseif r.state=="received"then
      action(1,"Accept",function()local a,why=D.BeginDecision(r.id,"accept");if a then send(ui,r.id,"accept")else result(ui,false,why);refresh(ui)end end)
      action(2,"Decline",function()local a,why=D.BeginDecision(r.id,"reject");if a then send(ui,r.id,"reject")else result(ui,false,why);refresh(ui)end end)
     elseif r.state:find("pending",1,true)then local op=r.state:match("^(%a+)%-pending$");action(1,"Retry confirmation",function()send(ui,r.id,op)end)
     elseif r.state=="accepted"then action(1,"End agreement",function()local a,why=D.BeginDecision(r.id,"revoke");if a then send(ui,r.id,"revoke")else result(ui,false,why);refresh(ui)end end)end
    end
   end
  end
 end
 e.title:SetText(title);e.summary:SetText(summary);e.readText=body;e.setting=true;e.body:SetText(body);e.setting=false
end
