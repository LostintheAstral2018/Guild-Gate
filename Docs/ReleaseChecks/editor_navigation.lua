local root=...
local checks=0
local function check(v,label) checks=checks+1;assert(v,label) end
local focused,shift=nil,false
IsShiftKeyDown=function() return shift end
local function frame(parent)
    local f={parent=parent,scripts={},hooks={},shown=true,enabled=true,width=280,height=24,top=100,bottom=76}
    function f:SetSize(w,h) self.width,self.height=w,h end
    function f:SetWidth(w) self.width=w end
    function f:SetHeight(h) self.height=h end
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:GetTop() return self.top end
    function f:GetBottom() return self.bottom end
    function f:GetParent() return self.parent end
    function f:SetParent(p) self.parent=p end
    function f:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function f:IsEnabled() return self.enabled end
    function f:SetScript(k,fn) self.scripts[k]=fn end
    function f:GetScript(k) return self.scripts[k] end
    function f:HookScript(k,fn) self.hooks[k]=self.hooks[k] or {};table.insert(self.hooks[k],fn) end
    function f:Fire(k,...)
        if self.scripts[k] then self.scripts[k](self,...) end
        for _,fn in ipairs(self.hooks[k] or {}) do fn(self,...) end
    end
    function f:ClearFocus()
        if focused==self then focused=nil;self:Fire('OnEditFocusLost') end
    end
    function f:SetFocus()
        if focused and focused~=self then focused:ClearFocus() end
        focused=self;self:Fire('OnEditFocusGained')
    end
    function f:HasFocus() return focused==self end
    function f:Show() self.shown=true end
    function f:Hide() self.shown=false;self:Fire('OnHide') end
    function f:SetText(t) self.text=t end
    function f:GetText() return self.text or '' end
    function f:GetFont() return 'font.ttf',13,'' end
    function f:CreateTexture() return frame(self) end
    for _,k in ipairs({'SetPoint','SetAllPoints','SetClipsChildren','SetJustifyV','SetJustifyH','SetMaxLetters','SetAutoFocus','SetTextColor','SetFontObject','SetFont','SetTexture','EnableMouse','ClearAllPoints','SetMultiLine'}) do f[k]=function() end end
    return f
end
CreateFrame=function(_,_,parent) return frame(parent) end
local GW={L={},Compat={PlainPCall=pcall},ClampSublevel=function(n) return n end,
    Theme={FontFile={text='font.ttf'},Style={body={size=13}},Color={white={},black={},goldBright={}},
        Media=function(s) return s end,SetColorTexture=function() end,SafeSetFont=function() end,
        Unpack=function() return 1,1,1 end,FontHasFace=function() return true end,AsText=tostring}}
assert(loadfile(root..'/UI/Components.lua'))('GuildWaystation',GW)
local C=GW.Components
local parent=frame()
local a,b,c=C.EditBox(parent),C.EditBox(parent),C.EditBox(parent)
a:SetText('A');b:SetText('B');c:SetText('C')
a:SetFocus();check(a.focusRing.shown,'keyboard focus is visible')
a.edit:Fire('OnTabPressed');check(b:HasFocus() and not a.focusRing.shown,'Tab advances and clears old focus ring')
shift=true;b.edit:Fire('OnTabPressed');check(a:HasFocus(),'Shift+Tab goes back')
shift=false;b.shown=false
a.edit:Fire('OnTabPressed');check(c:HasFocus(),'hidden text field is skipped')
c.edit.enabled=false;a:SetFocus();a.edit:Fire('OnTabPressed')
check(focused==nil,'single eligible field releases focus instead of trapping Tab')
b.shown=true;c.edit.enabled=true
local other=C.EditBox(frame())
other:SetFocus();other.edit:Fire('OnTabPressed')
check(focused==nil,'Tab does not enter an unrelated editor')
C.EditBoxTabs({c,a})
c:SetFocus();c.edit:Fire('OnTabPressed');check(a:HasFocus(),'explicit form order overrides default parent order')
a.edit:Fire('OnEscapePressed');check(focused==nil,'Escape releases typing focus')
a:SetFocus();a.edit:Hide();check(focused==nil and not a.focusRing.shown,'hidden edit box clears keyboard focus')
check(a:GetText()=='A' and b:GetText()=='B' and c:GetText()=='C','navigation never edits field content')
local viewport=frame();viewport.top,viewport.bottom=200,50;viewport.scroll=0
function viewport:GetScrollChild() return self.child end
function viewport:GetVerticalScroll() return self.scroll end
function viewport:SetVerticalScroll(v) self.scroll=v end
function viewport:GetVerticalScrollRange() return 300 end
local body=frame(viewport);viewport.child=body
local lower=C.EditBox(body);lower.top,lower.bottom=40,16
lower:SetFocus();check(viewport.scroll>0 and viewport.scroll<=300,'focus scrolls offscreen text field into ancestor viewport')
local function button(width,shown)
    return {GetWidth=function() return width end,IsShown=function() return shown~=false end}
end
local buttons={button(170),button(130),button(180),button(180),button(190),button(210),button(500,false)}
local rows=C.ButtonRows(buttons,744,10)
check(#rows==2,'expanded activity tool labels wrap into two rows')
local used=0
for _,row in ipairs(rows) do
    local width=0
    for i,b in ipairs(row) do width=width+b:GetWidth()+(i>1 and 10 or 0);used=used+1 end
    check(width<=744,'tool row remains inside detail panel')
end
check(used==6,'hidden buttons do not occupy tool rows')
check(#C.ButtonRows({},744,10)==0,'empty tool row is handled')
print(checks..' editor navigation assertions passed (native frame boundary simulated)')
