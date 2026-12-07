local socket=require("socket")
local TCP=require("engine.net_tcp")
local Sync=require("engine.net_sync")
local Protocol=require("engine.net_protocol")
local listener=assert(TCP.listen(socket,0))
local _,port=listener:address();port=tonumber(port)
local pos=0
local server=Sync.server({snapshot=function() return {x=pos} end,
 validateInput=function(_,c) return type(c.dx)=="number" and c.dx>=-1 and c.dx<=1 end,
 input=function(_,c) pos=pos+c.dx end})
local client=Sync.client(function(s) return type(s.x)=="number" end)
local function untilReady(check,step)
  local deadline=socket.gettime()+3
  repeat
    step()
    if check() then return end
    socket.sleep(.001)
  until socket.gettime()>deadline
  error("network test timed out")
end
local function attach()
  local endpoint=assert(TCP.connect(socket,"127.0.0.1",port))
  local peer
  untilReady(function() return peer~=nil end,function() peer=listener:accept() end)
  local id=assert(server:attach(peer));client:connect(endpoint);return id
end
local function pump() server:poll();client:poll() end
local id=attach()
untilReady(function() return client:snapshot()~=nil end,pump)
assert(client:snapshot().x==0)
assert(client:input({dx=1}))
untilReady(function() return pos==1 end,pump)
server:publish()
untilReady(function() local s=client:snapshot();return s and s.x==1 end,pump)
client:close()
untilReady(function() return server.peers[id]==nil end,function() server:poll() end)
local id2=attach();assert(id2~=id)
untilReady(function() return client:snapshot()~=nil end,pump)
assert(client:snapshot().x==1)
assert(client:input({dx=10}))
untilReady(function() return server.peers[id2]==nil end,pump)
assert(pos==1)
client:close();server:close()
-- Raw fragmented frame over actual TCP.
local raw=assert(socket.tcp());raw:settimeout(2);assert(raw:connect("127.0.0.1",port))
local ep
untilReady(function() return ep~=nil end,function() ep=listener:accept() end)
local data=Protocol.encode("ping",1,{})
local n=#data
local header=string.char(0,0,math.floor(n/256),n%256)
assert(raw:send(header:sub(1,2)));assert(ep:receive()==nil)
assert(raw:send(header:sub(3)..data:sub(1,3)))
assert(ep:receive()==nil)
assert(raw:send(data:sub(4)))
local got
untilReady(function() return got~=nil end,function() got=ep:receive() end)
assert(got==data)
raw:close();ep:close();listener:close()
print("Real TCP, authoritative snapshots, reconnect and fragmented frames passed")
