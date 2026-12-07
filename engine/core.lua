local Bus = require("engine.events")
local Scene = require("engine.scene")
local Core = {}
Core.__index = Core
function Core.new(options)
  options=options or {}
  return setmetatable({events=Bus.new(),scenes={},active=nil,pending=nil,updating=false,stack={},diagnostics=options.diagnostics},Core)
end
function Core:scene(id)
  assert(not self.scenes[id],"duplicate scene")
  local scene=Scene.new(id)
  self.scenes[id]=scene
  return scene
end
function Core:_switch(id)
  local old=self.active
  self.active=assert(self.scenes[id],"unknown scene")
  self.events:emit("scene.changed",self.active,old)
end
function Core:load(id)
  assert(self.scenes[id],"unknown scene")
  assert(not self.updating,"scene transition must occur between updates; use request")
  self:_switch(id)
end
function Core:request(id)
  assert(self.scenes[id],"unknown scene")
  self.pending=id
end
function Core:update(dt)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge,"invalid delta")
  assert(not self.updating,"recursive update")
  self.updating=true
  local ok,err=pcall(function() if self.active then self.active:update(dt) end end)
  self.updating=false
  if not ok then
    self.pending=nil
    if self.diagnostics then pcall(function() self.diagnostics:log("error","core.update",tostring(err)) end) end
    error(err,0)
  end
  if self.pending then local id=self.pending; self.pending=nil; self:_switch(id) end
end
return Core
