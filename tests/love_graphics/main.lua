local function run()
  local g=love.graphics
  local Light=require("engine.lighting")
  local light=Light.new(g)
  light:add({x=32,y=32,radius=24,color={1,.8,.5}})
  g.clear(1,1,1,1);light:draw(64,64)
  local shader=require("engine.shaders").new(g)
  shader:register("tint",[[vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) { return Texel(tex,uv)*color; }]])
  shader:apply("tint",{},function() g.rectangle("fill",0,0,10,10) end)
  local particles=require("engine.particles").new({rate=10})
  particles:update(.5);particles:draw(g)
  print("Real LOVE graphics smoke passed")
end
function love.load()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then io.stderr:write(err.."\n") end
  love.event.quit(ok and 0 or 1)
end
