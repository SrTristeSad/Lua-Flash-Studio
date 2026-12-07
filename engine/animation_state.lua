-- Declarative named states with explicit event transitions and completion transitions.
-- Attach this component OR its Timeline to Scene, never both.
local State={}
State.__index=State
function State.new(timeline,definitions,initial)
  assert(type(definitions)=="table" and type(initial)=="string" and definitions[initial],"invalid initial state")
  local self=setmetatable({timeline=timeline,states={}},State)
  local function edge(e)
    assert(type(e)=="table" and type(e.to)=="string" and definitions[e.to],"invalid transition target")
    local f=e.fade or 0
    assert(type(f)=="number" and f>=0 and f<=60,"invalid transition fade")
    return {to=e.to,fade=f}
  end
  for name,d in pairs(definitions) do
    assert(type(name)=="string" and type(d)=="table" and timeline:has(d.clip),"invalid state")
    local s={clip=d.clip,events={}}
    for event,e in pairs(d.events or {}) do
      assert(type(event)=="string" and event~="","invalid event name")
      s.events[event]=edge(e)
    end
    if d.finished then s.finished=edge(d.finished) end
    self.states[name]=s
  end
  self:enter(initial)
  return self
end
function State:enter(name,fade)
  local s=assert(self.states[name],"unknown state")
  self.timeline:play(s.clip,fade)
  self.current=name
  return self
end
function State:trigger(event)
  local e=self.states[self.current].events[event]
  if not e then return false end
  self:enter(e.to,e.fade)
  return true
end
function State:update(dt)
  self.timeline:update(dt)
  local e=self.states[self.current].finished
  if e and self.timeline:isFinished() then self:enter(e.to,e.fade) end
end
return State
