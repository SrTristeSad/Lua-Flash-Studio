-- Local LÖVE workspace. Single editor process; not cross-process atomic.
local Document=require("editor.document")
local Store={}
Store.__index=Store
local function id(s)
  assert(type(s)=="string" and #s<=64 and s:match("^[A-Za-z0-9_%-]+$"),"invalid project ID")
  assert(not ({CON=true,PRN=true,AUX=true,NUL=true})[s:upper()] and not s:upper():match("^COM[1-9]$") and not s:upper():match("^LPT[1-9]$"),"reserved project ID")
  return s
end
function Store.new(fs)
  assert(fs.createDirectory("editor-projects"))
  return setmetatable({fs=fs},Store)
end
function Store:list()
  local out={}
  for _,name in ipairs(self.fs.getDirectoryItems("editor-projects")) do
    if pcall(id,name) and self.fs.getInfo("editor-projects/"..name.."/project.lfs","file") then out[#out+1]=name end
  end
  table.sort(out);return out
end
function Store:storage(name,creating)
  name=id(name)
  local root="editor-projects/"..name
  if creating then
    for _,other in ipairs(self.fs.getDirectoryItems("editor-projects")) do assert(other:lower()~=name:lower(),"project directory already exists") end
  else assert(self.fs.getInfo(root.."/project.lfs","file"),"project not found") end
  return self:at(root)
end
function Store:at(root)
  local fs=self.fs
  local function path(p)
    assert(type(p)=="string" and (p=="project.lfs" or p=="project.lfs.bak" or p:match("^assets/[A-Za-z0-9_%-][A-Za-z0-9_.%-]*$")),"invalid workspace path")
    return root.."/"..p
  end
  return {root=root,read=function(p)return fs.read(path(p))end,
    write=function(p,b)
      assert(p=="project.lfs","only manifest writes allowed")
      if not fs.createDirectory(root) then return false,"cannot create project directory" end
      local target=path(p)
      local old,readError=fs.read(target)
      if not old and fs.getInfo(target) then
        return false,readError or "cannot read existing manifest"
      end
      -- Only rotate a known-valid manifest into the backup. A previous
      -- interrupted write may have left the primary incomplete.
      if old and pcall(Document.fromBytes,old) then
        local backup=path("project.lfs.bak")
        local ok,err=fs.write(backup,old)
        if not ok then return false,err end
        if fs.read(backup)~=old then return false,"backup verification failed" end
      end
      local ok,err=fs.write(target,b)
      if not ok then return false,err end
      if fs.read(target)~=b then return false,"manifest verification failed" end
      return true
    end,
    createExclusive=function(p,b)
      assert(p:match("^assets/"),"asset path required");local target=path(p)
      if not fs.createDirectory(root.."/assets") then return false,"cannot create asset directory" end
      local filename=p:sub(8):lower()
      for _,v in ipairs(fs.getDirectoryItems(root.."/assets")) do
        if v:lower()==filename then return false,"asset file already exists" end
      end
      if fs.getInfo(target) then return false,"asset file already exists" end
      return fs.write(target,b)
    end}
end
return Store
