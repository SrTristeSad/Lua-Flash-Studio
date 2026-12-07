local socket=require("socket")
local TCP=require("engine.net_tcp")
local Sync=require("engine.net_sync")
local client=Sync.client(function(s) return type(s.x)=="number" end)
client:connect(assert(TCP.connect(socket,"127.0.0.1",45678)))
local deadline=socket.gettime()+3
local sent=false
while socket.gettime()<deadline do
  local _,err=client:poll();if err then break end
  local state=client:snapshot()
  if state and not sent then print("Position:",state.x);assert(client:input({dx=1}));sent=true end
  socket.sleep(.02)
end
local state=client:snapshot();if state then print("Final position:",state.x) end
client:close()
