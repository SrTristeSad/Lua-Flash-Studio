-- Screen-space light map, independent occlusion per light.
local Light={}
Light.__index=Light
local radial=[[
extern vec2 center;
extern number radius;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  number d=clamp(length(screen-center)/radius,0.0,1.0);
  return vec4(color.rgb*(1.0-d)*(1.0-d),1.0);
}
]]
local function num(v,a,b)
  assert(type(v)=="number" and v>=a and v<=b,"invalid light value");return v
end
local function rgb(c)
  assert(type(c)=="table" and #c>=3,"invalid color")
  for i=1,3 do num(c[i],0,1) end
end
local function validate(l)
  num(l.x,-1e6,1e6);num(l.y,-1e6,1e6);num(l.radius,.01,1e6);num(l.intensity or 1,0,1)
  rgb(l.color or {1,1,1})
  assert(#(l.shadows or {})<=128 and #(l.segments or {})<=128,"occluder limit")
end
-- Project a segment away from a point light. Degenerate segments are ignored.
function Light.shadowSegment(x,y,r,ax,ay,bx,by)
  num(x,-1e6,1e6);num(y,-1e6,1e6);num(ax,-1e6,1e6);num(ay,-1e6,1e6);num(bx,-1e6,1e6);num(by,-1e6,1e6);num(r,.01,1e6)
  local ux,uy,vx,vy=ax-x,ay-y,bx-x,by-y
  local a,b=math.sqrt(ux*ux+uy*uy),math.sqrt(vx*vx+vy*vy)
  if a<1e-6 or b<1e-6 or math.abs(ux*vy-uy*vx)<1e-6 then return nil end
  local d=math.max(a,b,r)*4
  return {ax,ay,bx,by,x+vx/b*d,y+vy/b*d,x+ux/a*d,y+uy/a*d}
end
function Light.new(g)
  return setmetatable({g=g,ambient={.35,.35,.4},lights={},shader=g.newShader(radial)},Light)
end
function Light:add(def)
  validate(def);assert(#self.lights<128,"light limit")
  self.lights[#self.lights+1]=def;return def
end
function Light:clear() self.lights={} end
-- Drop internal references, not external canvases returned by build().
function Light:resetCanvases() self.canvas=nil;self.scratch=nil;self.w=nil;self.h=nil end
function Light:resize(w,h)
  assert(w%1==0 and h%1==0 and w>=1 and h>=1 and w*h<=16777216,"canvas limit")
  if w==self.w and h==self.h then return end
  self.canvas=self.g.newCanvas(w,h,{format="normal",dpiscale=1})
  self.scratch=nil;self.w,self.h=w,h
end
function Light:_radial(l)
  local g=self.g
  g.setBlendMode("add","premultiplied");g.setShader(self.shader)
  self.shader:send("center",{l.x,l.y});self.shader:send("radius",l.radius)
  local c=l.color or {1,1,1};local i=l.intensity or 1
  g.setColor(c[1]*i,c[2]*i,c[3]*i,1)
  g.rectangle("fill",l.x-l.radius,l.y-l.radius,l.radius*2,l.radius*2)
  g.setShader()
end
function Light:build(w,h)
  local g=self.g
  local previous=g.getCanvas()
  assert(previous==nil or (previous~=self.canvas and previous~=self.scratch),"light map feedback")
  self:resize(w,h);rgb(self.ambient)
  g.push("all")
  local ok,err=pcall(function()
    g.origin();g.setScissor();g.setShader();g.setCanvas(self.canvas)
    g.clear(self.ambient[1],self.ambient[2],self.ambient[3],1)
    for _,l in ipairs(self.lights) do
      validate(l)
      local masked=#(l.shadows or {})>0 or #(l.segments or {})>0
      if masked then
        if not self.scratch then self.scratch=g.newCanvas(w,h,{format="normal",dpiscale=1}) end
        g.setCanvas(self.scratch);g.clear(0,0,0,0)
      end
      self:_radial(l)
      if masked then
        g.setBlendMode("replace","premultiplied");g.setColor(0,0,0,0)
        for _,poly in ipairs(l.shadows or {}) do
          assert(type(poly)=="table" and #poly>=6 and #poly<=128 and #poly%2==0,"invalid shadow polygon")
          for _,v in ipairs(poly) do num(v,-1e7,1e7) end
          g.polygon("fill",poly)
        end
        for _,s in ipairs(l.segments or {}) do
          assert(type(s)=="table" and #s==4,"invalid segment")
          local poly=Light.shadowSegment(l.x,l.y,l.radius,s[1],s[2],s[3],s[4])
          if poly then g.polygon("fill",poly) end
        end
        g.setCanvas(self.canvas);g.setBlendMode("add","premultiplied");g.setColor(1,1,1,1)
        g.draw(self.scratch,0,0)
      end
    end
  end)
  if previous then g.setCanvas(previous) else g.setCanvas() end
  g.pop();if not ok then error(err,0) end
  return self.canvas
end
function Light:draw(w,h)
  local g=self.g;local canvas=self:build(w,h)
  g.push("all")
  local ok,err=pcall(function()
    g.origin();g.setScissor();g.setShader()
    g.setBlendMode("multiply","premultiplied");g.setColor(1,1,1,1);g.draw(canvas,0,0)
  end)
  g.pop();if not ok then error(err,0) end
end
return Light
