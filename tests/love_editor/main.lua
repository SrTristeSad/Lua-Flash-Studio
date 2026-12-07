local function run()
  local Controller=require("editor.controller")
  local Shell=require("editor.shell")
  local disk={}
  local c=Controller.new({read=function(k)return disk[k]end,write=function(k,v)disk[k]=v;return true end})
  assert(c:create("ci","Editor smoke","scene"))
  local shell=Shell.new(c,{graphics=love.graphics,font=love.graphics.newFont(12),width=960,height=540,physics=love.physics,quit=function()end})
  shell:draw();shell:_setTab("object");shell:draw()
  assert(c:addObject());shell:draw()
  local marker=shell.markers[1];local v=shell.view
  shell:pointer("down",marker.x,marker.y,1);shell:pointer("move",marker.x+20,marker.y+10,1)
  shell:pointer("up",marker.x+20,marker.y+10,1)
  local o=c:selectedObject();assert(o.transform.x>320 and o.transform.y>180)
  -- Real PNG import and sprite rendering, scoped project path.
  local Store=require("editor.project_store")
  local MediaLove=require("engine.media_love")
  local storage=Store.new(love.filesystem):at("editor-smoke")
  c.workspace.storage=storage
  local data=love.image.newImageData(16,16);data:mapPixel(function()return 1,0,0,1 end)
  local encoded=data:encode("png")
  assert(c:importAsset("hero","png",encoded:getString(),MediaLove.adapter(love,storage.createExclusive)))
  encoded:release();data:release()
  assert(c:command("setSprite","main",o.id,{asset="hero"}))
  shell:draw();assert(shell.stageView.renderer.resources.images["assets/hero.png"])
  local oldX=c:selectedObject().transform.x
  local oldRevision=c:document().revision
  local m=shell.markers[1]
  shell:pointer("down",m.x,m.y,1);shell:pointer("move",m.x+30,m.y,1);shell:draw()
  assert(shell.markers[1].x>m.x and c:document().revision==oldRevision)
  assert(c:selectedObject().transform.x==oldX)
  assert(shell.stageView.scene.objects[o.id].components.transform.x==oldX)
  shell:keypressed("escape");shell:draw();assert(math.abs(shell.markers[1].x-m.x)<.01)
  local view=shell.view
  local x,y=view.x+o.transform.x*view.scale,view.y+o.transform.y*view.scale
  assert(shell.stageView:hit(o.transform.x,o.transform.y)==o.id)
  shell:wheel(1,x,y);shell:draw();assert(shell.zoom>1)
  local newView=shell.view
  assert(math.abs(newView.x+o.transform.x*newView.scale-x)<.01)
  shell:pointer("down",x,y,3);shell:pointer("move",x+15,y+10,3);shell:pointer("up",x+15,y+10,3)
  shell:draw();assert(shell.panX~=0)
  assert(c:command("setBody","main",o.id,{kind="dynamic",shape="circle",radius=8}))
  shell:draw()
  local rr=shell.inspectorRect
  shell:wheel(-4,rr.x+8,rr.y+8);shell:draw()
  assert(shell.inspectorOffset>0)
  local before=c:selectedObject().transform.y
  shell:update(.1);assert(c:selectedObject().transform.y==before)
  local data2=love.image.newImageData(32,16);local png=data2:encode("png")
  assert(c:importAsset("sheet","png",png:getString(),MediaLove.adapter(love,storage.createExclusive),{frameWidth=16,frameHeight=16}))
  png:release();data2:release()
  assert(shell:_atlasCount("sheet")==2)
  assert(c:command("addAnimation","walk","sheet","idle",{frames={1,2},fps=10}))
  assert(c:command("setSprite","main",o.id,{asset="sheet",animation="walk"}))
  shell:draw();shell.animate=true
  local anim=shell.stageView.scene.objects[o.id].components.animation
  assert(anim:frame()==1);shell:update(.11);assert(anim:frame()==2)
  assert(c:save())
  shell:keypressed("f6");assert(c.preview.player)
  shell:update(1/60);shell:draw()
  shell:keypressed("escape");assert(not c.preview.player)
  assert(c:create("vn","Story smoke","story"))
  assert(c:command("addNode","ending",{kind="end"}))
  assert(c:command("replaceNode","start",{kind="say",text="Hello",next="ending"}))
  assert(c:select("node","start"));shell:_setTab("node");shell:draw()
  assert(shell.storyRect and not shell.view)
  assert(c:command("addAsset","hero",{kind="image",path="assets/hero.png"}))
  assert(c:command("useBackgroundAsset","start","hero"))
  assert(c:command("useCharacterAsset","start","hero"))
  shell:draw()
  assert(shell.storyStage.stage and shell.storyStage.renderer)
  local r=shell.storyStage.rect;local ax=r.x+r.w*.5;local ay=r.y+r.h*.65
  assert(shell.storyStage:hit(ax,ay)=="hero")
  shell:pointer("down",ax,ay,1);shell:pointer("move",ax+20,ay-10,1);shell:pointer("up",ax+20,ay-10,1)
  assert(c:definition().story.nodes.start.view.actors[1].x>.5)
  shell:draw()
  shell:_prompt("Dialogue","Olá",function(v)assert(c:command("patchNode","start",{text=v}))end,true)
  shell:keypressed("return",false);shell:textinput("World");shell:keypressed("return",true)
  assert(c:definition().story.nodes.start.text=="Olá\nWorld")
  assert(c:save())
  shell:keypressed("f6");assert(c.preview.player)
  shell:update(.1);shell:draw();shell:keypressed("escape")
  shell:resize(640,400);shell:draw()
  assert(not shell:quit() and shell.closed);shell:update(1/60);shell:draw()
  print("Real LÖVE editor shell, drag, save, preview and shutdown passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
