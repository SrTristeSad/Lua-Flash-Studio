-- Local prototype workspace. Files live in LÖVE's save directory.
local Controller=require("editor.controller")
local Shell=require("editor.shell")
local Platform=require("examples.platform_runtime")
local Launcher={}
function Launcher.install()
  local fs=love.filesystem
  assert(fs.createDirectory("editor-workspace"))
  local storage={read=function(path)return fs.read("editor-workspace/"..path)end,
    write=function(path,bytes)return fs.write("editor-workspace/"..path,bytes)end}
  local c=Controller.new(storage)
  if fs.getInfo("editor-workspace/project.lfs") then c:open()
  else c:create("untitled","Untitled","scene") end
  love.window.setTitle("Lua-Flash Studio | Editor 0.3")
  local w,h=love.graphics.getDimensions()
  local shell=Shell.new(c,{graphics=love.graphics,font=love.graphics.newFont(12),width=w,height=h,
    physics=love.physics,audio=love.audio,factories={challenge=Platform.new},quit=function()love.event.quit()end})
  love.draw=function()shell:draw()end
  love.update=function(dt)shell:update(dt)end
  love.resize=function(w,h)if w>0 and h>0 then shell:resize(w,h)end end
  love.keypressed=function(k) shell:keypressed(k,love.keyboard.isDown("lctrl","rctrl"),love.keyboard.isDown("lshift","rshift")) end
  love.textinput=function(t)shell:textinput(t)end
  love.mousepressed=function(x,y,b,t)if not t then shell:pointer("down",x,y,b)end end
  love.mousereleased=function(x,y,b,t)if not t then shell:pointer("up",x,y,b)end end
  love.mousemoved=function(x,y,dx,dy,t)if not t and love.mouse.isDown(1) then shell:pointer("move",x,y,1)end end
  love.wheelmoved=function(_,y)shell:wheel(y)end
  for _,name in ipairs({"keyreleased","gamepadpressed","gamepadreleased","gamepadaxis","joystickremoved","focus"}) do
    local event=name;love[event]=function(...)
      if shell.closed then return end
      if event=="focus" and not (...) then shell.drag=nil end
      if c.preview.player then c.preview.player:dispatch(event,...) end
    end
  end
  for _,name in ipairs({"touchpressed","touchreleased","touchmoved"}) do
    local event=name;local phase=event=="touchpressed" and "down" or event=="touchreleased" and "up" or "move"
    love[event]=function(id,x,y) if not shell.closed and c.preview.player then
      c.preview.player:dispatch("pointer","touch",id,phase,x,y,shell.width,shell.height)
    end end
  end
  love.quit=function()return shell:quit()end
  return shell
end
return Launcher
