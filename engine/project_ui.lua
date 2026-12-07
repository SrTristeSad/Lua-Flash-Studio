-- Data-driven HUD; widgets emit bounded visual events, never execute code.
local UI=require("engine.ui")
local HUD={}
HUD.__index=HUD
local function fields(t,allowed)
  assert(type(t)=="table","invalid HUD record")
  for k in pairs(t) do assert(allowed[k],"unknown HUD field: "..tostring(k)) end
end
local function name(v)
  assert(type(v)=="string" and #v<=80 and v:match("^[A-Za-z0-9_.%-]+$"),"invalid HUD name")
  return v
end
function HUD.new(scene,d)
  fields(d,{theme=true,widgets=true})
  if d.theme then fields(d.theme,{panel=true,button=true,pressed=true,disabled=true,text=true,bar=true}) end
  local list=d.widgets
  assert(type(list)=="table" and #list<=128,"invalid HUD list")
  for k in pairs(list) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#list,"invalid widget index") end
  local self=setmetatable({ui=UI.new(d.theme),scene=scene,bindings={}},HUD)
  for i=1,#list do
    local w=list[i]
    fields(w,{id=true,kind=true,parent=true,visible=true,enabled=true,text=true,value=true,x=true,y=true,w=true,h=true,dx=true,dy=true,dw=true,dh=true,color=true,align=true,event=true,var=true,min=true,max=true})
    name(w.id)
    assert(w.visible==nil or type(w.visible)=="boolean","invalid visibility")
    assert(w.enabled==nil or type(w.enabled)=="boolean","invalid enabled")
    local def={}
    for k,v in pairs(w) do if k~="id" and k~="event" and k~="var" and k~="min" and k~="max" then def[k]=v end end
    if w.event then
      assert(w.kind=="button" and scene.logic,"button event requires logic")
      local event=name(w.event);def.onClick=function() scene.logic:emit(event) end
    end
    if w.var then
      assert(scene.logic and (w.kind=="label" or w.kind=="bar"),"binding requires logic and label/bar")
      name(w.var)
      local lo,hi=w.min or 0,w.max or 1
      assert(type(lo)=="number" and type(hi)=="number" and lo>=-1e12 and hi<=1e12 and hi>lo,"invalid bar range")
      self.bindings[#self.bindings+1]={id=w.id,kind=w.kind,var=w.var,lo=lo,hi=hi,prefix=w.text or ""}
    else assert(w.min==nil and w.max==nil,"range requires binding") end
    self.ui:add(w.id,def)
  end
  self:sync();return self
end
function HUD:sync()
  for _,b in ipairs(self.bindings) do
    local v=self.scene.logic.variables[b.var]
    if b.kind=="bar" then
      local n=type(v)=="number" and v or b.lo
      self.ui:setValue(b.id,math.max(0,math.min(1,(n-b.lo)/(b.hi-b.lo))))
    else self.ui:setText(b.id,b.prefix..(v==nil and "" or tostring(v))) end
  end
end
return HUD
