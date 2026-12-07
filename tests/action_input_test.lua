local Actions=require("engine.action_input")
local Logic=require("engine.visual_events")
local Scene=require("engine.scene")
local Bridge=require("engine.logic_bridge")
local def={left={{kind="key",code="a"},{kind="axis",code="leftx",direction=-1,deadzone=.2}},
 jump={{kind="key",code="space"},{kind="button",code="a"},{kind="virtual",code="jump"},{kind="mouse",code="1"}}}
local a=Actions.new(def)
local press,release=0,0
a.events:on("pressed",function(id) if id=="jump" then press=press+1 end end)
a.events:on("released",function(id) if id=="jump" then release=release+1 end end)
a:key("space",true);a:key("space",true)
a:gamepadButton(1,"a",true);a:gamepadButton(2,"a",true)
a:key("space",false);a:disconnect(1)
assert(a:down("jump") and press==1 and release==0)
a:disconnect(2);assert(not a:down("jump") and release==1)
a:setVirtual({jump=true});a:mouseButton(1,true);a:setVirtual({jump=false})
assert(a:down("jump"));a:mouseButton(1,false);assert(not a:down("jump"))
a:gamepadAxis(1,"leftx",-.1);assert(a:value("left")==0)
a:gamepadAxis(1,"leftx",-.6);assert(math.abs(a:value("left")-.5)<1e-9)
assert(math.abs(a:axis("left","right")+.5)<1e-9)
a:key("a",true);assert(a:value("left")==1)
a:key("a",false);assert(math.abs(a:value("left")-.5)<1e-9)
a:reset();assert(not a:down("left"))
local config=a:configuration();config.jump[1].code="j"
a:key("space",true);a:remap(config);assert(not a:down("jump"))
a:key("space",true);assert(not a:down("jump"));a:key("j",true);assert(a:down("jump"))
assert(not pcall(a.remap,a,{bad={{kind="axis",code="x",direction=0}}}))
assert(a:down("jump"))
local scene=Scene.new("test")
local logic=Logic.new(scene,{rules={
 {event="input.pressed:jump",actions={{op="add",var="jumps",value=1}}},
 {event="hit",actions={{op="set",var="hit",value=true}}}
}})
scene.logic=logic
local bridge=Bridge.new(logic,a,{{phase="begin",a="hero",b="goal",event="hit"}})
a:reset();a:key("j",true);scene.events:emit("collision.begin","goal","hero");scene:update(0)
assert(logic.variables.jumps==1 and logic.variables.hit)
bridge:close();a:reset();a:key("j",true);scene:update(0);assert(logic.variables.jumps==1)
print("Action mapping, multiple devices and logic bridge tests passed")
