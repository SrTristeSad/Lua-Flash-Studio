-- Optional screen-space widgets. Each game owns its UI, theme and input routing.
local UI={}
UI.__index=UI
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function number(v,default,lo,hi)
  if v==nil then return default end
  assert(finite(v) and v>=lo and v<=hi,"invalid UI number")
  return v
end
local function color(c)
  assert(type(c)=="table" and (#c==3 or #c==4),"invalid UI color")
  return {number(c[1],nil,0,1),number(c[2],nil,0,1),number(c[3],nil,0,1),number(c[4],1,0,1)}
end
local defaults={panel={.08,.13,.21,.9},button={.16,.25,.36,1},pressed={.28,.42,.56,1},disabled={.2,.22,.26,.8},text={1,1,1,1},bar={.28,.78,.45,1}}
local function copyTheme(theme)
  local out={}
  for k,v in pairs(defaults) do out[k]=color(theme and theme[k] or v) end
  return out
end
function UI.new(theme)
  return setmetatable({theme=copyTheme(theme),nodes={},order={},captures={},width=1,height=1},UI)
end
-- Rectangles use normalized anchors plus pixel offsets, relative to parent.
-- x/y are top-left; w/h are fractions. dx/dy/dw/dh are pixel adjustments.
function UI:add(id,d)
  assert(type(id)=="string" and id~="" and not self.nodes[id],"duplicate widget")
  assert(#self.order<512 and type(d)=="table","widget limit")
  assert(d.kind=="panel" or d.kind=="label" or d.kind=="button" or d.kind=="bar","unknown widget kind")
  assert(not d.parent or self.nodes[d.parent],"unknown UI parent")
  assert(d.onClick==nil or (d.kind=="button" and type(d.onClick)=="function"),"invalid click handler")
  assert(d.text==nil or type(d.text)=="string","invalid widget text")
  local n={id=id,kind=d.kind,parent=d.parent,visible=d.visible~=false,enabled=d.enabled~=false,
    text=d.text or "",value=number(d.value,0,0,1),onClick=d.onClick,
    x=number(d.x,0,0,1),y=number(d.y,0,0,1),w=number(d.w,1,0,1),h=number(d.h,1,0,1),
    dx=number(d.dx,0,-100000,100000),dy=number(d.dy,0,-100000,100000),
    dw=number(d.dw,0,-100000,100000),dh=number(d.dh,0,-100000,100000),
    color=d.color and color(d.color),align=d.align or "center"}
  assert(n.align=="left" or n.align=="center" or n.align=="right","invalid text alignment")
  self.nodes[id]=n;self.order[#self.order+1]=n
  return n
end
function UI:resize(w,h)
  assert(finite(w) and finite(h) and w>0 and h>0,"invalid UI viewport")
  if w~=self.width or h~=self.height then self:reset() end
  self.width=w;self.height=h
end
function UI:rect(id)
  local n=assert(self.nodes[id],"unknown widget")
  local x,y,w,h=0,0,self.width,self.height
  if n.parent then x,y,w,h=self:rect(n.parent) end
  return x+w*n.x+n.dx,y+h*n.y+n.dy,math.max(0,w*n.w+n.dw),math.max(0,h*n.h+n.dh)
end
function UI:_active(n,interactive)
  while n do
    if not n.visible or (interactive and not n.enabled) then return false end
    n=n.parent and self.nodes[n.parent]
  end
  return true
end
function UI:_inside(n,x,y)
  while n do
    local rx,ry,rw,rh=self:rect(n.id)
    if x<rx or y<ry or x>=rx+rw or y>=ry+rh then return false end
    n=n.parent and self.nodes[n.parent]
  end
  return x>=0 and y>=0 and x<self.width and y<self.height
end
function UI:reset() self.captures={} end
function UI:pointer(source,id,phase,x,y)
  local key=tostring(source)..":"..tostring(id)
  if phase=="down" then
    if self.captures[key] then return true end
    for i=#self.order,1,-1 do
      local n=self.order[i]
      if n.kind=="button" and self:_active(n,true) and self:_inside(n,x,y) then
        self.captures[key]=n;return true
      end
    end
    return false
  end
  assert(phase=="move" or phase=="up" or phase=="cancel","invalid pointer phase")
  local n=self.captures[key]
  if not n then return false end
  if phase~="move" then
    self.captures[key]=nil
    if phase=="up" and self:_active(n,true) and self:_inside(n,x,y) and n.onClick then n.onClick(n.id) end
  end
  return true
end
function UI:setValue(id,v)
  local n=assert(self.nodes[id]);assert(n.kind=="bar","not a bar")
  n.value=number(v,nil,0,1);assert(n.value~=nil,"missing bar value")
end
function UI:setText(id,text)
  assert(type(text)=="string","invalid text");assert(self.nodes[id]).text=text
end
function UI:draw(g)
  g.push("all")
  local ok,err=pcall(function()
    g.origin()
    for _,n in ipairs(self.order) do
      if self:_active(n,false) then
        local x,y,w,h=self:rect(n.id)
        -- Clip to viewport and parent bounds.
        local x1,y1,x2,y2=math.max(0,x),math.max(0,y),math.min(self.width,x+w),math.min(self.height,y+h)
        local parent=n.parent
        while parent do
          local px,py,pw,ph=self:rect(parent)
          x1=math.max(x1,px);y1=math.max(y1,py);x2=math.min(x2,px+pw);y2=math.min(y2,py+ph)
          parent=self.nodes[parent].parent
        end
        if x2>x1 and y2>y1 then
          g.setScissor(x1,y1,x2-x1,y2-y1)
          if n.kind=="panel" or n.kind=="button" or n.kind=="bar" then
            local c=n.color or self.theme[n.kind=="button" and "button" or "panel"]
            if n.kind=="button" then
              if not self:_active(n,true) then c=self.theme.disabled
              else for _,v in pairs(self.captures) do if v==n then c=self.theme.pressed;break end end end
            end
            g.setColor(c);g.rectangle("fill",x,y,w,h,4,4)
            if n.kind=="bar" then
              g.setColor(self.theme.bar);g.rectangle("fill",x,y,w*n.value,h,4,4)
            end
          end
          if n.text~="" then
            g.setColor((n.kind=="label" and n.color) or self.theme.text)
            local font=g.getFont()
            g.printf(n.text,x,y+math.max(0,(h-font:getHeight())/2),w,n.align)
          end
        end
      end
    end
  end)
  g.pop()
  if not ok then error(err,0) end
end
return UI
