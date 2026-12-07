local Scene=require("engine.scene")
local Logic=require("engine.visual_events")
local Animation=require("engine.sprite_animation")
local Project=require("engine.project")
local s=Scene.new("logic")
s:add("hero");s:attach("hero","animation",Animation.new({idle={fps=1,frames={1}},walk={fps=2,frames={1,2}}}))
local l=Logic.new(s,{variables={score=0},rules={
  {event="tap",actions={{op="add",var="score",value=1},{op="emit",event="check"}}},
  {event="check",when={{var="score",op="ge",value=2}},actions={{op="transform",object="hero",property="x",value=20},{op="play",object="hero",clip="walk"}}},
  {event="update",when={{var="score",op="eq",value=2}},actions={{op="set",var="ready",value=true}}},
  {event="hide",actions={{op="enable",object="hero",value=false}}}
}})
s.logic=l
l:emit("tap");s:update(.1);assert(l.variables.score==1 and s.objects.hero.components.transform.x==0)
l:emit("tap");s:update(.1);assert(l.variables.score==2 and s.objects.hero.components.transform.x==20)
assert(s.objects.hero.components.animation.name=="walk")
s:update(0);assert(l.variables.ready==true)
l:emit("hide");l:flush();assert(not s.objects.hero.enabled)
assert(not pcall(Logic.new,s,{rules={{event="bad",actions={{op="unknown"}}}}}))
local loop=Logic.new(s,{rules={{event="loop",actions={{op="emit",event="loop"}}}}})
loop:emit("loop");assert(not pcall(loop.flush,loop) and #loop.queue==0 and not loop.running)
local custom=Logic.new(s,{rules={{event="ping",actions={{op="custom"}}}}},{
 custom={validate=function(_,a) assert(a.op=="custom") end,run=function(self) self.variables.called=true end}
})
custom:emit("ping");custom:flush();assert(custom.variables.called)
local p=Project.new({version=1,id="logic",title="Logic",entry={kind="scene",id="s"},scenes={s={objects={{id="o"}},logic={rules={{event="update",actions={{op="add",var="ticks",value=1}}}}}}}})
local _,scene=p:openEntry();scene:update(.1);scene:update(.1);assert(scene.logic.variables.ticks==2)
assert(p:scene("s").logic.variables.ticks==nil)
print("Bounded declarative visual events tests passed")
