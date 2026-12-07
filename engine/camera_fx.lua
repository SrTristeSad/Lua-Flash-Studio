-- Screen shake does not mutate the gameplay camera or its coordinate conversion.
local FX={}
FX.__index=FX
function FX.new(random)
  return setmetatable({random=random or math.random,remaining=0,duration=0,strength=0,x=0,y=0},FX)
end
function FX:shake(strength,duration)
  assert(type(strength)=="number" and strength>=0 and strength<=1000)
  assert(type(duration)=="number" and duration>0 and duration<=60)
  self.strength=strength;self.duration=duration;self.remaining=duration
end
function FX:update(dt)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  self.remaining=math.max(0,self.remaining-dt)
  if self.remaining==0 then self.x,self.y=0,0;return end
  local a=self.strength*self.remaining/self.duration
  self.x=(self.random()*2-1)*a;self.y=(self.random()*2-1)*a
end
function FX:apply(g) g.translate(self.x,self.y) end
return FX
