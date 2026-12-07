local function run()
  local g=love.graphics
  local Light=require("engine.lighting")
  local light=Light.new(g)
  light:add({x=32,y=32,radius=24,color={1,.8,.5}})
  g.clear(1,1,1,1);light:draw(64,64)
  local test=Light.new(g);test.ambient={0,0,0}
  test:add({x=32,y=32,radius=24,color={1,0,0},shadows={{24,24,40,24,40,40,24,40}}})
  test:add({x=32,y=32,radius=24,color={0,1,0}})
  local pixels=test:build(64,64):newImageData()
  local r,green=pixels:getPixel(32,32)
  assert(r<.05 and green>.8,"per-light shadow isolation")
  assert(pixels:getPixel(32,20)>.1,"shadow leakage")
  pixels:release()
  local shader=require("engine.shaders").new(g)
  shader:register("tint",[[vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) { return Texel(tex,uv)*color; }]])
  shader:apply("tint",{},function() g.rectangle("fill",0,0,10,10) end)
  local particles=require("engine.particles").new({rate=10})
  particles:update(.5);particles:draw(g)
  local sk=require("engine.skeleton").new({{id="root",length=10},{id="arm",parent="root",x=10,length=8}})
  local skin=require("engine.skin_mesh").new(sk,{
    {x=0,y=0,u=0,v=0,weights={{bone="root",weight=1}}},
    {x=18,y=0,u=1,v=0,weights={{bone="arm",weight=1}}},
    {x=10,y=5,u=.5,v=1,weights={{bone="root",weight=.5},{bone="arm",weight=.5}}}
  },{1,2,3})
  skin:build(g)
  local rig=require("engine.rig").new(sk)
  rig:addMesh(skin)
  local scene=require("engine.scene").new("rig")
  scene:add("actor");scene:attach("actor","rig",rig)
  sk:ik2("root","arm",10,8,1)
  require("engine.renderer").new(g,{}):draw(scene,require("engine.camera").new(64,64),64,64)
  skin:release()
  local ui=require("engine.ui").new()
  ui:resize(64,64);ui:add("panel",{kind="panel",w=1,h=1})
  ui:add("button",{kind="button",parent="panel",w=.5,h=.5,text="OK"})
  ui:add("bar",{kind="bar",y=.7,h=.2,value=.4})
  ui:draw(g)
  local Project=require("engine.project")
  local Player=require("engine.project_player")
  local project=Project.new({version=1,id="graphics-project",title="Graphics",entry={kind="story"},story={
    start="a",nodes={a={kind="say",text="Project player",next="end"},["end"]={kind="end"}}
  }})
  local player=Player.new(project,{graphics=g,font=g.getFont(),width=640,height=360})
  player:update(.1);player:draw();player:close()
  local image=love.image.newImageData(4,4)
  local encoded=image:encode("png")
  local adapter=require("engine.media_love").adapter(love,function() return true end)
  assert(adapter.validate(encoded:getString(),{kind="image",path="assets/test.png"}))
  assert(adapter.validate(encoded:getString(),{kind="atlas",path="assets/test.png",frameWidth=2,frameHeight=2}))
  assert(not adapter.validate(encoded:getString(),{kind="atlas",path="assets/test.png",frameWidth=3,frameHeight=3}))
  encoded:release();image:release()
  print("Real LOVE graphics, UI, project player and media validation smoke passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
