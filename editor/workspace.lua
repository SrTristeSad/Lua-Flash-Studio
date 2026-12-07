-- Trusted host storage adapter, scoped to one project root by its caller.
local Document=require("editor.document")
local Workspace={}
Workspace.__index=Workspace
function Workspace.new(storage)
  assert(type(storage)=="table" and type(storage.read)=="function" and type(storage.write)=="function","storage adapter required")
  return setmetatable({storage=storage,document=nil},Workspace)
end
function Workspace:_replace(build,discard)
  if self.document and self.document:isDirty() and discard~=true then return false,"unsaved changes" end
  local ok,d=pcall(build)
  if not ok then return false,tostring(d) end
  self.document=d
  return true,d
end
function Workspace:create(id,title,kind,discard,options)
  return self:_replace(function() return Document.new(id,title,kind,options) end,discard)
end
function Workspace:open(discard,options)
  return self:_replace(function()
    local bytes,reason=self.storage.read("project.lfs")
    assert(bytes,reason or "project not found")
    return Document.fromBytes(bytes,options)
  end,discard)
end
function Workspace:save()
  if not self.document then return false,"no open project" end
  return self.document:save(function(bytes) return self.storage.write("project.lfs",bytes) end)
end
function Workspace:close(discard)
  if self.document and self.document:isDirty() and discard~=true then return false,"unsaved changes" end
  self.document=nil;return true
end
return Workspace
