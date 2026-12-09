-- Local prototype workspace. Files live in LÖVE's save directory.
local Controller=require("editor.controller")
local Shell=require("editor.shell")
local Platform=require("examples.platform_runtime")
local Store=require("editor.project_store")
local MediaLove=require("engine.media_love")
local Launcher={}
function Launcher.install(args)
  local fs=love.filesystem
  local store=Store.new(fs)
  local c=Controller.new(store:at("editor-workspace"),store)
  local sample=false
  for _,arg in ipairs(args or {}) do if arg=="--alpha-sample" then sample=true end end
  if sample then
    local id,reason=require("examples.alpha_sample").install(store)
    if id then c:open(id) else c.status=tostring(reason) end
  elseif fs.getInfo("editor-workspace/project.lfs","file") then
    c:open();c.status="Legacy workspace opened; files retained"
  else
    c.status="Abra um projeto ou crie um novo."
  end
  love.window.setTitle("Lua-Flash Studio | Editor 0.36")
  local w,h=love.graphics.getDimensions()
  local shell=Shell.new(c,{graphics=love.graphics,font=love.graphics.newFont(12),width=w,height=h,
    physics=love.physics,audio=love.audio,getClipboard=love.system.getClipboardText,setClipboard=love.system.setClipboardText,mediaAdapter=function(storage)return MediaLove.adapter(love,assert(storage.createExclusive))end,factories={challenge=Platform.new},quit=function()love.event.quit()end})
  if sample and c:document() then shell:goHome() else shell:showProjects() end
  love.draw=function()shell:draw()end
  love.update=function(dt)shell:update(dt)end
  love.resize=function(w,h)if w>0 and h>0 then shell:resize(w,h)end end
  love.keypressed=function(k) shell:keypressed(k,love.keyboard.isDown("lctrl","rctrl"),love.keyboard.isDown("lshift","rshift")) end
  love.textinput=function(t)shell:textinput(t)end
  love.mousepressed=function(x,y,b,t)if not t then shell:pointer("down",x,y,b)end end
  love.mousereleased=function(x,y,b,t)if not t then shell:pointer("up",x,y,b)end end
  love.mousemoved=function(x,y,dx,dy,t)if not t then
    shell.mouseX=x;shell.mouseY=y
    for _,b in ipairs({1,3}) do if love.mouse.isDown(b) then shell:pointer("move",x,y,b) end end
  end end
  love.wheelmoved=function(_,y)local x,my=love.mouse.getPosition();shell:wheel(y,x,my)end
  for _,name in ipairs({"keyreleased","gamepadpressed","gamepadreleased","gamepadaxis","joystickremoved","focus"}) do
    local event=name;love[event]=function(...)
      if shell.closed then return end
      if event=="focus" and not (...) then shell.drag=nil;shell.pan=nil;shell.mapStroke=nil;shell.mapPan=nil end
      if c.preview.player then c.preview.player:dispatch(event,...) end
    end
  end
  for _,name in ipairs({"touchpressed","touchreleased","touchmoved"}) do
    local event=name;local phase=event=="touchpressed" and "down" or event=="touchreleased" and "up" or "move"
    love[event]=function(id,x,y) if not shell.closed and c.preview.player then
      c.preview.player:dispatch("pointer","touch",id,phase,x,y,shell.width,shell.height)
    end end
  end
  love.filedropped=function(file)
    if shell.closed or shell.modal or c.preview.player or not c:document() then return end
    local ok,err=pcall(function()
      assert(file:open("r"))
      local size=file:getSize();assert(size>0 and size<=32*1024*1024,"media size limit")
      local bytes=file:read(size);assert(type(bytes)=="string" and #bytes==size,"could not read file")
      shell:importFile(file:getFilename(),bytes)
    end)
    pcall(file.close,file)
    if not ok then c.status=tostring(err) end
  end
  love.quit=function()return shell:quit()end
  return shell
end
return Launcher
