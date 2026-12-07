-- Normalized button rectangles, independent of UI theme and platform.
local Controls={}
Controls.__index=Controls
function Controls.new(buttons)
  local names={}
  for _,b in ipairs(buttons) do
    assert(type(b.action)=="string" and b.action~="" and not names[b.action])
    names[b.action]=true
    for _,k in ipairs({"x","y","w","h"}) do assert(type(b[k])=="number" and b[k]>=0 and b[k]<=1) end
    assert(b.w>0 and b.h>0 and b.x+b.w<=1.000001 and b.y+b.h<=1.000001)
  end
  return setmetatable({buttons=buttons,held={}},Controls)
end
function Controls:rects(w,h)
  local out={}
  for i,b in ipairs(self.buttons) do
    out[i]={action=b.action,x=b.x*w,y=b.y*h,w=b.w*w,h=b.h*h}
  end
  return out
end
function Controls:pointer(source,id,phase,x,y,w,h)
  local key=source..":"..tostring(id)
  if phase=="up" or phase=="cancel" then self.held[key]=nil;return end
  assert(phase=="down" or phase=="move")
  if phase=="move" and not self.held[key] then return end
  self.held[key]=nil
  for _,r in ipairs(self:rects(w,h)) do
    if x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h then self.held[key]=r.action;return r.action end
  end
end
function Controls:down(action)
  for _,v in pairs(self.held) do if v==action then return true end end
  return false
end
function Controls:reset() self.held={} end
return Controls
