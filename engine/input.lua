local Bus=require("engine.events")
local Input={}
Input.__index=Input
function Input.new()
  return setmetatable({events=Bus.new(),keys={},pointers={}},Input)
end
function Input:key(key,down)
  down=not not down
  local previous=self.keys[key]==true
  if previous==down then return false end
  self.keys[key]=down or nil
  self.events:emit(down and "key.pressed" or "key.released",key)
  return true
end
function Input:isDown(key) return self.keys[key]==true end
function Input:pointer(source,id,phase,x,y,camera,w,h)
  assert(phase=="down" or phase=="move" or phase=="up" or phase=="cancel")
  local key=source..":"..tostring(id)
  local wx,wy=camera:toWorld(x,y,w,h)
  local event={source=source,id=id,phase=phase,x=x,y=y,worldX=wx,worldY=wy,inside=wx~=nil}
  if phase=="down" then self.pointers[key]=event
  elseif phase=="move" and self.pointers[key] then self.pointers[key]=event
  elseif phase=="up" or phase=="cancel" then self.pointers[key]=nil end
  self.events:emit("pointer."..phase,event)
  return event
end
function Input:reset()
  self.keys={};self.pointers={}
  self.events:emit("reset")
end
return Input
