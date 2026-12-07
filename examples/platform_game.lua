local Physics=require("engine.physics")
local Character=require("engine.character2d")
local Game={}
Game.__index=Game
function Game.new(scene,backend)
  if scene.physics then scene.physics:close() end
  while #scene.order>0 do scene:remove(scene.order[#scene.order]) end
  local self=setmetatable({scene=scene,rects={},won=false,elapsed=0},Game)
  self.physics=Physics.new(scene,backend,{gravityY=900})
  local function add(id,x,y,w,h,kind,sensor)
    local o=scene:add(id);o.components.transform.x=x;o.components.transform.y=y
    self.physics:add(id,{kind=kind,width=w,height=h,sensor=sensor,fixedRotation=true,friction=0})
    self.rects[#self.rects+1]={id=id,w=w,h=h}
  end
  add("floor",320,340,640,40,"static")
  add("left",-10,180,20,360,"static")
  add("right",650,180,20,360,"static")
  add("step",320,275,100,18,"static")
  add("goal",550,230,36,180,"static",true)
  add("hero",70,285,30,44,"dynamic")
  self.controller=Character.new(self.physics,"hero",{speed=200,jumpSpeed=420})
  self.off=scene.events:on("collision.begin",function(a,b)
    if (a=="hero" and b=="goal") or (a=="goal" and b=="hero") then self.won=true end
  end)
  return self
end
function Game:control(axis,jump) self.controller:control(axis,jump) end
function Game:result(dt)
  self.elapsed=self.elapsed+dt
  if self.won then return true end
  if self.elapsed>=30 then return false end
end
function Game:close()
  self.off();self.physics:close()
end
function Game:draw(g,w,h)
  local scale=math.min(w/640,h*.70/360)
  g.push("all");g.translate((w-640*scale)/2,8);g.scale(scale)
  g.setColor(.16,.25,.34);g.rectangle("fill",0,0,640,360)
  for _,r in ipairs(self.rects) do
    local t=self.scene.objects[r.id].components.transform
    if r.id=="hero" then g.setColor(.8,.65,1)
    elseif r.id=="goal" then g.setColor(.3,.9,.55,.65)
    else g.setColor(.35,.48,.42) end
    g.rectangle("fill",t.x-r.w/2,t.y-r.h/2,r.w,r.h)
  end
  g.pop()
end
return Game
