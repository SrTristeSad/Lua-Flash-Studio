local Physics=require("engine.physics")
local Character=require("engine.character2d")
local Tilemap=require("engine.tilemap")
local Camera=require("engine.camera")
local Game={}
Game.__index=Game
function Game.new(scene,backend)
  if scene.physics then scene.physics:close() end
  while #scene.order>0 do scene:remove(scene.order[#scene.order]) end
  local self=setmetatable({scene=scene,rects={},won=false,elapsed=0,camera=Camera.new(640,360)},Game)
  self.physics=Physics.new(scene,backend,{gravityY=900})
  local map=Tilemap.new(40,12,32);self.map=map
  map:addLayer("distant",{parallax=.35})
  map:addLayer("terrain",{solid=true})
  for x=1,40 do map:set("terrain",x,11,1);map:set("terrain",x,12,1) end
  for x=5,40,6 do for y=4,10 do map:set("distant",x,y,2) end end
  for x=10,12 do map:set("terrain",x,10,1) end
  for x=21,23 do map:set("terrain",x,10,1) end
  for x=31,33 do map:set("terrain",x,10,1) end
  map:buildPhysics("terrain",scene,self.physics,"tile")
  local function add(id,x,y,w,h,kind,sensor)
    local o=scene:add(id);o.components.transform.x=x;o.components.transform.y=y
    self.physics:add(id,{kind=kind,width=w,height=h,sensor=sensor,fixedRotation=true,friction=0})
    self.rects[#self.rects+1]={id=id,w=w,h=h}
  end
  add("left",-10,180,20,360,"static")
  add("right",1290,180,20,360,"static")
  add("goal",1200,230,36,180,"static",true)
  add("hero",70,285,30,44,"dynamic")
  self.controller=Character.new(self.physics,"hero",{speed=220,jumpSpeed=420})
  self.off=scene.events:on("collision.begin",function(a,b)
    if (a=="hero" and b=="goal") or (a=="goal" and b=="hero") then self.won=true end
  end)
  return self
end
function Game:control(axis,jump) self.controller:control(axis,jump) end
function Game:result(dt)
  self.elapsed=self.elapsed+dt
  local t=self.scene.objects.hero.components.transform
  self.camera:follow(t.x,t.y,dt,{left=0,top=0,right=1280,bottom=384},8)
  if self.won then return true end
  if self.elapsed>=30 then return false end
end
function Game:close() self.off();self.physics:close() end
function Game:draw(g,w,h)
  local height=h*.70
  local ox,oy,scale=self.camera:viewport(w,height)
  g.push("all")
  g.setScissor(ox,oy,640*scale,360*scale)
  g.setColor(.16,.25,.34);g.rectangle("fill",ox,oy,640*scale,360*scale)
  self.camera:apply(g,w,height)
  self.map:draw(g,self.camera,function(id,x,y,size)
    if id==2 then g.setColor(.22,.34,.43)
    else g.setColor(.35,.48,.42) end
    g.rectangle("fill",x,y,size,size)
    if id==1 then g.setColor(.29,.40,.35);g.rectangle("line",x+.5,y+.5,size-1,size-1) end
  end)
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
