-- Optional LuaSocket transport. Plain TCP for local/trusted networks only.
-- Frames: 4-byte big-endian length followed by one LUAFNET packet.
local TCP={}
local Endpoint={}
Endpoint.__index=Endpoint
local Listener={}
Listener.__index=Listener
local MAX=16384
local function length(n)
  return string.char(math.floor(n/16777216)%256,math.floor(n/65536)%256,math.floor(n/256)%256,n%256)
end
local function decodeLength(s)
  local a,b,c,d=s:byte(1,4)
  return ((a*256+b)*256+c)*256+d
end
function TCP.wrap(sock)
  assert(sock:settimeout(0))
  return setmetatable({sock=sock,out={},offset=1,header="",body="",closed=false},Endpoint)
end
function Endpoint:close()
  if self.closed then return end
  self.closed=true;self.out={};self.header="";self.body="";self.sock:close()
end
function Endpoint:send(raw)
  assert(type(raw)=="string" and #raw>0 and #raw<=MAX,"invalid TCP packet")
  if self.closed then return false,"closed" end
  if #self.out>=64 then return false,"queue full" end
  self.out[#self.out+1]=length(#raw)..raw
  return true
end
-- At most eight socket writes per pump; partial writes retain their offset.
function Endpoint:flush()
  if self.closed then return false,"closed" end
  for _=1,8 do
    local frame=self.out[1]
    if not frame then return true end
    local last,err,partial=self.sock:send(frame,self.offset)
    local index=last or partial or self.offset-1
    self.offset=index+1
    if self.offset>#frame then table.remove(self.out,1);self.offset=1 end
    if not last then
      if err=="timeout" then return true end
      self:close();return false,err or "write failed"
    end
  end
  return true
end
local function read(sock,buffer,size)
  local s,err,partial=sock:receive(size-#buffer)
  return buffer..(s or partial or ""),err
end
function Endpoint:receive()
  if self.closed then return nil,"closed" end
  local ok,err=self:flush()
  if not ok then return nil,err end
  if not self.expected then
    self.header,err=read(self.sock,self.header,4)
    if #self.header<4 then
      if err and err~="timeout" then self:close();return nil,err end
      return nil
    end
    self.expected=decodeLength(self.header);self.header=""
    if self.expected<1 or self.expected>MAX then self:close();return nil,"invalid frame size" end
  end
  self.body,err=read(self.sock,self.body,self.expected)
  if #self.body==self.expected then
    local packet=self.body;self.body="";self.expected=nil;return packet
  end
  if err and err~="timeout" then self:close();return nil,err end
end
-- Explicit connection attempt, bounded blocking timeout; do not call in frame update.
function TCP.connect(socket,host,port,timeout)
  assert(type(host)=="string" and #host>0 and #host<=253,"invalid host")
  assert(type(port)=="number" and port%1==0 and port>=1 and port<=65535,"invalid port")
  timeout=timeout or 2;assert(type(timeout)=="number" and timeout>0 and timeout<=10,"invalid timeout")
  local sock,err=socket.tcp()
  if not sock then return nil,err end
  sock:settimeout(timeout)
  local ok,why=sock:connect(host,port)
  if not ok then sock:close();return nil,why end
  return TCP.wrap(sock)
end
function TCP.listen(socket,port,host)
  host=host or "127.0.0.1"
  assert(type(port)=="number" and port%1==0 and port>=0 and port<=65535,"invalid port")
  local sock,err=socket.bind(host,port,16)
  if not sock then return nil,err end
  sock:settimeout(0)
  return setmetatable({sock=sock,closed=false},Listener)
end
function Listener:address() return self.sock:getsockname() end
function Listener:accept()
  if self.closed then return nil,"closed" end
  local sock,err=self.sock:accept()
  if not sock then if err=="timeout" then return nil end;return nil,err end
  return TCP.wrap(sock)
end
function Listener:close()
  if not self.closed then self.closed=true;self.sock:close() end
end
return TCP
