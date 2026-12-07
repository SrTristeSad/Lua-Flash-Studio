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
  local self=setmetatable({scene=scene,p=backend,world=backend.newWorld(gx,gy,true),
    bodies={},joints={},queue={},acc=0,step=1/60,maxSteps=8,closed=false,updating=false},Physics)
  self.world:setCallbacks(function(a,b)
    self.queue[#self.queue+1]={kind="collision.begin",a=a:getUserData(),b=b:getUserData()}
  end,function(a,b)
    self.queue[#self.queue+1]={kind="collision.end",a=a:getUserData(),b=b:getUserData()}
  end)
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
    body:setBullet(def.bullet==true)
    local f=self.p.newFixture(body,shape,density)
    f:setFriction(friction);f:setRestitution(bounce)
    f:setSensor(def.sensor==true);f:setUserData(id)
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
function Physics:update(dt)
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
  self.acc=math.min(self.acc+dt,self.step*self.maxSteps)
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
    for _,e in pairs(self.bodies) do
      local t=e.object.components.transform
      t.x,t.y=e.body:getPosition();t.rotation=e.body:getAngle()
    end
  end)
  self.updating=false
  if not ok then self.queue={};error(err,0) end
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
