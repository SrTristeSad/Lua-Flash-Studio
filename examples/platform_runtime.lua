-- Adapter of the platform game to the independent host; all UI/input belongs here.
local Game=require("examples.platform_game")
local Controls=require("engine.virtual_controls")
local Actions=require("engine.action_input")
local P=require("engine.particles")
local Runtime={saveVersion=1}
Runtime.__index=Runtime
function Runtime.new(context)
  local scene=context.core:scene("level")
  context.core:load("level")
  local self=setmetatable({context=context,game=Game.new(scene,context.services.physics),
    controls=Controls.new({{action="left",x=.035,y=.80,w=.16,h=.16},{action="right",x=.21,y=.80,w=.16,h=.16},{action="jump",x=.79,y=.80,w=.18,h=.16}})},Runtime)
  self.actions=Actions.new(context.options.bindings or {
    left={{kind="key",code="left"},{kind="key",code="a"},{kind="button",code="dpleft"},{kind="axis",code="leftx",direction=-1},{kind="virtual",code="left"}},
    right={{kind="key",code="right"},{kind="key",code="d"},{kind="button",code="dpright"},{kind="axis",code="leftx",direction=1},{kind="virtual",code="right"}},
    jump={{kind="key",code="space"},{kind="key",code="up"},{kind="button",code="a"},{kind="virtual",code="jump"}}
  })
  self.weather=P.weather("snow",640,360)
  return self
end
function Runtime:update(dt)
  self.game:control(self.actions:axis("left","right"),self.actions:down("jump"))
  self.context.core:update(dt);self.weather:update(dt)
  local result=self.game:result(dt)
  if result~=nil then self.context.finish(result) end
end
function Runtime:snapshot()
  local g=self.game
  local b=g.physics.bodies.hero.body
  local x,y=b:getPosition();local vx,vy=b:getLinearVelocity()
  return {x=x,y=y,vx=vx,vy=vy,elapsed=g.elapsed}
end
function Runtime:restore(s)
  local function bounded(v,min,max)
    assert(type(v)=="number" and v>=min and v<=max,"invalid platform checkpoint")
    return v
  end
  local x,y=bounded(s.x,-100,1380),bounded(s.y,-10000,10000)
  local vx,vy=bounded(s.vx,-10000,10000),bounded(s.vy,-10000,10000)
  local elapsed=bounded(s.elapsed,0,30)
  assert(elapsed<30,"expired platform checkpoint")
  local g=self.game
  g.physics:teleport("hero",x,y);g.physics:velocity("hero",vx,vy)
  g.elapsed=elapsed;g.won=false;g.controller.jumpHeld=false
  g.camera:follow(x,y,1,{left=0,top=0,right=1280,bottom=384},8)
  self.actions:reset();self.controls:reset()
end
function Runtime:keypressed(key)
  if key=="f5" and self.context.services.save then self.context.services.save()
  elseif key=="f9" and self.context.services.load then self.context.services.load()
  else self.actions:key(key,true) end
end
local function checkpointButtons(w,h)
  return {{x=8,y=8,w=w*.16,h=32,action="save"},{x=w-w*.16-8,y=8,w=w*.16,h=32,action="load"}}
end
function Runtime:keyreleased(key) self.actions:key(key,false) end
function Runtime:gamepadpressed(device,button) self.actions:gamepadButton(device,button,true) end
function Runtime:gamepadreleased(device,button) self.actions:gamepadButton(device,button,false) end
function Runtime:gamepadaxis(device,axis,value) self.actions:gamepadAxis(device,axis,value) end
function Runtime:joystickremoved(device) self.actions:disconnect(device) end
function Runtime:pointer(source,id,phase,x,y,w,h)
  if phase=="down" then
    for _,r in ipairs(checkpointButtons(w,h)) do
      if x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h and self.context.services[r.action] then
        self.context.services[r.action]();return
      end
    end
  end
  self.controls:pointer(source,id,phase,x,y,w,h)
  self.actions:setVirtual({left=self.controls:down("left"),right=self.controls:down("right"),jump=self.controls:down("jump")})
end
function Runtime:focus(focused)
  if not focused then self.actions:reset();self.controls:reset() end
end
function Runtime:draw(g,w,h)
  g.clear(.08,.14,.20)
  self.game:draw(g,w,h)
  g.push("all");g.scale(w/640,h/360);self.weather:draw(g);g.pop()
  local font=g.getFont()
  g.setColor(1,1,1)
  local label=self.context.options.language=="en" and "Reach the green area!" or "Alcance a área verde!"
  g.printf(label.."  "..math.max(0,math.ceil(30-self.game.elapsed)).."s",8,8,w-16,"center")
  for _,r in ipairs(checkpointButtons(w,h)) do
    if self.context.services[r.action] then
      g.setColor(.08,.16,.23,.9);g.rectangle("fill",r.x,r.y,r.w,r.h,6,6)
      g.setColor(1,1,1)
      local en=self.context.options.language=="en"
      local text=r.action=="save" and (en and "Save" or "Salvar") or (en and "Load" or "Carregar")
      g.printf(text,r.x,r.y+(r.h-font:getHeight())/2,r.w,"center")
    end
  end
  if self.context.services.status then
    g.setColor(1,1,1);g.printf(self.context.services.status(),8,44,w-16,"center")
  end
  for _,r in ipairs(self.controls:rects(w,h)) do
    local held=self.actions:down(r.action)
    g.setColor(.08,.16,.23,held and .95 or .72)
    g.rectangle("fill",r.x,r.y,r.w,r.h,12,12)
    g.setColor(.85,.95,1,.9);g.rectangle("line",r.x,r.y,r.w,r.h,12,12)
    local text=r.action=="left" and "<" or r.action=="right" and ">" or (self.context.options.language=="en" and "Jump" or "Pular")
    g.printf(text,r.x,r.y+(r.h-font:getHeight())/2,r.w,"center")
  end
end
function Runtime:close() self.game:close() end
return Runtime
