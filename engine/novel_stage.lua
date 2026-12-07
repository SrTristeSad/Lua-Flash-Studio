-- Visual presentation of a narrative node. All coordinates are normalized.
-- Each view describes the entire cast, so loading a save needs no replay.
local Scene=require("engine.scene")
local Animation=require("engine.sprite_animation")
local Stage={}
Stage.__index=Stage
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function number(n,default,min,max)
  if n==nil then return default end
  assert(finite(n) and n>=min and n<=max,"invalid stage property")
  return n
end
local function mix(a,b,t) return a+(b-a)*t end
local function asset(resources,a)
  assert(type(a)=="table" and type(a.path)=="string","missing visual asset")
  local image=resources:image(a.path)
  local w,h=image:getDimensions()
  if a.frameWidth then
    local atlas=resources:atlas(a.path,a.frameWidth,a.frameHeight)
    w,h=atlas.width,atlas.height
    if a.clips then
      assert(type(a.clip)=="string" and a.clips[a.clip],"missing animation clip")
      for _,clip in pairs(a.clips) do
        for _,frame in ipairs(clip.frames) do assert(atlas.frames[frame],"invalid animation frame") end
      end
      local anim=Animation.new(a.clips);anim:play(a.clip)
      return w,h,anim
    end
    assert(atlas.frames[a.frame or 1],"invalid static frame")
  else assert(not a.clips,"animations require an atlas") end
  return w,h,nil
end
function Stage.new(resources,catalog)
  return setmetatable({scene=Scene.new("novel.presentation"),resources=resources,catalog=catalog,entries={},width=960,height=540},Stage)
end
function Stage:_layout(e)
  local t=e.object.components.transform
  t.x=e.x*self.width;t.y=e.y*self.height
  local s
  if e.background then s=math.max(self.width/e.iw,self.height/e.ih)
  else s=math.min(e.height*self.height/e.ih,self.width*.9/e.iw) end
  t.scaleX=s;t.scaleY=s
  e.object.components.sprite.color={1,1,1,e.alpha}
end
function Stage:resize(w,h)
  assert(finite(w) and finite(h) and w>0 and h>0)
  self.width=w;self.height=h
  for _,e in pairs(self.entries) do self:_layout(e) end
end
function Stage:setView(view,immediate)
  view=view or {}
  local duration=immediate and 0 or number(view.duration,.25,0,10)
  local desired,seen={},{}
  local function add(id,a,x,y,height,z,background)
    assert(not seen[id],"duplicate actor")
    seen[id]=true
    local w,h,anim=asset(self.resources,a)
    desired[#desired+1]={id=id,asset=a,x=x,y=y,height=height,z=z,background=background,iw=w,ih=h,anim=anim}
  end
  if view.background then
    add("background",assert(self.catalog.backgrounds[view.background],"unknown background"),.5,.5,1,-10000,true)
  end
  for i,p in ipairs(view.actors or {}) do
    assert(type(p.id)=="string" and p.id~="","invalid character id")
    local character=assert(self.catalog.characters[p.id],"unknown character")
    local a=assert(character.expressions[p.expression or "default"],"unknown expression")
    add("actor:"..p.id,a,number(p.x,.5,0,1),number(p.y,.85,0,1),number(p.height,.8,.05,2),number(p.z,i,-9999,9999),false)
  end
  for id,e in pairs(self.entries) do
    if not seen[id] then
      if duration==0 then self.scene:remove(id);self.entries[id]=nil
      else e.fromX=e.x;e.fromY=e.y;e.fromHeight=e.height;e.fromAlpha=e.alpha
        e.toX=e.x;e.toY=e.y;e.toHeight=e.height;e.toAlpha=0;e.elapsed=0;e.duration=duration;e.removing=true end
    end
  end
  for _,d in ipairs(desired) do
    local e=self.entries[d.id]
    local fresh=not e
    if fresh then
      local o=self.scene:add(d.id)
      e={object=o,x=d.x,y=d.y,height=d.height,alpha=0}
      self.entries[d.id]=e
    end
    local changed=e.asset~=d.asset
    if changed then
      local a=d.asset
      local sprite={path=a.path,frameWidth=a.frameWidth,frameHeight=a.frameHeight,frame=a.frame,
        pivotX=.5,pivotY=d.background and .5 or 1,layer=d.background and -1 or 0,z=d.z}
      if fresh then self.scene:attach(d.id,"sprite",sprite)
      else e.object.components.sprite=sprite end
      if d.anim then
        if e.object.components.animation then e.object.components.animation=d.anim
        else self.scene:attach(d.id,"animation",d.anim) end
      else e.object.components.animation=nil end
      -- Keep component order free of duplicate animation names when switching back.
      if not d.anim then
        for i=#e.object.componentOrder,1,-1 do
          if e.object.componentOrder[i]=="animation" then table.remove(e.object.componentOrder,i) end
        end
      end
      e.alpha=0
    end
    e.object.components.sprite.z=d.z
    e.asset=d.asset;e.background=d.background;e.iw=d.iw;e.ih=d.ih
    e.fromX=e.x;e.fromY=e.y;e.fromHeight=e.height;e.fromAlpha=e.alpha
    e.toX=d.x;e.toY=d.y;e.toHeight=d.height;e.toAlpha=1
    e.duration=duration;e.elapsed=0;e.removing=false
    if duration==0 then e.x=d.x;e.y=d.y;e.height=d.height;e.alpha=1 end
    self:_layout(e)
  end
end
function Stage:update(dt)
  assert(finite(dt) and dt>=0)
  for id,e in pairs(self.entries) do
    e.elapsed=math.min(e.duration,e.elapsed+dt)
    local t=e.duration==0 and 1 or e.elapsed/e.duration
    t=t*t*(3-2*t)
    e.x=mix(e.fromX,e.toX,t);e.y=mix(e.fromY,e.toY,t)
    e.height=mix(e.fromHeight,e.toHeight,t);e.alpha=mix(e.fromAlpha,e.toAlpha,t)
    self:_layout(e)
    if e.removing and t>=1 then self.scene:remove(id);self.entries[id]=nil end
  end
  self.scene:update(dt)
end
return Stage
