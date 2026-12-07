-- Informational CPU microbenchmark, no device/FPS guarantee.
local Nav=require("engine.navigation")
local Particles=require("engine.particles")
local Scene=require("engine.scene")
local function measure(label,n,fn)
  collectgarbage("collect")
  local before=collectgarbage("count");local t=os.clock()
  for i=1,n do fn(i) end
  local elapsed=os.clock()-t
  collectgarbage("collect")
  print(string.format("%s: %d iterations, %.3f ms total, %.3f KiB retained Lua heap delta",label,n,elapsed*1000,collectgarbage("count")-before))
end
local s=Scene.new("bench")
for i=1,1000 do s:add("o"..i);s:attach("o"..i,"tick",{update=function() end}) end
measure("Scene 1000 objects",120,function() s:update(1/60) end)
local p=Particles.new({limit=1024,rate=1024,life=.5},function() return .5 end)
measure("Particle pool",600,function() p:update(1/60) end)
local stats=p:stats();assert(stats.allocated<=1024)
print("Particle records allocated: "..stats.allocated)
measure("A* 128x128 diagonal",60,function()
  assert(Nav.find(128,128,function()return false end,1,1,128,128,nil,{diagonal=true}))
end)
