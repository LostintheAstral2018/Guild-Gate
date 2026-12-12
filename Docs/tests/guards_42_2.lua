local root=...
local GW={}
assert(loadfile(root..'/Core/Compatibility.lua'))('GuildWaystation',GW)
local secret={}
issecretvalue=function(v)return rawequal(v,secret) end
local C=GW.Compat
assert(C.SafeBool(secret)==false,'secret boolean must be unknown')
assert(C.Num(secret)==nil,'secret number must be unknown')
assert(C.SafeBool(nil)==false)
assert(C.SafeBool(false)==false)
assert(C.SafeBool(true)==true)
assert(C.Num(nil)==nil)
assert(C.Num('bad')==nil)
assert(C.Num('12')==12)
assert(C.Num(0)==0)
assert(C.Num(0/0)==nil)
-- Stock Lua cannot emulate WoW's secret equality against nil. Check
-- the required guard order explicitly; this is not an in-game proof.
local f=assert(io.open(root..'/Core/Compatibility.lua'));local src=f:read('*a');f:close()
assert(src:find('if Compat.IsSecret(v) or type(v) == "nil" then return false end',1,true))
assert(src:find('if Compat.IsSecret(v) or type(v) == "nil" then return nil end',1,true))
print('12 guard checks passed; real-client secret values still require WoW')
