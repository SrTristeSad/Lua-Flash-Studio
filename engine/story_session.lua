-- Scene bridge: suspend narrative while a minigame scene is active.
-- Call between engine updates, not from component update callbacks.
local Session={}
Session.__index=Session
function Session.new(core,story)
  return setmetatable({core=core,story=story,active=nil},Session)
end
function Session:begin()
  local node=self.story:node()
  if self.active or node.kind~="minigame" or self.core.updating then return false end
  if not self.core.active or not self.core.scenes[node.scene] or self.core.active.id==node.scene then return false end
  self.active={origin=self.core.active.id,scene=node.scene,node=self.story.current,revision=self.story.revision}
  self.core:load(node.scene)
  return true
end
function Session:finish(result)
  local a=self.active
  if not a or self.core.updating or not self.core.active or self.core.active.id~=a.scene or self.story.current~=a.node or self.story.revision~=a.revision then return false end
  if not self.story:finishMinigame(result) then return false end
  self.active=nil
  self.core:load(a.origin)
  return true
end
function Session:cancel()
  local a=self.active
  if not a or self.core.updating then return false end
  self.active=nil
  self.core:load(a.origin)
  return true
end
return Session
