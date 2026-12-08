-- One deterministic stroke; Bresenham fills gaps between pointer events.
local B={}
function B.new(frame,w,h)
  return {frame=frame,w=w,h=h,cells={},seen={}}
end
function B.add(b,x,y)
  if x<1 or y<1 or x>b.w or y>b.h then b.lastX=nil;b.lastY=nil;return end
  local a,c=b.lastX or x,b.lastY or y
  local dx,dy=math.abs(x-a),-math.abs(y-c)
  local sx,sy=a<x and 1 or -1,c<y and 1 or -1
  local err=dx+dy
  while true do
    local k=(c-1)*b.w+a
    if not b.seen[k] and #b.cells<16384 then
      b.seen[k]=b.frame;b.cells[#b.cells+1]={a,c,b.frame}
    end
    if a==x and c==y then break end
    local e=2*err
    if e>=dy then err=err+dy;a=a+sx end
    if e<=dx then err=err+dx;c=c+sy end
  end
  b.lastX=x;b.lastY=y
end
function B.cell(view,x,y)
  if not view or x<view.x or y<view.y or x>=view.x+view.w or y>=view.y+view.h then return end
  return math.floor((x-view.x)/view.size)+view.col,math.floor((y-view.y)/view.size)+view.row
end
return B
