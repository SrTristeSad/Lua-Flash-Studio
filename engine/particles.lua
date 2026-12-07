-- CPU particles with bounded allocation and injectable randomness.
local P={}
P.__index=P
local function n(v,d,lo,hi)
  if v==nil then return d end
  assert(type(v)=="number" and v>=lo and v<=hi,"invalid particle property")
  return v
end
function P.new(def,random)
  def=def or {}
  local self=setmetatable({particles={},pool={},allocated=0,random=random or math.random,carry=0,emitting=true,
    limit=math.floor(n(def.limit,512,1,8192)),rate=n(def.rate,30,0,8192),
    life=n(def.life,1,.001,120),lifeVariance=n(def.lifeVariance,0,0,120),
    speed=n(def.speed,80,0,10000),angle=n(def.angle,math.pi/2,-100,100),
    spread=n(def.spread,math.pi*2,0,math.pi*2),
    gx=n(def.gravityX,0,-10000,10000),gy=n(def.gravityY,0,-10000,10000),
    x=0,y=0,areaX=n(def.areaX,0,0,100000),areaY=n(def.areaY,0,0,100000),
    size=n(def.size,3,.1,512),endSize=n(def.endSize,1,0,512),color=def.color or {1,1,1,1}},P)
  return self
end
function P:burst(count)
  assert(type(count)=="number" and count>=0 and count%1==0)
  local r=self.random
  for i=1,math.min(count,self.limit-#self.particles) do
    local a=self.angle+(r()-.5)*self.spread
    local life=math.max(.001,self.life+(r()*2-1)*self.lifeVariance)
    local p=table.remove(self.pool)
    if not p then p={};self.allocated=self.allocated+1 end
    p.x=self.x+(r()-.5)*self.areaX;p.y=self.y+(r()-.5)*self.areaY
    p.vx=math.cos(a)*self.speed;p.vy=math.sin(a)*self.speed;p.age=0;p.life=life
    self.particles[#self.particles+1]=p
  end
end
function P:update(dt)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  local list=self.particles
  for i=#list,1,-1 do
    local p=list[i];p.age=p.age+dt
    if p.age>=p.life then list[i]=list[#list];list[#list]=nil;self.pool[#self.pool+1]=p
    else
      p.x=p.x+p.vx*dt+self.gx*dt*dt/2;p.y=p.y+p.vy*dt+self.gy*dt*dt/2
      p.vx=p.vx+self.gx*dt;p.vy=p.vy+self.gy*dt
    end
  end
  if self.emitting then
    local total=self.carry+math.min(dt,1)*self.rate
    local count=math.floor(total);self.carry=total-count
    self:burst(count)
  end
end
function P:stats() return {active=#self.particles,pooled=#self.pool,allocated=self.allocated,limit=self.limit} end
function P:clear()
  for _,p in ipairs(self.particles) do self.pool[#self.pool+1]=p end
  self.particles={};self.carry=0
end
function P:draw(g,image)
  g.push("all")
  local ok,err=pcall(function()
  local c=self.color
  local iw,ih
  if image then iw,ih=image:getWidth(),image:getHeight();assert(iw>0 and ih>0,"invalid particle image") end
  for _,p in ipairs(self.particles) do
    local t=p.age/p.life
    local size=self.size+(self.endSize-self.size)*t
    g.setColor(c[1],c[2],c[3],(c[4] or 1)*(1-t))
    if image then
      g.draw(image,p.x,p.y,0,size/iw,size/ih,iw/2,ih/2)
    else g.circle("fill",p.x,p.y,size/2) end
  end
  end)
  g.pop()
  if not ok then error(err,0) end
end
function P.weather(kind,w,h)
  assert(kind=="rain" or kind=="snow")
  local snow=kind=="snow"
  local p=P.new({limit=1024,rate=snow and 55 or 180,life=h/(snow and 65 or 420)+.2,
    angle=math.pi/2,spread=snow and .35 or .08,speed=snow and 65 or 420,areaX=w+100,
    size=snow and 4 or 2,endSize=snow and 4 or 2,color=snow and {1,1,1,.9} or {.65,.82,1,.65}})
  p.x=w/2;p.y=-10
  return p
end
return P
