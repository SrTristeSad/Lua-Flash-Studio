-- LÖVE adapter for a manifest in the application filesystem.
local Project=require("engine.project")
local Player=require("engine.project_player")
local Platform=require("examples.platform_runtime")
local Launcher={}
function Launcher.install(args)
  local demo,alpha=false,false
  for _,a in ipairs(args or {}) do if a=="--project-demo" then demo=true elseif a=="--alpha-demo" then alpha=true end end
  local raw
  if alpha then raw=Project.encode(require("examples.alpha_manifest"))
  elseif demo then raw=Project.encode(require("examples.player_manifest"))
  else raw=assert(love.filesystem.read("project.lfs")) end
  local player
  local status=""
  local function save()
    local ok,err=player:save(1);status=ok and "Saved" or tostring(err);return ok
  end
  local function load()
    local ok,err=player:load(1);status=ok and "Loaded" or tostring(err);return ok
  end
  local function font(w,h) return love.graphics.newFont(math.max(12,math.min(24,math.floor(math.min(w,h)*.035)))) end
  local w,h=love.graphics.getDimensions()
  local services={physics=love.physics,audio=love.audio,save=save,load=load,status=function() return status end}
  player=Player.fromBytes(raw,{graphics=love.graphics,font=font(w,h),width=w,height=h,
    filesystem=love.filesystem,factories={challenge=Platform.new},services=services})
  love.window.setTitle(player.project.manifest.title)
  -- LÖVE may drain queued input/window events after quit has begun.
  -- Keep the player strict; the platform adapter ignores late callbacks.
  love.update=function(dt) if not player.closed then player:update(dt) end end
  love.draw=function() if not player.closed then love.graphics.clear(.08,.1,.15);player:draw() end end
  love.resize=function(w,h) if not player.closed and w>0 and h>0 then player:resize(w,h,font(w,h)) end end
  for _,name in ipairs({"keypressed","keyreleased","gamepadpressed","gamepadreleased","gamepadaxis","joystickremoved","focus","wheelmoved","textinput"}) do
    local event=name;love[event]=function(...) if not player.closed then return player:dispatch(event,...) end end
  end
  local function pointer(source,id,phase,x,y)
    if not player.closed then return player:dispatch("pointer",source,id,phase,x,y,love.graphics.getDimensions()) end
  end
  love.mousepressed=function(x,y,b,touch) if not touch then pointer("mouse",b,"down",x,y) end end
  love.mousereleased=function(x,y,b,touch) if not touch then pointer("mouse",b,"up",x,y) end end
  love.mousemoved=function(x,y,dx,dy,touch) if not player.closed and not touch then
    player:dispatch("mousemoved",x,y,dx,dy)
    for b=1,3 do if love.mouse.isDown(b) then pointer("mouse",b,"move",x,y) end end
  end end
  love.touchpressed=function(id,x,y) pointer("touch",id,"down",x,y) end
  love.touchreleased=function(id,x,y) pointer("touch",id,"up",x,y) end
  love.touchmoved=function(id,x,y) pointer("touch",id,"move",x,y) end
  love.quit=function() if not player.closed then player:close() end end
  return player
end
return Launcher
