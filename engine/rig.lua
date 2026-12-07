-- Optional Scene component. Attachments are drawn in insertion order.
local Rig={}
Rig.__index=Rig
function Rig.new(skeleton,options)
  options=options or {}
  return setmetatable({skeleton=skeleton,parts={},layer=options.layer or 0,z=options.z or 0,
    color=options.color or {1,1,1,1},visible=options.visible~=false},Rig)
end
function Rig:addImage(bone,image,options)
  options=options or {}
  local i=self.skeleton:index(bone)
  self.parts[#self.parts+1]={bone=i,image=image,x=options.x or 0,y=options.y or 0,
    rotation=options.rotation or 0,sx=options.scaleX or 1,sy=options.scaleY or 1,
    ox=options.originX or 0,oy=options.originY or 0}
end
function Rig:addMesh(skin)
  assert(skin.skeleton==self.skeleton,"mesh belongs to another skeleton")
  assert(skin.mesh,"build mesh before adding")
  self.parts[#self.parts+1]={skin=skin}
end
function Rig:draw(g)
  self.skeleton:solve()
  for _,p in ipairs(self.parts) do
    if p.skin then p.skin:draw(g)
    else
      local m=self.skeleton.world[p.bone]
      -- Compose the rigid bone transform without matrix decomposition.
      local x=m.a*p.x+m.c*p.y+m.tx
      local y=m.b*p.x+m.d*p.y+m.ty
      local rotation=0
      local i=p.bone
      while i do rotation=rotation+self.skeleton.pose[i].rotation;i=self.skeleton.bones[i].parent end
      g.draw(p.image,x,y,rotation+p.rotation,p.sx,p.sy,p.ox,p.oy)
    end
  end
end
-- Mesh ownership remains with the caller; use Skin:release when no longer needed.
return Rig
