-- Rigid 2D bone hierarchy. All distances are in rig pixels, rotations in radians.
-- Parent must precede child; pose values are absolute LOCAL values, not deltas.
local T=require("engine.transform")
local Skeleton={}
Skeleton.__index=Skeleton
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function number(v,default)
  if v==nil then return default end
  assert(finite(v) and math.abs(v)<=1e7,"invalid bone property")
  return v
end
local function atan2(y,x)
  if x>0 then return math.atan(y/x) end
  if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
  if y>0 then return math.pi/2 elseif y<0 then return -math.pi/2 end
  return 0
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function copy(p) return {x=p.x,y=p.y,rotation=p.rotation} end
function Skeleton.new(defs)
  assert(type(defs)=="table" and #defs>=1 and #defs<=256,"invalid bone count")
  local self=setmetatable({bones={},byName={},pose={},world={},bind={}},Skeleton)
  for i,d in ipairs(defs) do
    assert(type(d)=="table" and type(d.id)=="string" and d.id~="" and not self.byName[d.id],"invalid bone id")
    local parent=d.parent and assert(self.byName[d.parent],"parent must precede child") or nil
    local rest={x=number(d.x,0),y=number(d.y,0),rotation=number(d.rotation,0)}
    local length=number(d.length,0);assert(length>=0,"negative bone length")
    assert(d.scaleX==nil and d.scaleY==nil,"bone scaling is not supported")
    self.bones[i]={id=d.id,parent=parent,length=length,rest=rest}
    self.byName[d.id]=i;self.pose[i]=copy(rest)
  end
  self:solve()
  for i,m in ipairs(self.world) do self.bind[i]=m end
  return self
end
function Skeleton:index(id) return assert(self.byName[id],"unknown bone: "..tostring(id)) end
function Skeleton:solve()
  for i,b in ipairs(self.bones) do
    local localM=T.localMatrix(self.pose[i])
    self.world[i]=b.parent and T.compose(self.world[b.parent],localM) or localM
  end
  return self
end
function Skeleton:reset()
  for i,b in ipairs(self.bones) do self.pose[i]=copy(b.rest) end
  return self:solve()
end
function Skeleton:set(id,p)
  local i=self:index(id);local old=self.pose[i]
  assert(type(p)=="table" and p.scaleX==nil and p.scaleY==nil,"invalid bone pose")
  self.pose[i]={x=number(p.x,old.x),y=number(p.y,old.y),rotation=number(p.rotation,old.rotation)}
  return self
end
function Skeleton:get(id) return copy(self.pose[self:index(id)]) end
function Skeleton:point(id,x,y)
  return T.point(self.world[self:index(id)],x or 0,y or 0)
end
function Skeleton:tip(id)
  local i=self:index(id)
  return T.point(self.world[i],self.bones[i].length,0)
end
-- Analytic two-link IK. Target is in rig space. The direct child must sit at
-- the parent's tip; no stretching. bend=1 or -1 chooses the elbow solution.
-- Return actual end position and whether the requested target was reachable.
function Skeleton:ik2(root,child,tx,ty,bend)
  assert(finite(tx) and finite(ty) and math.abs(tx)<=1e7 and math.abs(ty)<=1e7,"invalid IK target")
  bend=bend or 1;assert(bend==1 or bend==-1,"invalid bend")
  local a,b=self:index(root),self:index(child)
  local A,B=self.bones[a],self.bones[b]
  assert(B.parent==a and A.length>0 and B.length>0,"IK requires two connected nonzero bones")
  local p,q=self.pose[a],self.pose[b]
  local l1,l2=A.length,B.length
  assert(math.abs(q.x-l1)<1e-7 and math.abs(q.y)<1e-7,"IK child must be at parent tip")
  self:solve()
  if A.parent then tx,ty=T.inverse(self.world[A.parent],tx,ty) end
  local dx,dy=tx-p.x,ty-p.y
  local d=math.sqrt(dx*dx+dy*dy)
  local reach=d>=math.abs(l1-l2)-1e-7 and d<=l1+l2+1e-7
  local distance=clamp(d,math.abs(l1-l2),l1+l2)
  local angle=d>1e-9 and atan2(dy,dx) or p.rotation
  local elbow=bend*math.acos(clamp((distance*distance-l1*l1-l2*l2)/(2*l1*l2),-1,1))
  local ex,ey=l1+l2*math.cos(elbow),l2*math.sin(elbow)
  local offset=(math.abs(ex)+math.abs(ey)<1e-9) and 0 or atan2(ey,ex)
  p.rotation=angle-offset;q.rotation=elbow
  self:solve()
  local x,y=self:tip(child)
  return x,y,reach
end
return Skeleton
