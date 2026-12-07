local Skeleton=require("engine.skeleton")
local Timeline=require("engine.rig_timeline")
local State=require("engine.animation_state")
local Scene=require("engine.scene")
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." ~= "..tostring(b)) end
local function key(t,v,step) return {time=t,value=v,step=step} end
local s=Skeleton.new({{id="root",x=3,length=10},{id="arm",parent="root",x=10,length=5}})
local defs={
 idle={duration=2,tracks={arm={rotation={key(0,0),key(1,1),key(2,0)}}}},
 reach={duration=1,loop=false,tracks={arm={rotation={key(0,1),key(1,2)},y={key(0,0,true),key(.5,4)}}}},
 turn={duration=1,loop=false,tracks={arm={rotation={key(0,math.rad(170)),key(1,math.rad(-170))}}}},
}
local t=Timeline.new(s,defs)
near(t:sample("idle",2.5)[2].rotation,.5)
near(t:sample("reach",.25)[2].y,0)
near(t:sample("reach",.5)[2].y,4)
near(math.abs(t:sample("turn",.5)[2].rotation),math.pi)
near(t:sample("idle",.5)[1].x,3)
near(t:sample("idle",.5)[2].x,10)
t:play("idle");t:update(.5);near(s:get("arm").rotation,.5)
t:play("reach",.5);near(s:get("arm").rotation,.5)
t:update(.25);near(s:get("arm").rotation,1)
local before=s:get("arm").rotation
t:play("idle",.5);near(s:get("arm").rotation,before)
t:update(.5);near(s:get("arm").rotation,.5)
t:play("reach");t:update(2);assert(t:isFinished());near(s:get("arm").rotation,2)
t:seek(.25);assert(not t:isFinished());near(s:get("arm").rotation,1.25)
t.paused=true;t:update(1);near(t.time,.25)
assert(not pcall(Timeline.new,s,{bad={duration=1,tracks={arm={x={key(.5,1),key(.5,2)}}}}}))
assert(not pcall(Timeline.new,s,{bad={duration=1,tracks={arm={scaleX={key(0,1)}}}}}))
assert(not pcall(Timeline.new,s,{bad={duration=0}}))
local sm=State.new(t,{
 idle={clip="idle",events={tap={to="reach",fade=.1}}},
 reach={clip="reach",finished={to="idle",fade=.2}}
},"idle")
local scene=Scene.new("animation");scene:add("actor");scene:attach("actor","animationState",sm)
assert(not sm:trigger("missing"));assert(sm:trigger("tap"))
scene:update(.1);assert(sm.current=="reach")
scene:update(1);assert(sm.current=="idle")
scene:update(.2);assert(not t.fade)
scene.objects.actor.enabled=false;local tm=t.time;scene:update(.3);near(t.time,tm)
assert(not pcall(State.new,t,{a={clip="missing"}},"a"))
print("Rig timeline, blending and animation state tests passed")
