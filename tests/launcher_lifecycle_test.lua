-- Test the platform adapter without requiring LÖVE or a display.
local closed,dispatched,updated,drawn,resized=0,0,0,0,0
local p={project={manifest={title="Test"}}}
function p:dispatch(...) assert(not self.closed);dispatched=dispatched+1 end
function p:update(dt) assert(not self.closed);updated=updated+1 end
function p:draw() assert(not self.closed);drawn=drawn+1 end
function p:resize(w,h,font) assert(not self.closed);resized=resized+1 end
function p:close() assert(not self.closed);self.closed=true;closed=closed+1 end
package.loaded["engine.project"]={encode=function()return "manifest" end}
package.loaded["engine.project_player"]={fromBytes=function()return p end}
package.loaded["examples.platform_runtime"]={new=function()end}
love={graphics={getDimensions=function()return 640,360 end,newFont=function()return {}end,clear=function()end},
 window={setTitle=function()end},filesystem={},mouse={isDown=function()return true end}}
local launcher=require("examples.project_launcher")
assert(launcher.install({"--project-demo"})==p)
love.update(.01);love.draw();love.resize(320,240)
love.keypressed("space");love.mousemoved(1,2,1,1,false);love.touchpressed(1,1,2)
assert(updated==1 and drawn==1 and resized==1 and dispatched==6)
love.quit();love.quit()
love.update(.01);love.draw();love.resize(320,240)
love.keypressed("space");love.keyreleased("space");love.focus(false)
love.mousemoved(1,2,1,1,false);love.mousepressed(1,2,1,false);love.mousereleased(1,2,1,false)
love.touchpressed(1,1,2);love.touchmoved(1,1,2);love.touchreleased(1,1,2)
love.gamepadpressed({}, "a");love.gamepadreleased({}, "a");love.gamepadaxis({}, "leftx", .5);love.joystickremoved({})
love.wheelmoved(0,1);love.textinput("a")
assert(closed==1 and updated==1 and drawn==1 and resized==1 and dispatched==6)
print("Launcher ignores all late callbacks after shutdown")
