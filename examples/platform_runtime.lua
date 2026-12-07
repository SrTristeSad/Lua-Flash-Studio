-- Adapter of the platform game to the independent host; all UI/input belongs here.
local Game=require("examples.platform_game")
local Controls=require("engine.virtual_controls")
local P=require("engine.particles")
local Runtime={}
Runtime.__index=Runtime
function Runtime.new(context)
  local scene=context.core:scene("level")
  context.core:load("level")
  local self=setmetatable({context=context,keys={},game=Game.new(scene,context.services.physics),
    controls=Controls.new({{action="left",x=.035,y=.80,w=.16,h=.16},{action="right",x=.21,y=.80,w=.16,h=.16},{action="jump",x=.79,y=.80,w=.18,h=.16}})},Runtime)
  self.weather=P.weather("snow",640,360)
  return self
end
function Runtime:update(dt)
  local axis=(self.keys.right or self.keys.d) and 1 or 0
  if self.keys.left or self.keys.a then axis=axis-1 end
  axis=axis+(self.controls:down("right") and 1 or 0)-(self.controls:down("left") and 1 or 0)
  self.game:control(axis,self.keys.space or self.keys.up or self.controls:down("jump"))
  self.context.core:update(dt);self.weather:update(dt)
  local result=self.game:result(dt)
  if result~=nil then self.context.finish(result) end
end
function Runtime:keypressed(key) self.keys[key]=true end
function Runtime:keyreleased(key) self.keys[key]=nil end
function Runtime:pointer(source,id,phase,x,y,w,h)
  self.controls:pointer(source,id,phase,x,y,w,h)
end
function Runtime:focus(focused)
  if not focused then self.keys={};self.controls:reset() end
end
function Runtime:draw(g,w,h)
  g.clear(.08,.14,.20)
  self.game:draw(g,w,h)
  g.push("all");g.scale(w/640,h/360);self.weather:draw(g);g.pop()
  local font=g.getFont()
  g.setColor(1,1,1)
  local label=self.context.options.language=="en" and "Reach the green area!" or "Alcance a área verde!"
  g.printf(label.."  "..math.max(0,math.ceil(30-self.game.elapsed)).."s",8,8,w-16,"center")
  for _,r in ipairs(self.controls:rects(w,h)) do
    local held=self.controls:down(r.action)
    g.setColor(.08,.16,.23,held and .95 or .72)
    g.rectangle("fill",r.x,r.y,r.w,r.h,12,12)
    g.setColor(.85,.95,1,.9);g.rectangle("line",r.x,r.y,r.w,r.h,12,12)
    local text=r.action=="left" and "<" or r.action=="right" and ">" or (self.context.options.language=="en" and "Jump" or "Pular")
    g.printf(text,r.x,r.y+(r.h-font:getHeight())/2,r.w,"center")
  end
end
function Runtime:close() self.game:close() end
return Runtime
