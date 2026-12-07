local function run()
  local Scene=require("engine.scene")
  local Physics=require("engine.physics")
  local Character=require("engine.character2d")
  local s=Scene.new("test")
  local p=Physics.new(s,love.physics,{gravityY=900})
  local function body(id,x,y,def)
    local o=s:add(id);o.components.transform.x=x;o.components.transform.y=y
    return p:add(id,def)
  end
  body("floor",0,300,{kind="static",width=600,height=20})
  local player=body("hero",0,50,{width=20,height=40,fixedRotation=true,friction=0})
  local begin,ended=0,0
  s.events:on("collision.begin",function(a,b) if a=="hero" or b=="hero" then begin=begin+1 end end)
  s.events:on("collision.end",function(a,b) if a=="hero" or b=="hero" then ended=ended+1 end end)
  for i=1,180 do s:update(1/60) end
  assert(p:grounded("hero"),"ground contact missing")
  assert(math.abs(s.objects.hero.components.transform.y-270)<3)
  local controller=Character.new(p,"hero")
  controller:control(0,true);s:update(1/60)
  local _,vy=player.body:getLinearVelocity();assert(vy<0 and begin>0)
  for i=1,15 do s:update(1/60) end
  assert(ended>0)
  body("sensor",100,100,{kind="static",sensor=true,width=30,height=30})
  p:teleport("hero",100,100);p:velocity("hero",0,0);s:update(1/60)
  assert(not p:grounded("hero"))
  body("a",-100,100,{kind="dynamic",shape="circle",radius=10})
  body("b",-150,100,{kind="dynamic",shape="circle",radius=10})
  p:joint("link","a","b",{kind="distance"})
  s:remove("a");s:update(1/60)
  assert(not p.bodies.a and not p.joints.link)
  s.objects.hero.enabled=false;s:update(1/60);assert(not player.body:isActive())
  p:close();assert(not s.physics)
  print("Real LÖVE Box2D tests passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
