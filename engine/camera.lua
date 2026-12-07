local Camera={}
Camera.__index=Camera
function Camera.new(width,height)
  assert(width>0 and height>0)
  return setmetatable({width=width,height=height,x=width/2,y=height/2,zoom=1,rotation=0},Camera)
end
function Camera:viewport(w,h)
  assert(w>0 and h>0 and self.zoom>0)
  local scale=math.min(w/self.width,h/self.height)
  return (w-self.width*scale)/2,(h-self.height*scale)/2,scale
end
function Camera:toScreen(x,y,w,h)
  local ox,oy,s=self:viewport(w,h)
  local dx,dy=x-self.x,y-self.y
  local c,k=math.cos(self.rotation),math.sin(self.rotation)
  return ox+self.width*s/2+(c*dx+k*dy)*s*self.zoom,
    oy+self.height*s/2+(-k*dx+c*dy)*s*self.zoom
end
function Camera:toWorld(x,y,w,h)
  local ox,oy,s=self:viewport(w,h)
  if x<ox or y<oy or x>ox+self.width*s or y>oy+self.height*s then return nil end
  local dx,dy=(x-ox-self.width*s/2)/(s*self.zoom),(y-oy-self.height*s/2)/(s*self.zoom)
  local c,k=math.cos(self.rotation),math.sin(self.rotation)
  return self.x+c*dx-k*dy,self.y+k*dx+c*dy
end
function Camera:apply(g,w,h)
  local ox,oy,s=self:viewport(w,h)
  g.translate(ox+self.width*s/2,oy+self.height*s/2)
  g.scale(s*self.zoom)
  g.rotate(-self.rotation)
  g.translate(-self.x,-self.y)
end
-- Exponential smoothing, with optional world bounds (axis-aligned camera).
function Camera:follow(x,y,dt,bounds,smoothing)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  smoothing=smoothing or 0
  assert(smoothing>=0 and smoothing<math.huge)
  local factor=smoothing==0 and 1 or 1-math.exp(-smoothing*dt)
  self.x=self.x+(x-self.x)*factor;self.y=self.y+(y-self.y)*factor
  if bounds then
    assert(bounds.right>=bounds.left and bounds.bottom>=bounds.top)
    local c,s=math.abs(math.cos(self.rotation)),math.abs(math.sin(self.rotation))
    local hw=(c*self.width+s*self.height)/(2*self.zoom)
    local hh=(s*self.width+c*self.height)/(2*self.zoom)
    local function clamp(v,lo,hi,half)
      if hi-lo<half*2 then return (lo+hi)/2 end
      return math.max(lo+half,math.min(hi-half,v))
    end
    self.x=clamp(self.x,bounds.left,bounds.right,hw)
    self.y=clamp(self.y,bounds.top,bounds.bottom,hh)
  end
end
return Camera
