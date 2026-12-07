-- Optional screen-space light map. No global graphics state retained.
-- Shadow polygons are provided by the caller, in screen coordinates.
local Light={}
Light.__index=Light
local radial=[[
extern vec2 center;
extern number radius;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  number d = clamp(length(screen-center)/radius,0.0,1.0);
  return vec4(color.rgb * (1.0-d)*(1.0-d), 1.0);
}
]]
function Light.new(g)
  return setmetatable({g=g,ambient={.35,.35,.4},lights={},shader=g.newShader(radial)},Light)
end
function Light:add(def)
  assert(type(def.x)=="number" and type(def.y)=="number" and type(def.radius)=="number" and def.radius>0)
  assert(#self.lights<128,"light limit")
  self.lights[#self.lights+1]=def
  return def
end
function Light:clear() self.lights={} end
function Light:resize(w,h)
  if w==self.w and h==self.h then return end
  self.canvas=self.g.newCanvas(w,h,{format="normal",dpiscale=1})
  self.w,self.h=w,h
end
-- Draw after the scene and before HUD. Screen-space coordinates use canvas pixels.
function Light:draw(w,h)
  local g=self.g
  self:resize(w,h)
  g.push("all")
  local ok,err=pcall(function()
    g.origin();g.setScissor();g.setCanvas(self.canvas)
    g.clear(self.ambient[1],self.ambient[2],self.ambient[3],1)
    g.setBlendMode("add","premultiplied")
    g.setShader(self.shader)
    for _,l in ipairs(self.lights) do
      self.shader:send("center",{l.x,l.y});self.shader:send("radius",l.radius)
      local c=l.color or {1,1,1}
      local intensity=l.intensity or 1
      g.setColor(c[1]*intensity,c[2]*intensity,c[3]*intensity,1)
      g.rectangle("fill",l.x-l.radius,l.y-l.radius,l.radius*2,l.radius*2)
    end
    g.setShader()
    -- Explicit silhouette overlay: not per-light occlusion.
    g.setBlendMode("replace","premultiplied")
    g.setColor(self.ambient[1],self.ambient[2],self.ambient[3],1)
    for _,l in ipairs(self.lights) do
      for _,poly in ipairs(l.shadows or {}) do g.polygon("fill",poly) end
    end
    g.setCanvas()
    g.setBlendMode("multiply","premultiplied");g.setColor(1,1,1,1)
    g.draw(self.canvas,0,0)
  end)
  g.pop()
  if not ok then error(err,0) end
end
return Light
