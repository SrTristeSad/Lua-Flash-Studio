-- UI-independent controller for the first desktop shell.
local Commands=require("editor.commands")
local Workspace=require("editor.workspace")
local Selection=require("editor.selection")
local Preview=require("editor.preview")
local Transform=require("engine.transform")
local Media=require("editor.media")
local Controller={}
Controller.__index=Controller
local function keys(t)
  local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a
end
function Controller.new(storage,store)
  return setmetatable({workspace=Workspace.new(storage),selection=Selection.new(),
    preview=Preview.new(),status="",sceneId=nil,cache=nil,store=store},Controller)
end
function Controller:document() return self.workspace.document end
function Controller:definition()
  local d=self:document()
  if not d then return nil end
  if not self.cache or self.cacheDoc~=d or self.cacheRevision~=d.revision then
    self.cache=d:definition();self.cacheDoc=d;self.cacheRevision=d.revision
  end
  return self.cache -- read-only convention for views
end
function Controller:refresh()
  local d=self:definition()
  if not d then self.selection:clear();self.sceneId=nil;return end
  self.selection:reconcile(self:document())
  if not self.sceneId or not d.scenes[self.sceneId] then
    self.sceneId=d.entry.kind=="scene" and d.entry.id or keys(d.scenes)[1]
  end
end
function Controller:_result(ok,reason)
  self.status=ok and "OK" or tostring(reason or "Operation rejected")
  if ok then self:refresh() end
  return ok,reason
end
function Controller:create(id,title,kind)
  if self.preview.player then return self:_result(false,"Stop preview first") end
  local target=self.workspace
  if self.store then
    if self:document() and self:document():isDirty() then return self:_result(false,"unsaved changes") end
    local ok,storage=pcall(self.store.storage,self.store,id,true)
    if not ok then return self:_result(false,storage) end
    target=Workspace.new(storage)
  end
  local ok,result=target:create(id,title,kind)
  if ok then self.workspace=target end
  if ok then self.selection:clear();self.sceneId=nil end
  return self:_result(ok,result)
end
function Controller:open(id)
  if self.preview.player then return self:_result(false,"Stop preview first") end
  local target=self.workspace
  if self.store and id then
    if self:document() and self:document():isDirty() then return self:_result(false,"unsaved changes") end
    local ok,storage=pcall(self.store.storage,self.store,id,false)
    if not ok then return self:_result(false,storage) end
    target=Workspace.new(storage)
  end
  local ok,result=target:open()
  if ok then self.workspace=target end
  if ok then self.selection:clear();self.sceneId=nil end
  return self:_result(ok,result)
end
function Controller:save() return self:_result(self.workspace:save()) end
function Controller:command(name,...)
  local d=self:document()
  if not d or self.preview.player then return self:_result(false,"No editable project") end
  local f=assert(Commands[name],"unknown editor command")
  return self:_result(f(d,...))
end
function Controller:history(redo)
  local d=self:document()
  if not d or self.preview.player then return self:_result(false,"No editable project") end
  if redo then return self:_result(d:redo()) end
  return self:_result(d:undo())
end
function Controller:select(kind,id,scene)
  if not self:document() then return false end
  local ok,err=self.selection:set(self:document(),kind,id,scene)
  if ok then
    if kind=="scene" then self.sceneId=id elseif kind=="object" then self.sceneId=scene end
  end
  return ok,err
end
function Controller:rows(kind)
  local d=self:definition();local out={}
  if not d then return out end
  if kind=="object" then
    local s=d.scenes[self.sceneId];local depths={}
    for _,o in ipairs(s and s.objects or {}) do
      local depth=o.parent and (depths[o.parent] or 0)+1 or 0
      depths[o.id]=depth;out[#out+1]={id=o.id,depth=depth}
    end
  else
    local t=kind=="scene" and d.scenes or kind=="asset" and d.assets or kind=="animation" and d.animations or kind=="node" and d.story and d.story.nodes
    for _,id in ipairs(keys(t)) do out[#out+1]={id=id} end
  end
  return out
end
function Controller:selectedObject()
  local d=self:definition();local s=self.selection
  if not d or s.kind~="object" then return nil end
  local scene=d.scenes[s.scene]
  for _,o in ipairs(scene and scene.objects or {}) do if o.id==s.id then return o end end
end
function Controller:worldObjects(gesture,pose)
  local d=self:definition();local s=d and d.scenes[self.sceneId]
  local out,byId={},{}
  for _,o in ipairs(s and s.objects or {}) do
    local t=o.transform or {}
    if pose and pose[o.id] then
      local copy={};for k,v in pairs(t) do copy[k]=v end
      for k,v in pairs(pose[o.id]) do copy[k]=v end;t=copy
    end
    if gesture and gesture.id==o.id and gesture.values then
      local copy={};for k,v in pairs(t) do copy[k]=v end
      for k,v in pairs(gesture.values) do copy[k]=v end;t=copy
    end
    local m=Transform.localMatrix(t)
    if o.parent then m=Transform.compose(byId[o.parent].matrix,m) end
    local v={id=o.id,matrix=m,parent=o.parent,enabled=o.enabled~=false}
    byId[o.id]=v;out[#out+1]=v
  end
  return out,byId
end
function Controller:moveWorld(id,x,y)
  local _,byId=self:worldObjects()
  local o=byId[id];if not o then return false,"unknown object" end
  if o.parent then
    x,y=Transform.inverse(byId[o.parent].matrix,x,y)
    if x==nil then return self:_result(false,"Parent transform is singular") end
  end
  return self:command("setTransform",self.sceneId,id,{x=x,y=y})
end
function Controller:addObject()
  if not self.sceneId then return self:_result(false,"Select a scene first") end
  local used={};for _,r in ipairs(self:rows("object")) do used[r.id]=true end
  local i=1;while used["object_"..i] do i=i+1 end
  local name="object_"..i
  local ok=self:command("addObject",self.sceneId,{id=name,transform={x=320,y=180}})
  if ok then self:select("object",name,self.sceneId) end
  return ok
end
function Controller:importAsset(id,ext,bytes,adapter,options)
  if not self:document() or self.preview.player then return self:_result(false,"No editable project") end
  return self:_result(Media.import(self:document(),id,ext,bytes,adapter,options))
end
function Controller:startPreview(options)
  if not self:document() then return self:_result(false,"No project") end
  local opts={};for k,v in pairs(options) do opts[k]=v end
  opts.graphics,opts.audio=Media.backends(opts.graphics,opts.audio,self.workspace.storage.root)
  return self:_result(self.preview:start(self:document(),opts))
end
function Controller:stopPreview() return self:_result(self.preview:stop()) end
return Controller
