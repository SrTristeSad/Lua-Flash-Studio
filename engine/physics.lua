-- Optional per-scene Box2D simulation. Coordinates are pixels; angles are radians.
local Physics={}
Physics.__index=Physics
local function num(v,default,min,max)
  if v==nil then return default end
  assert(type(v)=="number" and v==v and v>=min and v<=max,"invalid physics property")
  return v
end
function Physics.new(scene,backend,options)
  assert(not scene.physics,"scene already has physics")
  options=options or {}
  local gx=num(options.gravityX,0,-100000,100000)
  local gy=num(options.gravityY,980,-100000,100000)
  local step=num(options.step,1/60,1/240,1/15)
  local maxSteps=num(options.maxSteps,8,1,32);assert(maxSteps%1==0)
  local self=setmetatable({scene=scene,p=backend,world=backend.newWorld(gx,gy,true),
    bodies={},joints={},queue={},acc=0,step=step,maxSteps=maxSteps,lastSteps=0,droppedTime=0,closed=false,updating=false},Physics)
  local function enqueue(kind,a,b)
    -- Do not raise through the native Box2D callback.
    if #self.queue>=8192 then self.queueOverflow=true;return end
    self.queue[#self.queue+1]={kind=kind,a=a:getUserData(),b=b:getUserData()}
  end
  self.world:setCallbacks(function(a,b) enqueue("collision.begin",a,b) end,
    function(a,b) enqueue("collision.end",a,b) end)
  scene.physics=self
  return self
end
function Physics:add(id,def)
  assert(not self.closed and not self.updating and not self.bodies[id],"invalid body creation")
  local object=assert(self.scene.objects[id],"unknown object")
  local t=object.components.transform
  assert(not object.parent and t.scaleX==1 and t.scaleY==1,"physics requires an unscaled root object")
  def=def or {}
  local kind=def.kind or "dynamic"
  assert(kind=="dynamic" or kind=="static" or kind=="kinematic","invalid body type")
  local shape
  if def.shape=="circle" then
    shape=self.p.newCircleShape(num(def.radius,16,.1,10000))
  elseif def.shape==nil or def.shape=="box" then
    shape=self.p.newRectangleShape(num(def.width,32,.1,10000),num(def.height,32,.1,10000))
  elseif def.shape=="polygon" then
    local v=def.vertices
    assert(type(v)=="table" and #v>=6 and #v<=16 and #v%2==0,"polygon requires 3-8 vertices")
    for i=1,#v do num(v[i],nil,-10000,10000);assert(v[i]~=nil) end
    -- All other vertices must lie strictly on the same side of each edge.
    local sign
    for i=1,#v,2 do
      local j=i+2;if j>#v then j=1 end
      local dx,dy=v[j]-v[i],v[j+1]-v[i+1]
      for k=1,#v,2 do
        if k~=i and k~=j then
          local cross=dx*(v[k+1]-v[i+1])-dy*(v[k]-v[i])
          assert(math.abs(cross)>1e-6,"degenerate polygon")
          local dir=cross>0
          if sign==nil then sign=dir else assert(sign==dir,"polygon must be strictly convex") end
        end
      end
    end
    shape=self.p.newPolygonShape((table.unpack or unpack)(v))
  else error("unsupported collider shape") end
  local density=num(def.density,1,.001,1000)
  local friction=num(def.friction,.3,0,10)
  local bounce=num(def.restitution,0,0,1)
  local gravity=num(def.gravityScale,1,-10,10)
  local body=self.p.newBody(self.world,t.x,t.y,kind)
  local ok,fixture=pcall(function()
    body:setAngle(t.rotation)
    body:setFixedRotation(def.fixedRotation==true)
    body:setGravityScale(gravity)
    if def.linearDamping~=nil then body:setLinearDamping(num(def.linearDamping,0,0,100)) end
    if def.angularDamping~=nil then body:setAngularDamping(num(def.angularDamping,0,0,100)) end
    body:setBullet(def.bullet==true)
    local f=self.p.newFixture(body,shape,density)
    f:setFriction(friction);f:setRestitution(bounce)
    f:setSensor(def.sensor==true);f:setUserData(id)
    if def.categories then
      for _,v in ipairs(def.categories) do assert(type(v)=="number" and v%1==0 and v>=1 and v<=16,"invalid category") end
      assert(#def.categories>0 and #def.categories<=16)
      f:setCategory((table.unpack or unpack)(def.categories))
    end
    if def.ignore then
      for _,v in ipairs(def.ignore) do assert(type(v)=="number" and v%1==0 and v>=1 and v<=16,"invalid mask") end
      assert(#def.ignore<=16)
      f:setMask((table.unpack or unpack)(def.ignore))
    end
    return f
  end)
  if not ok then body:destroy();error(fixture,0) end
  local entry={object=object,body=body,fixture=fixture,kind=kind}
  self.bodies[id]=entry
  return entry
end
function Physics:remove(id)
  assert(not self.updating,"cannot destroy during physics step")
  local e=self.bodies[id]
  if not e then return false end
  for name,j in pairs(self.joints) do
    if j.a==id or j.b==id then self:removeJoint(name) end
  end
  self.bodies[id]=nil;e.body:destroy()
  return true
end
function Physics:removeJoint(name)
  assert(not self.updating)
  local j=self.joints[name]
  if not j then return false end
  self.joints[name]=nil;j.joint:destroy()
  return true
end
function Physics:joint(name,a,b,def)
  assert(not self.closed and not self.updating and not self.joints[name] and a~=b)
  local A,B=assert(self.bodies[a]),assert(self.bodies[b])
  def=def or {}
  local ax,ay=A.body:getPosition()
  local bx,by=B.body:getPosition()
  local joint
  if def.kind=="revolute" then
    joint=self.p.newRevoluteJoint(A.body,B.body,def.x or ax,def.y or ay,def.collide==true)
  elseif def.kind=="distance" then
    joint=self.p.newDistanceJoint(A.body,B.body,ax,ay,bx,by,def.collide==true)
  else error("unsupported joint type") end
  self.joints[name]={a=a,b=b,joint=joint}
  return joint
end
function Physics:velocity(id,x,y)
  assert(not self.updating)
  local e=assert(self.bodies[id]);e.body:setLinearVelocity(x,y)
end
function Physics:impulse(id,x,y)
  assert(not self.updating)
  local e=assert(self.bodies[id]);e.body:applyLinearImpulse(x,y)
end
function Physics:force(id,x,y)
  assert(not self.updating)
  local e=assert(self.bodies[id])
  -- Forces are accumulated for the next fixed step, including at high render FPS.
  e.fx=(e.fx or 0)+num(x,0,-1e9,1e9);e.fy=(e.fy or 0)+num(y,0,-1e9,1e9)
end
function Physics:teleport(id,x,y,angle)
  assert(not self.updating)
  local e=assert(self.bodies[id])
  e.body:setPosition(x,y)
  if angle then e.body:setAngle(angle) end
  local t=e.object.components.transform
  t.x,t.y=e.body:getPosition();t.rotation=e.body:getAngle()
end
function Physics:grounded(id)
  local e=assert(self.bodies[id])
  for _,c in ipairs(e.body:getContacts()) do
    if c:isTouching() then
      local a,b=c:getFixtures()
      if not a:isSensor() and not b:isSensor() then
        local _,ny=c:getNormal()
        if b==e.fixture then ny=-ny end
        if ny>.5 then return true end
      end
    end
  end
  return false
end
function Physics:raycast(x1,y1,x2,y2,options)
  assert(not self.closed and not self.updating)
  assert(x1~=x2 or y1~=y2,"zero-length ray")
  options=options or {}
  local best
  self.world:rayCast(x1,y1,x2,y2,function(f,x,y,nx,ny,fraction)
    local id=f:getUserData()
    if id~=options.ignore and (options.sensors or not f:isSensor()) and self.bodies[id] then
      if not best or fraction<best.fraction then best={id=id,x=x,y=y,nx=nx,ny=ny,fraction=fraction} end
    end
    return 1
  end)
  return best
end
-- Broad-phase overlap candidates, not exact shape intersections.
function Physics:queryAABB(x1,y1,x2,y2,options)
  assert(not self.closed and not self.updating)
  assert(x1<x2 and y1<y2,"invalid query bounds")
  for _,v in ipairs({x1,y1,x2,y2}) do num(v,nil,-1e7,1e7) end
  options=options or {};local seen,ids={},{}
  self.world:queryBoundingBox(x1,y1,x2,y2,function(f)
    local id=f:getUserData()
    if id and self.bodies[id] and not seen[id] and id~=options.ignore and (options.sensors or not f:isSensor()) then
      seen[id]=true;ids[#ids+1]=id
    end
    return true
  end)
  table.sort(ids);return ids
end
function Physics:stats()
  local bodies,joints=0,0
  for _ in pairs(self.bodies) do bodies=bodies+1 end
  for _ in pairs(self.joints) do joints=joints+1 end
  return {bodies=bodies,joints=joints,lastSteps=self.lastSteps,droppedTime=self.droppedTime}
end
function Physics:update(dt)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  assert(not self.closed and not self.updating)
  for id,e in pairs(self.bodies) do
    if self.scene.objects[id]~=e.object then self:remove(id)
    else
      local t=e.object.components.transform
      assert(not e.object.parent and t.scaleX==1 and t.scaleY==1,"physics object transform incompatible")
      local enabled=self.scene:isEnabled(e.object)
      if e.body:isActive()~=enabled then e.body:setActive(enabled) end
    end
  end
  local total=self.acc+dt
  self.acc=math.min(total,self.step*self.maxSteps)
  self.droppedTime=self.droppedTime+math.max(0,total-self.acc)
  self.updating=true
  local ok,err=pcall(function()
    local steps=0
    while self.acc+1e-10>=self.step and steps<self.maxSteps do
      for _,e in pairs(self.bodies) do
        if e.fx or e.fy then e.body:applyForce(e.fx or 0,e.fy or 0);e.fx=nil;e.fy=nil end
      end
      self.world:update(self.step)
      self.acc=math.max(0,self.acc-self.step);steps=steps+1
    end
    self.lastSteps=steps
    for _,e in pairs(self.bodies) do
      local t=e.object.components.transform
      t.x,t.y=e.body:getPosition();t.rotation=e.body:getAngle()
    end
  end)
  self.updating=false
  if not ok then self.queue={};self.queueOverflow=nil;error(err,0) end
  if self.queueOverflow then self.queue={};self.queueOverflow=nil;error("physics contact event budget exceeded",0) end
  local events=self.queue;self.queue={}
  for _,v in ipairs(events) do
    if self.closed then break end
    if v.a and v.b and self.bodies[v.a] and self.bodies[v.b] then
      self.scene.events:emit(v.kind,v.a,v.b)
    end
  end
end
function Physics:close()
  assert(not self.updating)
  if self.closed then return end
  self.closed=true
  self.world:destroy();self.bodies={};self.joints={};self.queue={}
  if self.scene.physics==self then self.scene.physics=nil end
end
return Physics
