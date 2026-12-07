local Nav=require("engine.navigation")
local P=require("engine.particles")
local Light=require("engine.lighting")
local function empty() return false end
assert(#assert(Nav.find(4,4,empty,1,1,4,4,nil,{diagonal=true}))==4)
local function blocked(x,y) return (x==2 and y==1) or (x==1 and y==2) end
local no,why=Nav.find(4,4,blocked,1,1,4,4,nil,{diagonal=true})
assert(not no and why=="unreachable")
local path=assert(Nav.find(5,3,empty,1,2,5,2,nil,{cost=function(x,y) return y==2 and x>1 and x<5 and 20 or 1 end}))
assert(#path==7)
for _,v in ipairs(path) do assert(v.y~=2 or v.x==1 or v.x==5) end
assert(not pcall(Nav.find,3,3,empty,1,1,3,3,nil,{cost=function() return 0 end}))
local p=P.new({limit=5,life=.1,rate=0},function() return .5 end)
p:burst(5);p:update(.2);assert(p:stats().pooled==5 and p:stats().active==0)
p:burst(5);assert(p:stats().allocated==5);p:clear();assert(p:stats().pooled==5)
local shadow=Light.shadowSegment(0,0,20,5,-3,5,3)
assert(#shadow==8 and shadow[5]>20 and shadow[7]>20)
assert(not Light.shadowSegment(0,0,20,0,0,5,3))
print("Advanced effects and navigation tests passed")
