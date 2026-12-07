-- Finite orthogonal tilemap. IDs are one-based atlas frames; zero is empty.
local Tilemap={}
Tilemap.__index=Tilemap
local function integer(v,min,max)
  assert(type(v)=="number" and v%1==0 and v>=min and v<=max,"invalid tilemap integer")
  return v
end
function Tilemap.new(w,h,size)
  integer(w,1,1024);integer(h,1,1024);integer(size,1,512)
  assert(w*h<=262144,"map too large")
  return setmetatable({width=w,height=h,size=size,layers={},byName={}},Tilemap)
end
function Tilemap:addLayer(name,options)
  assert(type(name)=="string" and name~="" and not self.byName[name],"duplicate layer")
  options=options or {}
  local parallax=options.parallax or 1
  assert(type(parallax)=="number" and parallax>=0 and parallax<=4,"invalid parallax")
  local layer={name=name,cells={},visible=options.visible~=false,solid=options.solid==true,parallax=parallax}
  assert(not layer.solid or parallax==1,"solid layer cannot use parallax")
  self.layers[#self.layers+1]=layer;self.byName[name]=layer
  return layer
end
function Tilemap:_index(x,y)
  integer(x,1,self.width);integer(y,1,self.height)
  return (y-1)*self.width+x
end
function Tilemap:set(name,x,y,id)
  local l=assert(self.byName[name],"unknown layer")
  integer(id,0,65535)
  l.cells[self:_index(x,y)]=id~=0 and id or nil
end
function Tilemap:get(name,x,y)
  return assert(self.byName[name],"unknown layer").cells[self:_index(x,y)] or 0
end
function Tilemap:worldToCell(x,y)
  local cx,cy=math.floor(x/self.size)+1,math.floor(y/self.size)+1
  if cx<1 or cy<1 or cx>self.width or cy>self.height then return nil end
  return cx,cy
end
function Tilemap:colliders(name)
  local l=assert(self.byName[name],"unknown layer")
  assert(l.solid,"layer is not solid")
  local result={}
  for y=1,self.height do
    local x=1
    while x<=self.width do
      if self:get(name,x,y)==0 then x=x+1
      else
        local first=x
        repeat x=x+1 until x>self.width or self:get(name,x,y)==0
        local width=(x-first)*self.size
        result[#result+1]={x=(first-1)*self.size+width/2,y=(y-.5)*self.size,w=width,h=self.size}
      end
    end
  end
  return result
end
function Tilemap:buildPhysics(name,scene,physics,prefix)
  assert(physics.scene==scene,"physics belongs to another scene")
  local ids={}
  for i,r in ipairs(self:colliders(name)) do
    local id=prefix..":"..i
    assert(not scene.objects[id],"duplicate tile body")
    ids[i]=id
  end
  local made={}
  local ok,err=pcall(function()
    for i,r in ipairs(self:colliders(name)) do
      local id=ids[i]
      local o=scene:add(id);made[#made+1]=id
      o.components.transform.x=r.x;o.components.transform.y=r.y
      physics:add(id,{kind="static",width=r.w,height=r.h,friction=0})
    end
  end)
  if not ok then
    for _,id in ipairs(made) do physics:remove(id);scene:remove(id) end
    error(err,0)
  end
  return ids
end
-- Caller supplies a drawTile callback: (id, worldX, worldY, tileSize, layer).
-- Camera is already applied by caller; optional viewport culls offscreen cells.
function Tilemap:draw(g,camera,drawTile)
  local size=self.size
  local c,s=math.abs(math.cos(camera.rotation)),math.abs(math.sin(camera.rotation))
  local hw=(c*camera.width+s*camera.height)/(2*camera.zoom)
  local hh=(s*camera.width+c*camera.height)/(2*camera.zoom)
  for _,l in ipairs(self.layers) do
    if l.visible then
      local dx=(camera.x-camera.width/2)*(1-l.parallax)
      local dy=(camera.y-camera.height/2)*(1-l.parallax)
      local x1=math.max(1,math.floor((camera.x-hw-dx)/size)+1)
      local x2=math.min(self.width,math.floor((camera.x+hw-dx)/size)+1)
      local y1=math.max(1,math.floor((camera.y-hh-dy)/size)+1)
      local y2=math.min(self.height,math.floor((camera.y+hh-dy)/size)+1)
      for y=y1,y2 do for x=x1,x2 do
        local id=l.cells[(y-1)*self.width+x]
        if id then drawTile(id,(x-1)*size+dx,(y-1)*size+dy,size,l,g) end
      end end
    end
  end
end
function Tilemap:drawAtlas(g,camera,atlas)
  self:draw(g,camera,function(id,x,y,size)
    g.draw(atlas.image,assert(atlas.frames[id],"missing tile frame"),x,y,0,size/atlas.width,size/atlas.height)
  end)
end
return Tilemap
