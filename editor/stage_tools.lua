-- Pure geometry for editor gestures. All transforms use parent-local space.
local T=require("engine.transform")
local Tools={}
local function clamp(x,a,b)return math.max(a,math.min(b,x))end
function Tools.view(r,w,h,zoom,panX,panY)
  local scale=math.min((r.w-24)/w,(r.h-32)/h)*zoom
  if scale<=0 then return nil end
  return {x=r.x+(r.w-w*scale)/2+panX,y=r.y+(r.h-h*scale)/2+panY,
    w=w*scale,h=h*scale,scale=scale,clip={x=r.x,y=r.y+26,w=r.w,h=r.h-26}}
end
function Tools.world(v,x,y)return (x-v.x)/v.scale,(y-v.y)/v.scale end
function Tools.zoom(v,zoom,panX,panY,delta,x,y)
  local nextZoom=clamp(zoom*1.2^delta,.25,8)
  local ratio=nextZoom/zoom
  local cx=v.x+v.w/2;local cy=v.y+v.h/2
  return nextZoom,panX+(x-cx)*(1-ratio),panY+(y-cy)*(1-ratio)
end
function Tools.snap(x,step) return math.floor(x/step+.5)*step end
local function localPoint(parent,x,y)
  if parent then return T.inverse(parent,x,y) end
  return x,y
end
local function angle(y,x)
  if x>0 then return math.atan(y/x) end
  if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
  if y>0 then return math.pi/2 elseif y<0 then return -math.pi/2 end
  return 0
end
function Tools.begin(mode,object,parent,wx,wy)
  local x,y=localPoint(parent,wx,wy)
  if x==nil then return nil,"Parent transform is singular" end
  local t=object.transform or {}
  local ox,oy=t.x or 0,t.y or 0
  local dx,dy=x-ox,y-oy
  if mode~="move" and dx*dx+dy*dy<1e-8 then return nil,"Drag away from object origin" end
  return {mode=mode,id=object.id,parent=parent,x=ox,y=oy,dx=dx,dy=dy,
    rotation=t.rotation or 0,sx=t.scaleX or 1,sy=t.scaleY or 1}
end
function Tools.change(d,wx,wy,snap)
  if d.mode=="move" then
    local x,y=localPoint(d.parent,wx,wy)
    if x==nil then return nil end
    x,y=x-d.dx,y-d.dy
    if snap then x,y=Tools.snap(x,16),Tools.snap(y,16) end
    return {x=x,y=y}
  end
  local x,y=localPoint(d.parent,wx,wy)
  if x==nil then return nil end
  local dx,dy=x-d.x,y-d.y
  if d.mode=="rotate" then
    if dx*dx+dy*dy<1e-8 then return nil end
    local a=d.rotation+angle(dy,dx)-angle(d.dy,d.dx)
    if snap then a=Tools.snap(a,math.pi/12) end
    return {rotation=a}
  elseif d.mode=="scale" then
    local ratio=clamp(math.sqrt((dx*dx+dy*dy)/(d.dx*d.dx+d.dy*d.dy)),.01,100)
    if snap then ratio=math.max(.1,Tools.snap(ratio,.1)) end
    return {scaleX=clamp(d.sx*ratio,-1e6,1e6),scaleY=clamp(d.sy*ratio,-1e6,1e6)}
  end
end
-- Renderer applies flip after the object transform; pivot stays in texture pixels.
function Tools.spriteHit(m,sprite,w,h,wx,wy)
  local x,y=T.inverse(m,wx,wy)
  if x==nil then return false end
  if sprite.flipX then x=-x end;if sprite.flipY then y=-y end
  x=x+(sprite.pivotX or .5)*w;y=y+(sprite.pivotY or .5)*h
  return x>=0 and x<w and y>=0 and y<h
end
return Tools
