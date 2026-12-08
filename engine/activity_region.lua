-- Normalized rectangles, shared by editor and story runtime.
local R={}
local function clamp(v)return math.max(0,math.min(1,v))end
function R.rect(region,stage)
  if region then return {x=stage.x+region.x*stage.w,y=stage.y+region.y*stage.h,w=region.w*stage.w,h=region.h*stage.h} end
  local w=math.min(200,math.max(1,stage.w-16))
  return {x=stage.x+math.max(0,stage.w-w-8),y=stage.y+8,w=w,h=math.min(32,math.max(1,stage.h-8))}
end
function R.hit(r,x,y)
  return x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h
end
function R.fromDrag(stage,x1,y1,x2,y2,hidden)
  local a,b=clamp((x1-stage.x)/stage.w),clamp((y1-stage.y)/stage.h)
  local c,d=clamp((x2-stage.x)/stage.w),clamp((y2-stage.y)/stage.h)
  local w,h=math.abs(a-c),math.abs(b-d)
  if w<.01 or h<.01 then return nil end
  return {x=math.min(a,c),y=math.min(b,d),w=w,h=h,hidden=hidden==true}
end
return R
