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
