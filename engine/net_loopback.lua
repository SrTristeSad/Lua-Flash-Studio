-- In-memory ordered transport for offline tests. Not a real network socket.
local Loopback={}
local Endpoint={}
Endpoint.__index=Endpoint
function Loopback.pair(capacity)
  capacity=capacity or 128
  assert(type(capacity)=="number" and capacity%1==0 and capacity>=1 and capacity<=256,"invalid queue capacity")
  local a=setmetatable({queue={},capacity=capacity,closed=false},Endpoint)
  local b=setmetatable({queue={},capacity=capacity,closed=false},Endpoint)
  a.peer=b;b.peer=a
  return a,b
end
function Endpoint:send(raw)
  assert(type(raw)=="string" and #raw<=16384,"invalid transport packet")
  if self.closed or self.peer.closed then return false,"closed" end
  if #self.peer.queue>=self.peer.capacity then return false,"queue full" end
  self.peer.queue[#self.peer.queue+1]=raw;return true
end
function Endpoint:receive()
  if self.closed then return nil,"closed" end
  if #self.queue>0 then return table.remove(self.queue,1) end
  if self.peer.closed then return nil,"peer closed" end
end
function Endpoint:close() self.closed=true;self.queue={} end
return Loopback
