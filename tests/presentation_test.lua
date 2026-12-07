local Stage=require("engine.novel_stage")
local Dialogue=require("engine.dialogue")
local function near(a,b) assert(math.abs(a-b)<1e-7,tostring(a).." ~= "..tostring(b)) end
local r={}
function r:image(path) return {getDimensions=function() return 100,200 end} end
function r:atlas(path,w,h) return {width=w,height=h,frames={true,true}} end
local cat={backgrounds={room={path="room"},garden={path="garden"}},
 characters={a={expressions={default={path="a"},animated={path="atlas",frameWidth=50,frameHeight=100,clips={idle={frames={1,2},fps=10}},clip="idle"}}}}}
local s=Stage.new(r,cat);s:resize(1000,500)
s:setView({background="room",actors={{id="a",x=.25,y=.8}}},true)
local a=s.entries["actor:a"]
near(a.object.components.transform.x,250);near(a.object.components.transform.y,400);near(a.alpha,1)
near(s.entries.background.object.components.transform.scaleX,10)
s:setView({background="room",duration=1,actors={{id="a",x=.75,y=.8}}})
s:update(.5);near(a.x,.5)
s:update(.5);near(a.x,.75)
s:resize(500,1000);near(a.object.components.transform.x,375)
s:setView({actors={{id="a",expression="animated"}},duration=0})
assert(a.object.components.animation:frame()==1)
s:update(.1);assert(a.object.components.animation:frame()==2)
s:setView({actors={{id="a"}},duration=0});assert(not a.object.components.animation)
s:setView({actors={{id="a",expression="animated"}},duration=0})
local n=0;for _,name in ipairs(a.object.componentOrder) do if name=="animation" then n=n+1 end end
assert(n==1)
assert(not pcall(s.setView,s,{actors={{id="missing"}}}))
assert(s.entries["actor:a"]==a)
s:setView({duration=.5});s:update(.25);near(a.alpha,.5)
s:update(.25);assert(not s.entries["actor:a"] and not s.scene.objects["actor:a"])
-- Trusted rig factories integrate with the existing sprite stage.
local Skeleton=require("engine.skeleton")
local Rig=require("engine.rig")
local Timeline=require("engine.rig_timeline")
local State=require("engine.animation_state")
local builds,releases=0,0
local rigAsset={width=100,height=200,rigFactory=function(res)
  builds=builds+1
  local sk=Skeleton.new({{id="root"}})
  local rig=Rig.new(sk);rig:addImage("root",res:image("rig"))
  local t=Timeline.new(sk,{idle={duration=1},wave={duration=1,loop=false,tracks={root={rotation={{time=0,value=0},{time=1,value=1}}}}}})
  local sm=State.new(t,{idle={clip="idle",events={greet={to="wave"}}},wave={clip="wave"}},"idle")
  return rig,sm,function() releases=releases+1 end
end}
cat.characters.a.expressions.rigged=rigAsset
cat.characters.b={expressions={default=rigAsset}}
s:setView({actors={{id="a",expression="rigged"},{id="b"}},duration=0})
local ra,rb=s.entries["actor:a"],s.entries["actor:b"]
local rigA,rigB=ra.object.components.rig,rb.object.components.rig
assert(rigA~=rigB and rigA.skeleton~=rigB.skeleton and builds==2)
assert(not ra.object.components.sprite and not ra.object.components.animation)
near(ra.object.components.transform.scaleX,4)
assert(s:trigger("a","greet") and not s:trigger("b","missing"))
s:update(.5);near(rigA.skeleton:get("root").rotation,.5);near(rigB.skeleton:get("root").rotation,0)
s:setView({actors={{id="a",expression="rigged"},{id="b"}},duration=0})
assert(builds==2 and ra.object.components.rig==rigA)
s:resize(1000,500);near(ra.object.components.transform.scaleX,2)
cat.characters.a.expressions.bad={width=100,height=100,rigFactory=function() error("bad rig") end}
assert(not pcall(s.setView,s,{actors={{id="a",expression="bad"}}}))
assert(ra.object.components.rig==rigA and releases==0)
s:setView({actors={{id="a",expression="animated"},{id="b"}},duration=0})
assert(releases==1 and not ra.object.components.rig and not ra.object.components.rigAnimation)
assert(ra.object.components.sprite and ra.object.components.animation)
s:setView({actors={{id="a",expression="rigged"}},duration=.5})
assert(builds==3)
s:update(.25);near(rb.object.components.rig.color[4],.5)
assert(not s:trigger("b","greet"))
s:update(.25);assert(releases==2 and not s.entries["actor:b"])
s:setView({},true);assert(releases==3)
local d=Dialogue.new(2)
d:setText("Olá",function(t) return {t} end,100,1)
d:update(1);assert(d:visible()=="Ol")
d:update(.5);assert(d:visible()=="Olá" and d:advance())
d:setText("um dois",function() return {"um","dois"} end,100,1)
assert(not d:advance() and d:visible()=="um")
assert(not d:advance() and d.page==2)
assert(not d:advance() and d:visible()=="dois" and d:advance())
assert(not pcall(d.setText,d,string.char(255),function(t) return {t} end,100,1))
local l=Dialogue.layout(360,780,18);assert(l.x>=0 and l.y>=0 and l.bodyW>0 and l.maxLines>=1)
print("Presentation tests passed")
