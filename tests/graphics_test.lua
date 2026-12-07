local Scene=require("engine.scene")
local T=require("engine.transform")
local Camera=require("engine.camera")
local Input=require("engine.input")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local function near(a,b) assert(math.abs(a-b)<1e-8,tostring(a).." ~= "..tostring(b)) end
local scene=Scene.new("test")
local root=scene:add("root")
local child=scene:add("child","root")
root.components.transform.x=10
root.components.transform.rotation=math.pi/2
root.components.transform.scaleX=2
child.components.transform.x=3
local m=T.world(scene,child)
local x,y=T.point(m,0,0);near(x,10);near(y,6)
x,y=T.point(m,7,-2)
local u,v=T.inverse(m,x,y);near(u,7);near(v,-2)
assert(T.inverse(T.localMatrix({scaleX=0}),0,0)==nil)
local camera=Camera.new(640,360)
local sx,sy=camera:toScreen(320,180,1000,1000);near(sx,500);near(sy,500)
assert(camera:toWorld(500,0,1000,1000)==nil)
camera.rotation=.4;camera.zoom=1.5
sx,sy=camera:toScreen(300,160,1000,1000)
x,y=camera:toWorld(sx,sy,1000,1000);near(x,300);near(y,160)
local input=Input.new()
local presses=0
input.events:on("key.pressed",function() presses=presses+1 end)
assert(input:key("space",true));assert(not input:key("space",true));assert(presses==1)
input:key("space",false);assert(not input:isDown("space"))
local p=input:pointer("touch",1,"down",sx,sy,camera,1000,1000)
near(p.worldX,300);assert(input.pointers["touch:1"])
input:pointer("touch",1,"up",sx,sy,camera,1000,1000);assert(not next(input.pointers))
local loads,depth,draws=0,0,0
local g={newImage=function(path) loads=loads+1;return {getDimensions=function() return 64,32 end} end,
newQuad=function(...) return {...} end,push=function() depth=depth+1 end,pop=function() depth=depth-1 end,
draw=function() draws=draws+1 end}
for _,name in ipairs({"translate","scale","rotate","setColor","setScissor"}) do g[name]=function() end end
local resources=Resources.new(g)
local atlas=resources:atlas("assets/hero.png",16,16)
assert(#atlas.frames==8 and atlas==resources:atlas("assets/hero.png",16,16) and loads==1)
assert(not pcall(resources.image,resources,"../outside.png"))
assert(not pcall(resources.atlas,resources,"assets/hero.png",15,16))
scene:attach("root","sprite",{path="assets/hero.png",layer=2})
scene:attach("child","sprite",{path="assets/hero.png",layer=1,frameWidth=16,frameHeight=16,frame=2})
local renderer=Renderer.new(g,resources)
assert(renderer:list(scene)[1].object==child)
renderer:draw(scene,camera,1000,1000);assert(draws==2 and depth==0)
child.components.sprite.frame=99
assert(not pcall(renderer.draw,renderer,scene,camera,1000,1000) and depth==0)
root.enabled=false;assert(#renderer:list(scene)==0)
print("Graphics foundation tests passed")
