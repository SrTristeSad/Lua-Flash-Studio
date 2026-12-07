local Animation={}
Animation.__index=Animation
function Animation.new(clips)
  for name,clip in pairs(clips) do
    assert(type(name)=="string" and type(clip.frames)=="table" and #clip.frames>0)
    assert(type(clip.fps)=="number" and clip.fps>0 and clip.fps<math.huge)
  end
  return setmetatable({clips=clips,index=1,time=0,playing=false},Animation)
end
function Animation:play(name)
  self.clip=assert(self.clips[name],"unknown animation")
  self.name=name;self.index=1;self.time=0;self.playing=true
end
function Animation:frame() return self.clip and self.clip.frames[self.index] end
function Animation:update(dt)
  if not self.playing then return end
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  local clip=self.clip
  local elapsed=self.time+dt*clip.fps
  assert(elapsed<math.huge,"animation time overflow")
  local steps=math.floor(elapsed)
  self.time=elapsed-steps
  local index=self.index+steps
  if clip.loop~=false then self.index=(index-1)%#clip.frames+1
  else self.index=math.min(index,#clip.frames);if index>#clip.frames then self.playing=false end end
end
return Animation
