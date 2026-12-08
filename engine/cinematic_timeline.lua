-- Deterministic, absolute local transform tracks; no evaluation of source code.
local T={}
T.defaults={x=0,y=0,rotation=0,scaleX=1,scaleY=1}
local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function fields(t,allowed)
  assert(type(t)=="table","expected record")
  for k in pairs(t) do assert(allowed[k],"unknown cinematic field: "..tostring(k)) end
end
function T.validate(c,scene)
  fields(c,{duration=true,tracks=true})
  assert(finite(c.duration) and c.duration>=.1 and c.duration<=3600,"invalid cinematic duration")
  local nodes={};for _,o in ipairs(scene.objects) do nodes[o.id]=true end
  local count,total=0,0
  assert(type(c.tracks or {})=="table","invalid cinematic tracks")
  for id,tracks in pairs(c.tracks or {}) do
    assert(nodes[id],"unknown cinematic node")
    assert(type(tracks)=="table" and next(tracks),"empty cinematic node tracks")
    for property,keys in pairs(tracks) do
      count=count+1;assert(count<=256 and T.defaults[property]~=nil,"invalid cinematic track")
      assert(type(keys)=="table" and #keys>=1 and #keys<=1024,"invalid cinematic key count")
      for i in pairs(keys) do assert(type(i)=="number" and i%1==0 and i>=1 and i<=#keys,"invalid cinematic key index") end
      local previous=-1
      for i=1,#keys do
        local k=keys[i];fields(k,{time=true,value=true,step=true})
        assert(finite(k.time) and k.time>=0 and k.time<=c.duration and k.time>previous,"invalid cinematic key time")
        assert(finite(k.value) and math.abs(k.value)<=1000000,"invalid cinematic key value")
        assert(k.step==nil or type(k.step)=="boolean","invalid interpolation")
        previous=k.time;total=total+1;assert(total<=8192,"cinematic key limit")
      end
    end
  end
end
function T.sampleTrack(keys,t)
  if t<=keys[1].time then return keys[1].value end
  if t>=keys[#keys].time then return keys[#keys].value end
  local lo,hi=1,#keys
  while hi-lo>1 do local m=math.floor((lo+hi)/2);if keys[m].time<=t then lo=m else hi=m end end
  local a,b=keys[lo],keys[hi]
  if a.step then return a.value end
  return a.value+(b.value-a.value)*(t-a.time)/(b.time-a.time)
end
function T.sample(c,t)
  assert(finite(t),"invalid cinematic time")
  t=math.max(0,math.min(c.duration,t))
  local pose={}
  for id,tracks in pairs(c.tracks or {}) do
    local p={};pose[id]=p
    for property,keys in pairs(tracks) do p[property]=T.sampleTrack(keys,t) end
  end
  return pose
end
function T.apply(scene,pose)
  for id,p in pairs(pose) do
    local transform=assert(scene.objects[id],"unknown cinematic runtime node").components.transform
    for property,v in pairs(p) do transform[property]=v end
  end
end
return T
