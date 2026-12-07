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
  body("polygon",400,200,{kind="static",shape="polygon",vertices={-20,10,20,10,0,-20},categories={2}})
  local hit=p:raycast(400,100,400,250)
  assert(hit and hit.id=="polygon" and hit.fraction>0)
  assert(not p:raycast(400,100,400,250,{ignore="polygon"}))
  local found=p:queryAABB(370,170,430,230)
  assert(#found==1 and found[1]=="polygon")
  assert(#p:queryAABB(370,170,430,230,{ignore="polygon"})==0)
  local before=p:stats().droppedTime
  s:update(1);assert(p:stats().lastSteps==8 and p:stats().droppedTime>before)
  local custom=Scene.new("custom");local fixed=Physics.new(custom,love.physics,{step=1/120,maxSteps=2,gravityY=0})
  custom:add("body");local damped=fixed:add("body",{linearDamping=2,angularDamping=3})
  assert(damped.body:getLinearDamping()==2 and damped.body:getAngularDamping()==3)
  custom:update(.1);assert(fixed:stats().lastSteps==2);fixed:close()
  local Tilemap=require("engine.tilemap")
  local map=Tilemap.new(4,4,32);map:addLayer("solid",{solid=true})
  map:set("solid",1,4,1);map:set("solid",2,4,1)
  local ids=map:buildPhysics("solid",s,p,"map")
  assert(#ids==1 and p.bodies[ids[1]])
  p:close();assert(not s.physics)
  local Game=require("examples.platform_game")
  local scene=Scene.new("demo")
  local game=Game.new(scene,love.physics)
  game.physics:teleport("hero",1200,270)
  scene:update(1/60)
  assert(game:result(1/60)==true,"platform demo goal missing")
  assert(game.camera.x>320,"camera did not follow")
  game:close()
  local Host=require("engine.game_host")
  local Runtime=require("examples.platform_runtime")
  local host=Host.new({physics=love.physics});host:register("platform",Runtime.new)
  local live=host:start("platform")
  live.game.physics:teleport("hero",400,210)
  live.game.physics:velocity("hero",30,-40);live.game.elapsed=7
  local checkpoint=host:checkpoint()
  local resumed=host:resume(checkpoint,"platform")
  local state=resumed.active.game:snapshot()
  assert(math.abs(state.x-400)<.01 and math.abs(state.y-210)<.01 and math.abs(state.vy+40)<.01 and state.elapsed==7)
  host:close();resumed:update(1/60);resumed:close()
  local Project=require("engine.project")
  local Player=require("engine.project_player")
  local project=Project.new({version=1,id="physics-project",title="Physics",entry={kind="scene",id="level"},scenes={level={
    objects={{id="hero",transform={x=20,y=20}},{id="floor",transform={x=20,y=100}}},
    config={physics={gravityY=900},bodies={hero={width=10,height=10},floor={kind="static",width=100,height=10}},
      collisions={{phase="begin",a="hero",b="floor",event="land"}}},
    logic={rules={{event="land",actions={{op="set",var="landed",value=true}}}}}
  }}})
  local player=Player.new(project,{graphics={},font={getHeight=function() return 14 end},physics=love.physics})
  for i=1,120 do player:update(1/60) end
  assert(player.scene.logic.variables.landed==true)
  assert(player.scene.physics:grounded("hero"))
  player:close();assert(not player.scene.physics)
  local advanced=Project.new({version=1,id="tiles-joints",title="Tiles",entry={kind="scene",id="level"},
    assets={tiles={kind="atlas",path="assets/tiles.png",frameWidth=16,frameHeight=16}},
    maps={level={width=4,height=4,size=16,atlas="tiles",layers={{name="solid",solid=true,tiles={{1,4,1},{2,4,1}}}}}},
    scenes={level={objects={{id="a",transform={x=10,y=10}},{id="b",transform={x=20,y=10}}},
    config={map="level",mapColliders={"solid"},physics={gravityY=0},bodies={a={},b={}},joints={{id="link",kind="distance",a="a",b="b"}}}}}})
  local scene=advanced:scene("level")
  local config=advanced:sceneConfig("level")
  local phy=require("engine.scene_config").attachPhysics(advanced,scene,config,love.physics)
  assert(phy.bodies["tile:solid:1"] and phy.joints.link and phy:stats().bodies==3)
  scene:update(1/60);phy:close()
  print("Real LÖVE Box2D, project physics, tile colliders and joints tests passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
