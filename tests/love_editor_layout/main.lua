-- Real LÖVE rendering of the confirmed editor navigation. CI-only.
local function run()
  love.filesystem.setIdentity("lua-flash-layout-ci")
  assert(love.filesystem.createDirectory("captures"))
  local Store=require("editor.project_store")
  local Controller=require("editor.controller")
  local Shell=require("editor.shell")
  local store=Store.new(love.filesystem)
  local id,reason=require("examples.alpha_sample").install(store);assert(id,reason)
  local c=Controller.new(store:at("editor-workspace"),store)
  assert(c:open(id))
  local g=love.graphics
  local s=Shell.new(c,{graphics=g,font=g.newFont(12),width=960,height=540,physics=love.physics,quit=function()end})
  local function capture(name)
    local canvas=g.newCanvas(s.width,s.height)
    g.push("all");g.setCanvas(canvas)
    local ok,err=pcall(s.draw,s)
    g.setCanvas();g.pop()
    assert(ok,err)
    local data=canvas:newImageData()
    assert(data:encode("png","captures/"..name..".png"));data:release();canvas:release()
  end
  local function press(r)
    assert(r);s:pointer("down",r.x+r.w/2,r.y+r.h/2,1)
  end
  s:showProjects();capture("01-projetos")
  assert(s.homeActions.new and s.homeRect.x==0)
  press(s.homeRows["project:"..id]);assert(s.screen=="home")
  capture("02-historia")
  assert(s.homeActions.scene and s.homeActions.resources and not s.homeActions.cinematic and not s.homeActions.game)
  for _,r in pairs(s.homeActions) do assert(r.y>=s.homeRect.y+s.homeRect.h) end
  press(s.homeActions.scene);assert(s.modal);s:keypressed("escape")
  press(s.homeRows["node:intro"]);assert(s.screen=="editor" and c.selection.id=="intro")
  capture("03-cena-narrativa")
  assert(not s.storyNavRect and s.storyRect.w==960)
  press(s.storyActions.options);assert(s.elementPicker);capture("04-opcoes-narrativas")
  s:keypressed("escape")
  s:goHome();s.showExtensions=true;s:draw()
  -- Navigate to the actual rows rather than invoking the editors directly.
  local function openRow(key)
    for _=1,30 do
      s:draw()
      if s.homeRows[key] then
        local offset=s.homeOffset
        press(s.homeRows[key]);assert(s.screen=="editor")
        return offset
      end
      s:wheel(-1,100,150)
    end
    error("unreachable history row: "..key)
  end
  local offset=openRow("scene:opening");capture("05-animacao")
  assert(s:_isCinematic() and s.objectListRect and s.inspectorRect)
  s:goHome();s:draw();assert(s.homeOffset==offset)
  openRow("scene:puzzle");capture("06-minigame")
  assert(not s:_isCinematic() and s.objectListRect and s.inspectorRect)
  s:goHome();s.showExtensions=false;s:resize(640,400);capture("07-historia-640x400")
  s:wheel(-100,100,150);s:draw();assert(s.homeOffset==s.homeMaxOffset and not s.homeRows["scene:puzzle"])
  s:_openItem("node","intro");capture("08-narrativa-640x400")
  assert(s.storyRect.w==640 and not s.storyNavRect)
  press(s.dialogueHitRect);assert(s.dialogueForm);capture("09-editar-dialogo");s:keypressed("escape")
  s:_addSceneChoices("intro",c:definition().story.nodes.intro);capture("10-criar-escolhas")
  s:keypressed("escape")
  s:_openItem("node","choice");s:draw();press(s.dialogueHitRect)
  assert(s.elementPicker and #s.elementPicker.items==2);capture("11-editar-escolhas")
  s:keypressed("escape");s:quit()
  print("Editor layout captures generated at "..love.filesystem.getSaveDirectory())
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(tostring(err).."\n") end
  love.event.quit(ok and 0 or 1)
end
