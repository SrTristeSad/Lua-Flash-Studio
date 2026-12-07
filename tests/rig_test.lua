local Skeleton=require("engine.skeleton")
local Skin=require("engine.skin_mesh")
local Rig=require("engine.rig")
local Scene=require("engine.scene")
local Renderer=require("engine.renderer")
local Camera=require("engine.camera")
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." ~= "..tostring(b)) end
local s=Skeleton.new({{id="body",x=10,y=20,rotation=math.pi/2},{id="upper",parent="body",length=10},{id="lower",parent="upper",x=10,length=8}})
local x,y=s:tip("lower");near(x,10);near(y,38)
s:set("upper",{rotation=-math.pi/2}):solve()
x,y=s:tip("lower");near(x,28);near(y,20)
s:reset()
x,y= s:ik2("upper","lower",18,28,1);near(x,18);near(y,28)
local xx,yy,reachable=s:ik2("upper","lower",100,20,-1);assert(not reachable);near(xx,28);near(yy,20)
xx,yy,reachable=s:ik2("upper","lower",10,20,1);assert(not reachable);near(math.sqrt((xx-10)^2+(yy-20)^2),2)
assert(not pcall(Skeleton.new,{{id="a",parent="b"},{id="b"}}))
local equal=Skeleton.new({{id="a",length=5},{id="b",parent="a",x=5,length=5}})
x,y,reachable=equal:ik2("a","b",0,0,1);assert(reachable);near(x,0);near(y,0)
local sk=Skeleton.new({{id="a",length=10},{id="b",parent="a",x=10,length=5}})
local skin=Skin.new(sk,{
  {x=0,y=0,u=0,v=0,weights={{bone="a",weight=1}}},
  {x=15,y=0,u=1,v=0,weights={{bone="b",weight=1}}},
  {x=10,y=2,u=.5,v=1,weights={{bone="a",weight=2},{bone="b",weight=2}}}
},{1,2,3})
local v=skin:deform();near(v[2][1],15);near(v[3][2],2)
sk:set("b",{rotation=math.pi/2});v=skin:deform()
near(v[2][1],10);near(v[2][2],5);near(v[3][1],9);near(v[3][2],1)
sk:reset();v=skin:deform();near(v[3][1],10);near(v[3][2],2)
assert(not pcall(Skin.new,sk,{},{}))
local scene=Scene.new("rig")
scene:add("actor")
local rig=Rig.new(sk,{layer=2});rig:addImage("b",{}, {x=2})
scene:attach("actor","rig",rig)
local depth,draws=0,0
local g={push=function() depth=depth+1 end,pop=function() depth=depth-1 end,draw=function(image,x,y) draws=draws+1;near(x,12);near(y,0) end}
for _,n in ipairs({"translate","scale","rotate","setScissor","setColor"}) do g[n]=function() end end
local r=Renderer.new(g,{})
r:draw(scene,Camera.new(64,64),64,64);assert(draws==1 and depth==0)
scene.objects.actor.enabled=false;assert(#r:list(scene)==0)
print("Skeleton, IK, skin and rig renderer tests passed")
