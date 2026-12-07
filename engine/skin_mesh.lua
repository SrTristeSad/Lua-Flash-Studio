-- CPU linear blend skinning. Rest vertices are in rig-space coordinates.
-- The LÖVE mesh is optional; deformation also works in pure Lua.
local T=require("engine.transform")
local Skin={}
Skin.__index=Skin
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<=1e7 end
function Skin.new(skeleton,vertices,triangles)
  assert(type(vertices)=="table" and #vertices>=3 and #vertices<=16384,"invalid mesh vertex count")
  assert(type(triangles)=="table" and #triangles>=3 and #triangles%3==0 and #triangles<=98304,"invalid triangle indices")
  local self=setmetatable({skeleton=skeleton,vertices={},indices={},deformed={}},Skin)
  for i,v in ipairs(vertices) do
    assert(type(v)=="table" and finite(v.x) and finite(v.y) and finite(v.u) and finite(v.v),"invalid vertex")
    assert(type(v.weights)=="table" and #v.weights>=1 and #v.weights<=4,"1-4 weights per vertex required")
    local weights,seen,sum={},{},0
    for _,w in ipairs(v.weights) do
      local bone=skeleton:index(w.bone)
      assert(not seen[bone] and finite(w.weight) and w.weight>0,"invalid weight")
      seen[bone]=true;sum=sum+w.weight
      local x,y=T.inverse(skeleton.bind[bone],v.x,v.y)
      weights[#weights+1]={bone=bone,weight=w.weight,x=x,y=y}
    end
    for _,w in ipairs(weights) do w.weight=w.weight/sum end
    self.vertices[i]={u=v.u,v=v.v,weights=weights}
  end
  for i,index in ipairs(triangles) do
    assert(type(index)=="number" and index%1==0 and index>=1 and index<=#vertices,"invalid triangle index")
    self.indices[i]=index
  end
  self:deform()
  return self
end
function Skin:deform()
  self.skeleton:solve()
  for i,v in ipairs(self.vertices) do
    local x,y=0,0
    for _,w in ipairs(v.weights) do
      local px,py=T.point(self.skeleton.world[w.bone],w.x,w.y)
      x=x+px*w.weight;y=y+py*w.weight
    end
    local out=self.deformed[i] or {};self.deformed[i]=out
    out[1],out[2],out[3],out[4]=x,y,v.u,v.v
    out[5],out[6],out[7],out[8]=1,1,1,1
  end
  return self.deformed
end
function Skin:build(g,image)
  assert(not self.mesh,"mesh already built")
  local mesh=g.newMesh(self:deform(),"triangles","dynamic")
  local ok,err=pcall(function()
    mesh:setVertexMap(self.indices)
    if image then mesh:setTexture(image) end
  end)
  if not ok then mesh:release();error(err,0) end
  self.mesh=mesh
  return mesh
end
function Skin:draw(g)
  local mesh=assert(self.mesh,"build mesh before draw")
  mesh:setVertices(self:deform())
  g.draw(mesh)
end
function Skin:release()
  if self.mesh then self.mesh:release();self.mesh=nil end
end
return Skin
