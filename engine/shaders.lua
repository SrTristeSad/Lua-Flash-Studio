-- Trusted creator shader source, compiled by the graphics adapter.
local Shaders={}
Shaders.__index=Shaders
function Shaders.new(graphics) return setmetatable({g=graphics,items={}},Shaders) end
function Shaders:register(id,source)
  assert(type(id)=="string" and id~="" and not self.items[id])
  assert(type(source)=="string" and #source<=131072)
  local shader=self.g.newShader(source);self.items[id]=shader;return shader
end
function Shaders:apply(id,uniforms,draw)
  local g=self.g;local shader=assert(self.items[id],"unknown shader")
  g.push("all")
  local ok,err=pcall(function()
    for name,value in pairs(uniforms or {}) do shader:send(name,value) end
    g.setShader(shader);draw()
  end)
  g.pop()
  if not ok then error(err,0) end
end
return Shaders
