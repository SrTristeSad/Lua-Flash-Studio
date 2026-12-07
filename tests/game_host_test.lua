local Host=require("engine.game_host")
local h=Host.new({})
local ctx,draws,updates,events,closed
draws,updates,events,closed=0,0,0,0
h:register("puzzle",function(c)
  ctx=c
  c.core:scene("menu");c.core:scene("play");c.core:load("menu")
  return {
    update=function(self,dt) updates=updates+1;c.core:update(dt) end,
    draw=function() draws=draws+1 end,
    keypressed=function(self,key) events=events+1;c.core:load("play") end,
    close=function() closed=closed+1 end
  }
end)
h:register("other",function(c) return {update=function() c.finish(42) end} end)
h:start("puzzle")
h:dispatch("keypressed","space");assert(ctx.core.active.id=="play")
h:update(.1);h:draw({},100,100)
assert(draws==1 and updates==1 and events==1)
assert(not h:takeResult())
assert(ctx.finish(false) and not ctx.finish(true))
h:dispatch("keypressed","space");assert(events==1)
local done,result=h:takeResult();assert(done and result==false and closed==1 and not h.active)
h:start("other");assert(not ctx.finish(true));h:update(.1)
done,result=h:takeResult();assert(done and result==42)
assert(not pcall(h.start,h,"missing"))
h:register("bad",function() error("bad game") end)
assert(not pcall(h.start,h,"bad") and not h.active)
print("Independent game host tests passed")
