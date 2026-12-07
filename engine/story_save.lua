-- Versioned text codec. Never executes save data as Lua.
local Save={}
local LIMIT=1024*1024
local function hex(s)
  return (s:gsub(".",function(c) return string.format("%02x",c:byte()) end))
end
local function unhex(s)
  assert(#s%2==0 and not s:find("[^0-9a-f]"),"invalid hexadecimal string")
  return (s:gsub("..",function(c) return string.char(tonumber(c,16)) end))
end
local function value(v)
  if type(v)=="string" then return "s"..hex(v)
  elseif type(v)=="boolean" then return v and "b1" or "b0"
  elseif type(v)=="number" and v==v and math.abs(v)<math.huge then return "n"..string.format("%.17g",v) end
  error("unsupported save value")
end
local function parse(s)
  local tag,p=s:sub(1,1),s:sub(2)
  if tag=="s" then return unhex(p) end
  if tag=="b" then assert(p=="0" or p=="1");return p=="1" end
  if tag=="n" then
    local n=tonumber(p)
    assert(n and n==n and math.abs(n)<math.huge,"invalid number")
    return n
  end
  error("unknown value tag")
end
function Save.encode(storyId,snapshot)
  assert(type(storyId)=="string" and storyId~="")
  local scoped=snapshot.chapter~=nil or snapshot.locals~=nil or snapshot.calls~=nil
  local lines={scoped and "LUAFNOVEL 2" or "LUAFNOVEL 1","P:"..hex(storyId),"N:"..hex(snapshot.current)}
  local keys={}
  for k in pairs(snapshot.variables) do keys[#keys+1]=k end
  table.sort(keys)
  for _,k in ipairs(keys) do lines[#lines+1]="V:"..hex(k)..":"..value(snapshot.variables[k]) end
  for _,h in ipairs(snapshot.history or {}) do
    lines[#lines+1]="H:"..hex(h.id)..":"..(h.choice or 0)
  end
  if scoped then
    local function writeVars(prefix,vars)
      local names={}
      for k in pairs(vars or {}) do names[#names+1]=k end
      table.sort(names)
      for _,k in ipairs(names) do lines[#lines+1]=prefix..hex(k)..":"..value(vars[k]) end
    end
    lines[#lines+1]="C:"..hex(snapshot.chapter or "")
    writeVars("L:",snapshot.locals)
    assert(#(snapshot.calls or {})<=32,"call stack too large")
    for _,f in ipairs(snapshot.calls or {}) do
      lines[#lines+1]="F:"..hex(f.call)..":"..hex(f.chapter or "")
      writeVars("W:",f.locals)
    end
  end
  lines[#lines+1]="END"
  local bytes=table.concat(lines,"\n").."\n"
  assert(#bytes<=LIMIT,"save too large")
  return bytes
end
function Save.decode(bytes,storyId)
  assert(type(bytes)=="string" and #bytes<=LIMIT,"invalid save size")
  assert(bytes:sub(-1)=="\n","truncated save")
  local lines={}
  for line in bytes:gmatch("([^\n]*)\n") do lines[#lines+1]=line end
  local scoped=lines[1]=="LUAFNOVEL 2"
  assert((scoped or lines[1]=="LUAFNOVEL 1") and lines[2] and lines[3] and lines[#lines]=="END","invalid save format")
  local p=lines[2]:match("^P:(.*)$")
  local n=lines[3]:match("^N:(.*)$")
  assert(p and n and unhex(p)==storyId,"wrong story or malformed save")
  local out={current=unhex(n),variables={},history={}}
  local chapterSeen=false
  if scoped then out.locals={};out.calls={} end
  for i=4,#lines-1 do
    local k,v=lines[i]:match("^V:([^:]*):(.*)$")
    if k then
      k=unhex(k);assert(k~="" and out.variables[k]==nil,"duplicate variable")
      out.variables[k]=parse(v)
    elseif scoped and lines[i]:sub(1,2)=="C:" then
      assert(not chapterSeen,"duplicate chapter")
      chapterSeen=true
      local chapter=unhex(lines[i]:sub(3));if chapter~="" then out.chapter=chapter end
    elseif scoped and lines[i]:sub(1,2)=="F:" then
      assert(chapterSeen and #out.calls<32,"invalid call frame")
      local call,chapter=lines[i]:match("^F:([^:]*):([^:]*)$")
      assert(call and chapter,"malformed call frame")
      call=unhex(call);chapter=unhex(chapter);assert(call~="","empty call")
      out.calls[#out.calls+1]={call=call,chapter=chapter~="" and chapter or nil,locals={}}
    elseif scoped and (lines[i]:sub(1,2)=="L:" or lines[i]:sub(1,2)=="W:") then
      assert(chapterSeen,"missing chapter record")
      local tag,key,raw=lines[i]:match("^([LW]):([^:]*):(.*)$")
      assert(key and raw,"malformed local variable")
      local vars
      if tag=="L" then assert(#out.calls==0,"local record after frame");vars=out.locals
      else assert(#out.calls>0,"missing call frame");vars=out.calls[#out.calls].locals end
      key=unhex(key);assert(key~="" and vars[key]==nil,"duplicate local variable")
      vars[key]=parse(raw)
    else
      local id,choice=lines[i]:match("^H:([^:]*):(%d+)$")
      assert(id and choice and #out.history<200,"invalid save record")
      local c=tonumber(choice);assert(c and c<math.huge and c%1==0)
      out.history[#out.history+1]={id=unhex(id),choice=c~=0 and c or nil}
    end
  end
  assert(not scoped or chapterSeen,"missing chapter record")
  return out
end
local function path(slot)
  assert(type(slot)=="string" and #slot<=64 and slot:match("^[A-Za-z0-9_-]+$"),"invalid save slot")
  return "novel_"..slot..".sav"
end
function Save.write(fs,slot,storyId,story)
  local bytes=Save.encode(storyId,story:snapshot())
  return fs.write(path(slot),bytes)
end
function Save.load(fs,slot,storyId,story)
  local bytes,err=fs.read(path(slot))
  if not bytes then return false,err end
  local ok,reason=pcall(function() story:restore(Save.decode(bytes,storyId)) end)
  if not ok then return false,reason end
  return true
end
return Save
