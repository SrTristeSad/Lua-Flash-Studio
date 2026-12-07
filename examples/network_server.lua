-- Local development example. Do not expose this unencrypted server to the Internet.
local socket=require("socket")
local TCP=require("engine.net_tcp")
local Sync=require("engine.net_sync")
local listener=assert(TCP.listen(socket,45678))
local x=0
local server=Sync.server({snapshot=function() return {x=x} end,
 validateInput=function(_,c) return type(c.dx)=="number" and math.abs(c.dx)<=1 end,
 input=function(_,c) x=math.max(-100,math.min(100,x+c.dx)) end})
print("Local server: 127.0.0.1:45678")
while true do
  local peer=listener:accept()
  if peer then
    local ok,id=pcall(server.attach,server,peer)
    if not ok or not id then peer:close() end
  end
  server:poll();server:publish();socket.sleep(.05)
end
