-- Optional adapters. Bind only to explicitly selected scene and action map.
local Bridge={}
Bridge.__index=Bridge
function Bridge.new(logic,actions,collisions)
  local self=setmetatable({off={}},Bridge)
  local function bind(bus,event,fn)
    self.off[#self.off+1]=bus:on(event,fn)
  end
  if actions then
    for _,phase in ipairs({"pressed","released"}) do
      local prefix="input."..phase..":"
      bind(actions.events,phase,function(action) logic:emit(prefix..action) end)
    end
  end
  for _,r in ipairs(collisions or {}) do
    assert(r.phase=="begin" or r.phase=="end","invalid collision phase")
    assert(type(r.a)=="string" and type(r.b)=="string" and type(r.event)=="string","invalid collision rule")
    assert(#r.event<=96 and r.event:match("^[A-Za-z0-9_.:%-]+$"),"invalid collision event")
    local a,b,event=r.a,r.b,r.event
    bind(logic.scene.events,"collision."..r.phase,function(x,y)
      if (x==a and y==b) or (x==b and y==a) then logic:emit(event) end
    end)
  end
  return self
end
function Bridge:close()
  for _,off in ipairs(self.off) do off() end
  self.off={}
end
return Bridge
