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
  shell:draw();assert(c:save())
  shell:keypressed("f6");assert(c.preview.player)
  shell:update(1/60);shell:draw()
  shell:keypressed("escape");assert(not c.preview.player)
  shell:resize(640,400);shell:draw()
  assert(not shell:quit() and shell.closed);shell:update(1/60);shell:draw()
  print("Real LÖVE editor shell, drag, save, preview and shutdown passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
