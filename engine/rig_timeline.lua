-- Skeletal clip playback and crossfade. Absolute local bone values; seconds/radians.
local Timeline={}
Timeline.__index=Timeline
local fields={"x","y","rotation"}
local tau=2*math.pi
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function mix(a,b,t,angle)
  if t==0 then return a end
  if t==1 then return b end
  local d=b-a
  if angle then d=(d+math.pi)%tau-math.pi end
  return a+d*t
end
local function copyPose(p)
  local out={}
  for i,v in ipairs(p) do out[i]={x=v.x,y=v.y,rotation=v.rotation} end
  return out
end
local function timeAt(clip,t)
  if clip.loop then return t%clip.duration end
  return math.min(t,clip.duration)
end
local function sampleTrack(keys,t,angle,rest)
  if not keys then return rest end
  if t<=keys[1].time then return keys[1].value end
  if t>=keys[#keys].time then return keys[#keys].value end
  local lo,hi=1,#keys
  while hi-lo>1 do
    local mid=math.floor((lo+hi)/2)
    if keys[mid].time<=t then lo=mid else hi=mid end
  end
  local a,b=keys[lo],keys[hi]
  if a.step then return a.value end
  local f=(t-a.time)/(b.time-a.time)
  return mix(a.value,b.value,f,angle)
end
function Timeline.new(skeleton,definitions)
  assert(type(definitions)=="table","invalid clips")
  local self=setmetatable({skeleton=skeleton,clips={},time=0,paused=false},Timeline)
  local count=0
  for name,d in pairs(definitions) do
    count=count+1
    assert(count<=256 and type(name)=="string" and name~="" and type(d)=="table","invalid clip")
    assert(finite(d.duration) and d.duration>0 and d.duration<=86400,"invalid duration")
    assert(d.loop==nil or type(d.loop)=="boolean","invalid loop")
    local c={duration=d.duration,loop=d.loop~=false,tracks={}}
    assert(type(d.tracks or {})=="table","invalid tracks")
    for bone,tracks in pairs(d.tracks or {}) do
      local i=skeleton:index(bone)
      assert(type(tracks)=="table","invalid bone tracks")
      c.tracks[i]={}
      for field,keys in pairs(tracks) do
        assert(field=="x" or field=="y" or field=="rotation","invalid track property")
        assert(type(keys)=="table" and #keys>=1 and #keys<=4096,"invalid key count")
        local out,previous={},-1
        for j,k in ipairs(keys) do
          assert(type(k)=="table" and finite(k.time) and k.time>=0 and k.time<=c.duration and k.time>previous,"invalid key time")
          assert(finite(k.value) and math.abs(k.value)<=1e7,"invalid key value")
          assert(k.step==nil or type(k.step)=="boolean","invalid key interpolation")
          out[j]={time=k.time,value=k.value,step=k.step==true}
          previous=k.time
        end
        c.tracks[i][field]=out
      end
    end
    self.clips[name]=c
  end
  return self
end
function Timeline:has(name) return self.clips[name]~=nil end
function Timeline:sample(name,t)
  local c=assert(self.clips[name],"unknown clip")
  assert(finite(t) and t>=0,"invalid sample time")
  t=timeAt(c,t)
  local out={}
  for i,b in ipairs(self.skeleton.bones) do
    local tracks=c.tracks[i] or {}
    local p={}
    for _,f in ipairs(fields) do p[f]=sampleTrack(tracks[f],t,f=="rotation",b.rest[f]) end
    out[i]=p
  end
  return out
end
function Timeline:_apply()
  if not self.name then return end
  local pose=self:sample(self.name,self.time)
  local fade=self.fade
  if fade then
    local from=fade.pose or self:sample(fade.name,fade.time)
    local t=math.min(1,fade.elapsed/fade.duration)
    for i,p in ipairs(pose) do
      for _,f in ipairs(fields) do p[f]=mix(from[i][f],p[f],t,f=="rotation") end
    end
    if t>=1 then self.fade=nil end
  end
  for i,b in ipairs(self.skeleton.bones) do self.skeleton:set(b.id,pose[i]) end
  self.skeleton:solve()
end
function Timeline:play(name,fade)
  assert(self.clips[name],"unknown clip")
  fade=fade or 0
  assert(finite(fade) and fade>=0 and fade<=60,"invalid fade duration")
  local source
  if fade>0 then
    if self.name and not self.fade then source={name=self.name,time=self.time}
    else source={pose=copyPose(self.skeleton.pose)} end
    source.duration=fade;source.elapsed=0
  end
  self.name=name;self.time=0;self.fade=source;self.paused=false
  self:_apply()
  return self
end
function Timeline:seek(t)
  assert(self.name and finite(t) and t>=0,"invalid seek")
  self.time=timeAt(self.clips[self.name],t);self.fade=nil
  self:_apply()
  return self
end
function Timeline:isFinished()
  local c=self.name and self.clips[self.name]
  return c~=nil and not c.loop and self.time>=c.duration and not self.fade
end
function Timeline:update(dt)
  assert(finite(dt) and dt>=0,"invalid animation dt")
  if not self.name or self.paused then return end
  local c=self.clips[self.name]
  -- Reduce large time deltas before addition to avoid floating-point overflow.
  self.time=timeAt(c,self.time+(c.loop and dt%c.duration or math.min(dt,c.duration)))
  if self.fade then
    local f=self.fade
    f.elapsed=math.min(f.duration,f.elapsed+math.min(dt,f.duration))
    if f.name then
      local old=self.clips[f.name]
      f.time=timeAt(old,f.time+(old.loop and dt%old.duration or math.min(dt,old.duration)))
    end
  end
  self:_apply()
end
return Timeline
