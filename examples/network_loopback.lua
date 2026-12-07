-- Two peers in one process; no external connections.
local Protocol=require("engine.net_protocol")
local Loopback=require("engine.net_loopback")
local a,b=Loopback.pair()
local client,server=Protocol.new(a),Protocol.new(b)
local x=0
server:register("move",function(data)
  return type(data.dx)=="number" and data.dx>=-1 and data.dx<=1
end,function(data)
  x=x+data.dx
  assert(server:send("position",{x=x}))
end)
client:register("position",function(data) return type(data.x)=="number" end,function(data)
  print("Authoritative position: "..data.x)
end)
assert(client:send("move",{dx=1}))
assert(server:poll()==1);assert(client:poll()==1)
client:close();server:close()
