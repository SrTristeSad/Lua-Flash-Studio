-- Sprite sequence editing and preview, independent of scene simulation.
local Animation=require("engine.sprite_animation")
local T={};T.__index=T
function T.new()return setmetatable({},T)end
function T:sync(doc,name,clip,definition)
  if self.doc~=doc or self.revision~=doc.revision or self.name~=name or self.clip~=clip then
    self.doc=doc;self.revision=doc.revision;self.name=name;self.clip=clip
    self.animation=Animation.new({preview=definition});self.animation:play("preview")
    self.animation.playing=false;self.offset=0
  end
end
function T:seek(index)
  local a=assert(self.animation)
  a.index=math.max(1,math.min(#a.clip.frames,index));a.time=0;a.playing=false
end
function T:toggle()
  local a=assert(self.animation)
  if not a.playing and a.clip.loop==false and a.index==#a.clip.frames then a.index=1;a.time=0 end
  a.playing=not a.playing
end
function T:update(dt)if self.animation then self.animation:update(dt) end end
function T.edit(clip,index,action,value,count)
  local out={frames={},fps=clip.fps,loop=clip.loop}
  for i,f in ipairs(clip.frames) do out.frames[i]=f end
  assert(index%1==0 and out.frames[index],"invalid timeline index")
  if action=="insert" or action=="replace" then
    assert(type(value)=="number" and value%1==0 and value>=1 and value<=count,"frame outside atlas")
    if action=="insert" then assert(#out.frames<4096,"frame sequence limit");index=index+1;table.insert(out.frames,index,value)
    else out.frames[index]=value end
  elseif action=="remove" then
    assert(#out.frames>1,"cannot remove last frame")
    table.remove(out.frames,index);index=math.min(index,#out.frames)
  elseif action=="left" or action=="right" then
    local to=index+(action=="left" and -1 or 1)
    if out.frames[to] then out.frames[index],out.frames[to]=out.frames[to],out.frames[index];index=to end
  else error("unknown timeline action") end
  return out,index
end
return T
