-- Per-runtime action map. Sources are independent; no global device state.
local Bus=require("engine.events")
local Data=require("engine.game_data")
local Actions={}
Actions.__index=Actions
local function name(s)
  assert(type(s)=="string" and #s<=80 and s:match("^[A-Za-z0-9_.%-]+$"),"invalid input name")
  return s
end
-- LÖVE key constants also include punctuation (/, ;, [, etc.).
local function code(s)
  assert(type(s)=="string" and #s>=1 and #s<=80 and not s:find("[%c%s]"),"invalid input code")
  return s
end
local function array(t,max)
  assert(type(t)=="table" and #t<=max,"invalid bindings")
  for k in pairs(t) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#t,"invalid index") end
  for i=1,#t do assert(t[i]~=nil,"sparse bindings") end
end
local function validate(def)
  local d=Data.decode(Data.encode(def));local order={}
  assert(type(d)=="table","invalid action map")
  for action,bindings in pairs(d) do
    name(action);order[#order+1]=action;assert(#order<=128,"too many actions")
    array(bindings,32)
    for _,b in ipairs(bindings) do
      assert(type(b)=="table","invalid binding")
      assert(b.kind=="key" or b.kind=="button" or b.kind=="axis" or b.kind=="virtual" or b.kind=="mouse","invalid binding kind")
      code(b.code)
      for k in pairs(b) do assert(k=="kind" or k=="code" or (b.kind=="axis" and (k=="direction" or k=="deadzone")),"invalid binding field") end
      if b.kind=="axis" then
        assert(b.direction==1 or b.direction==-1,"axis direction required")
        b.deadzone=b.deadzone or .2
        assert(type(b.deadzone)=="number" and b.deadzone>=0 and b.deadzone<1,"invalid deadzone")
      end
    end
  end
  table.sort(order);return d,order
end
function Actions.new(def)
  local bindings,order=validate(def)
  return setmetatable({bindings=bindings,order=order,keys={},mouse={},virtual={},pads={},values={},events=Bus.new()},Actions)
end
function Actions:configuration() return Data.decode(Data.encode(self.bindings)) end
function Actions:value(action) return self.values[action] or 0 end
function Actions:down(action) return self:value(action)>0 end
function Actions:axis(negative,positive) return self:value(positive)-self:value(negative) end
local function strength(self,b)
  if b.kind=="key" then return self.keys[b.code] and 1 or 0 end
  if b.kind=="mouse" then return self.mouse[b.code] and 1 or 0 end
  if b.kind=="virtual" then return self.virtual[b.code] and 1 or 0 end
  local v=0
  for _,pad in pairs(self.pads) do
    if b.kind=="button" then
      if pad.buttons[b.code] then return 1 end
    else
      local x=(pad.axes[b.code] or 0)*b.direction
      if x>b.deadzone then v=math.max(v,(x-b.deadzone)/(1-b.deadzone)) end
    end
  end
  return v
end
function Actions:_refresh()
  local changes={}
  for _,a in ipairs(self.order) do
    local old,v=self:value(a),0
    for _,b in ipairs(self.bindings[a]) do v=math.max(v,strength(self,b)) end
    self.values[a]=v>0 and v or nil
    if old~=v then changes[#changes+1]={a,old,v} end
  end
  for _,c in ipairs(changes) do
    if c[2]==0 then self.events:emit("pressed",c[1],c[3])
    elseif c[3]==0 then self.events:emit("released",c[1],0) end
    self.events:emit("changed",c[1],c[3])
  end
end
local function digital(t,k,down) t[code(k)]=down and true or nil end
function Actions:key(code,down) digital(self.keys,code,down);self:_refresh() end
function Actions:mouseButton(code,down) digital(self.mouse,tostring(code),down);self:_refresh() end
function Actions:setVirtual(values)
  local nextValues={}
  for k,v in pairs(values) do name(k);assert(type(v)=="boolean","invalid virtual value");if v then nextValues[k]=true end end
  self.virtual=nextValues;self:_refresh()
end
function Actions:_pad(device)
  assert(device~=nil,"missing device")
  local p=self.pads[device]
  if not p then p={buttons={},axes={}};self.pads[device]=p end
  return p
end
function Actions:gamepadButton(device,code,down)
  digital(self:_pad(device).buttons,code,down);self:_refresh()
end
function Actions:gamepadAxis(device,k,v)
  assert(type(v)=="number" and v>=-1 and v<=1,"invalid axis")
  self:_pad(device).axes[code(k)]=v;self:_refresh()
end
function Actions:disconnect(device) self.pads[device]=nil;self:_refresh() end
function Actions:reset()
  self.keys={};self.mouse={};self.virtual={};self.pads={};self:_refresh()
end
-- Replacing bindings releases old actions and requires fresh physical input.
function Actions:remap(def)
  local bindings,order=validate(def)
  self:reset();self.bindings=bindings;self.order=order;self.values={}
end
return Actions
