-- Editable project document. No graphics, filesystem or runtime dependencies.
local Project=require("engine.project")
local Text=require("engine.text")
local Document={}
Document.__index=Document
local function limit(v,default,lo,hi)
  v=v or default
  assert(type(v)=="number" and v%1==0 and v>=lo and v<=hi,"invalid history limit")
  return v
end
local function create(bytes,options,saved)
  options=options or {}
  return setmetatable({_bytes=bytes,_saved=saved and bytes or nil,_undo={},_redo={},
    _historyBytes=0,_busy=false,revision=0,
    maxSteps=limit(options.maxSteps,64,1,512),
    maxBytes=limit(options.maxBytes,16*1024*1024,1024,64*1024*1024)},Document)
end
function Document.fromDefinition(def,options)
  Text.validate(def.title)
  return create(Project.encode(def),options,false)
end
function Document.fromBytes(bytes,options)
  local project=Project.decode(bytes)
  Text.validate(project.manifest.title)
  return create(Project.encode(project.manifest),options,true)
end
function Document.new(id,title,kind,options)
  kind=kind or "story"
  local d={version=1,id=id,title=title}
  if kind=="story" then
    d.entry={kind="story"}
    d.story={start="start",nodes={start={kind="end"}}}
  elseif kind=="scene" then
    d.entry={kind="scene",id="main"}
    d.scenes={main={objects={}}}
  else error("unknown project kind") end
  return Document.fromDefinition(d,options)
end
function Document:definition() return Project.decode(self._bytes).manifest end
function Document:encode() return self._bytes end
function Document:isDirty() return self._bytes~=self._saved end
function Document:canUndo() return #self._undo>0 end
function Document:canRedo() return #self._redo>0 end
function Document:history()
  local u,r=self._undo[#self._undo],self._redo[#self._redo]
  return {undo=u and u.label,redo=r and r.label,undoCount=#self._undo,
    redoCount=#self._redo,bytes=self._historyBytes}
end
function Document:_clearRedo()
  for _,r in ipairs(self._redo) do self._historyBytes=self._historyBytes-#r.bytes end
  self._redo={}
end
function Document:_push(stack,bytes,label)
  stack[#stack+1]={bytes=bytes,label=label};self._historyBytes=self._historyBytes+#bytes
  while #self._undo+#self._redo>self.maxSteps or self._historyBytes>self.maxBytes do
    local target=#self._undo>0 and self._undo or self._redo
    local old=table.remove(target,1);self._historyBytes=self._historyBytes-#old.bytes
  end
end
-- One transaction = one undo entry. Invalid intermediate states are allowed
-- inside the callback; only a fully validated candidate may commit.
function Document:edit(label,change)
  assert(not self._busy,"document is busy")
  assert(type(label)=="string" and #label>0 and #label<=128 and type(change)=="function","invalid edit")
  Text.validate(label)
  self._busy=true
  local ok,bytes=pcall(function()
    local d=self:definition()
    local accepted,reason=change(d)
    if accepted==false then error(reason or "edit rejected",0) end
    Text.validate(d.title)
    return Project.encode(d)
  end)
  self._busy=false
  if not ok then return false,tostring(bytes) end
  if bytes==self._bytes then return true,false end
  self:_clearRedo()
  self:_push(self._undo,self._bytes,label)
  self._bytes=bytes;self.revision=self.revision+1
  return true,true
end
local function move(self,from,to)
  assert(not self._busy,"document is busy")
  local e=table.remove(from)
  if not e then return false end
  self._historyBytes=self._historyBytes-#e.bytes
  self:_push(to,self._bytes,e.label)
  self._bytes=e.bytes;self.revision=self.revision+1
  return true,e.label
end
function Document:undo() return move(self,self._undo,self._redo) end
function Document:redo() return move(self,self._redo,self._undo) end
-- The storage adapter is trusted and owns filesystem/atomicity policy.
-- Never mark a failed write as clean.
function Document:save(writer)
  assert(not self._busy,"document is busy")
  assert(type(writer)=="function","writer required")
  self._busy=true
  local ok,accepted,reason=pcall(writer,self._bytes)
  self._busy=false
  if not ok then return false,tostring(accepted) end
  if accepted~=true then return false,reason or "write failed" end
  self._saved=self._bytes
  return true
end
return Document
