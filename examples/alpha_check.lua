-- Diagnostic of the actual packaged application, without writing project or game saves.
local Launcher=require("examples.project_launcher")
local Check={}
local function advance(p)
  for _=1,30 do
    if p.story:node().kind~="say" then return end
    love.keypressed("space")
  end
  assert(p.story:node().kind~="say","dialogue did not advance")
end
local function click(widget)
  local x,y,w,h=widget[1],widget[2],widget[3],widget[4]
  love.mousepressed(x+w/2,y+h/2,1,false)
  love.mousereleased(x+w/2,y+h/2,1,false)
  love.update(.01)
end
function Check.run()
  local active
  local ok,err=xpcall(function()
    for _,route in ipairs({"win","lose","skip"}) do
      local p=Launcher.install({"--alpha-demo"})
      active=p
      love.draw()
      advance(p)
      assert(p.story.current=="cut" and p.host.active)
      local cut=p.host.active.game.player
      love.update(1.25);love.draw()
      assert(cut.scene.objects.signal.components.transform.x==320)
      love.update(1.25)
      assert(cut.closed and p.story.current=="choice")
      assert(love.keypressed(route=="skip" and "2" or "1"))
      if route~="skip" then
        advance(p)
        assert(p.story.current=="game")
        local game=p.host.active.game.player
        local ui=game.hud.ui
        if route=="win" then
          click({ui:rect("move")})
          assert(game.scene.logic.variables.position==2)
          click({ui:rect("move")})
          assert(game.scene.logic.variables.position==3)
        end
        love.draw()
        click({ui:rect("confirm")})
        assert(game.closed and p.story.variables.won==(route=="win"))
      end
      assert(not p.host.active and p.story.current==route)
      love.draw();advance(p);assert(p.story.current=="finish")
      love.quit();assert(p.closed);active=nil
    end
  end,debug.traceback)
  if active and not active.closed then pcall(active.close,active) end
  if ok then print("Alpha package check passed: cinematic, mouse controls, win, lose, skip")
  else io.stderr:write(tostring(err).."\n") end
  love.event.quit(ok and 0 or 1)
end
return Check
