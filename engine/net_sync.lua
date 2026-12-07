-- Authoritative snapshot exchange over NetProtocol. Application owns state/schema.
local Protocol=require("engine.net_protocol")
local Data=require("engine.game_data")
local Sync={}
local Server={}
Server.__index=Server
local Client={}
Client.__index=Client
local function copy(v) return Data.decode(Data.encode(v)) end
local function tick(n) return type(n)=="number" and n%1==0 and n>=0 and n<=2147483647 end
local function fields(d,a,b)
  for k in pairs(d) do if k~=a and k~=b then return false end end
  return true
end
function Sync.server(options)
  assert(type(options)=="table" and type(options.snapshot)=="function" and type(options.validateInput)=="function" and type(options.input)=="function","invalid server callbacks")
  return setmetatable({options=options,peers={},order={},nextId=0,tick=0},Server)
end
function Server:attach(transport)
  assert(#self.order<32,"peer limit")
  self.nextId=self.nextId+1
  local id=self.nextId
  local p=Protocol.new(transport)
  p:register("input",function(d)
    return fields(d,"command") and type(d.command)=="table" and self.options.validateInput(id,d.command)==true
  end,function(d) self.options.input(id,d.command) end)
  local ok,err=pcall(function()
    local state=self.options.snapshot();assert(type(state)=="table","invalid snapshot")
    assert(p:send("snapshot",{tick=self.tick,state=state}))
  end)
  if not ok then pcall(p.close,p);return nil,tostring(err) end
  self.peers[id]=p;self.order[#self.order+1]=id
  return id
end
function Server:detach(id)
  local p=self.peers[id]
  if not p then return false end
  self.peers[id]=nil
  for i,v in ipairs(self.order) do if v==id then table.remove(self.order,i);break end end
  local ok,err=pcall(p.close,p)
  local notified,reason=true,nil
  if self.options.disconnected then notified,reason=pcall(self.options.disconnected,id) end
  if not ok then return true,tostring(err) end
  if not notified then return true,tostring(reason) end
  return true
end
function Server:poll()
  local lost,order={},{}
  for i,id in ipairs(self.order) do order[i]=id end
  for _,id in ipairs(order) do
    local p=self.peers[id]
    if p then local _,err=p:poll(16);if err or p.closed then lost[#lost+1]=id end end
  end
  for _,id in ipairs(lost) do self:detach(id) end
end
-- Explicit publish at game-selected frequency; no client-authoritative state.
function Server:publish()
  local nextTick=self.tick+1;assert(tick(nextTick),"tick limit")
  local state=copy(self.options.snapshot());assert(type(state)=="table","invalid snapshot")
  Protocol.encode("snapshot",1,{tick=nextTick,state=state}) -- preflight size
  self.tick=nextTick
  local lost={}
  for _,id in ipairs(self.order) do
    local ok,sent=pcall(self.peers[id].send,self.peers[id],"snapshot",{tick=self.tick,state=state})
    if not ok or not sent then lost[#lost+1]=id end
  end
  for _,id in ipairs(lost) do self:detach(id) end
end
function Server:close()
  while #self.order>0 do self:detach(self.order[#self.order]) end
end
function Sync.client(validator)
  assert(type(validator)=="function","snapshot validator required")
  return setmetatable({validator=validator,tick=-1,state=nil,protocol=nil},Client)
end
-- Explicit reconnect: discard stale state and start a new session.
-- No resume token or identity recovery; server assigns a fresh peer ID.
function Client:connect(transport)
  self:close()
  self.tick=-1;self.state=nil
  local p=Protocol.new(transport);self.protocol=p
  p:register("snapshot",function(d)
    return fields(d,"tick","state") and tick(d.tick) and d.tick>self.tick and type(d.state)=="table" and self.validator(d.state)==true
  end,function(d) self.tick=d.tick;self.state=copy(d.state) end)
end
function Client:input(command)
  if not self.protocol or self.protocol.closed or self.state==nil then return false,"not synchronized" end
  return self.protocol:send("input",{command=command})
end
function Client:poll()
  if not self.protocol then return 0,"disconnected" end
  local n,err=self.protocol:poll()
  if err or self.protocol.closed then self:close() end
  return n,err
end
function Client:snapshot() if self.state then return copy(self.state),self.tick end end
function Client:close()
  local p=self.protocol;self.protocol=nil
  self.state=nil;self.tick=-1
  if p then p:close() end
end
return Sync
