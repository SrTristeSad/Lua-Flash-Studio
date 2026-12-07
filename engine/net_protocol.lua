-- Optional message protocol for a single ordered, reliable peer connection.
-- Transport must preserve message boundaries and return true only on accepted send.
-- No sockets, cryptography, discovery, replication, or authentication in this layer.
local Data=require("engine.game_data")
local Protocol={}
Protocol.__index=Protocol
local MAGIC="LUAFNET 1\n"
local MAX=16384
local function name(s)
  assert(type(s)=="string" and #s<=64 and s:match("^[A-Za-z0-9_.%-]+$"),"invalid message name")
  return s
end
local function sequence(n)
  assert(type(n)=="number" and n%1==0 and n>=1 and n<=2147483647,"invalid sequence")
end
function Protocol.encode(kind,seq,payload)
  name(kind);sequence(seq);assert(type(payload)=="table","payload must be a table")
  local raw=MAGIC..Data.encode({kind=kind,seq=seq,payload=payload})
  assert(#raw<=MAX,"packet limit");return raw
end
function Protocol.decode(raw)
  assert(type(raw)=="string" and #raw<=MAX and raw:sub(1,#MAGIC)==MAGIC,"invalid packet")
  local d=Data.decode(raw:sub(#MAGIC+1))
  assert(type(d)=="table","invalid packet record")
  for k in pairs(d) do assert(k=="kind" or k=="seq" or k=="payload","unknown packet field") end
  name(d.kind);sequence(d.seq);assert(type(d.payload)=="table","invalid payload")
  return d
end
function Protocol.new(transport)
  assert(type(transport)=="table" and type(transport.send)=="function" and type(transport.receive)=="function","invalid transport")
  return setmetatable({transport=transport,sendSeq=0,receiveSeq=0,handlers={},count=0,closed=false,polling=false},Protocol)
end
function Protocol:register(kind,validator,handler)
  name(kind)
  assert(not self.handlers[kind] and self.count<128 and type(validator)=="function" and type(handler)=="function","invalid message handler")
  self.handlers[kind]={validate=validator,handle=handler};self.count=self.count+1
end
function Protocol:send(kind,payload)
  assert(not self.closed,"session closed")
  local n=self.sendSeq+1;local raw=Protocol.encode(kind,n,payload)
  local ok,err=self.transport:send(raw)
  if ok~=true then return false,err or "send rejected" end
  self.sendSeq=n;return true
end
function Protocol:close()
  if self.closed then return end
  self.closed=true
  if self.transport.close then self.transport:close() end
end
-- Invalid packets, sequence gaps, invalid schema or callback errors fail closed.
function Protocol:poll(budget)
  budget=budget or 32
  assert(type(budget)=="number" and budget%1==0 and budget>=1 and budget<=128,"invalid receive budget")
  assert(not self.polling,"recursive network poll")
  if self.closed then return 0,"closed" end
  self.polling=true
  local processed=0
  local ok,err=pcall(function()
    while processed<budget and not self.closed do
      local raw,reason=self.transport:receive()
      if raw==nil then
        if reason then error(reason,0) end
        break
      end
      local d=Protocol.decode(raw)
      assert(d.seq==self.receiveSeq+1,"unexpected packet sequence")
      local h=assert(self.handlers[d.kind],"unregistered packet type")
      assert(h.validate(d.payload)==true,"invalid packet schema")
      self.receiveSeq=d.seq
      h.handle(d.payload,d.seq)
      processed=processed+1
    end
  end)
  self.polling=false
  if not ok then pcall(self.close,self);return processed,tostring(err) end
  return processed
end
return Protocol
