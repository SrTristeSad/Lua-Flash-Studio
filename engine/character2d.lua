-- Simple platform character controller on top of the Box2D world.
local Character={}
Character.__index=Character
function Character.new(physics,id,options)
  options=options or {}
  local e=assert(physics.bodies[id],"missing character body")
  assert(e.kind=="dynamic","character requires dynamic body")
  return setmetatable({physics=physics,id=id,speed=options.speed or 220,jumpSpeed=options.jumpSpeed or 420,jumpHeld=false},Character)
end
function Character:control(axis,jump)
  local e=assert(self.physics.bodies[self.id])
  local _,vy=e.body:getLinearVelocity()
  if jump and not self.jumpHeld and self.physics:grounded(self.id) then vy=-self.jumpSpeed end
  self.jumpHeld=not not jump
  axis=math.max(-1,math.min(1,axis))
  self.physics:velocity(self.id,axis*self.speed,vy)
end
return Character
