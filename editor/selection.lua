-- UI-independent selection. IDs never silently rebind after deletion.
local Selection={}
Selection.__index=Selection
function Selection.new()
  return setmetatable({kind=nil,scene=nil,id=nil},Selection)
end
function Selection:clear() self.kind=nil;self.scene=nil;self.id=nil end
local function exists(d,kind,name,scene)
  if kind=="scene" then return d.scenes[name]~=nil end
  if kind=="asset" then return d.assets[name]~=nil end
  if kind=="animation" then return d.animations[name]~=nil end
  if kind=="node" then return d.story~=nil and d.story.nodes[name]~=nil end
  if kind=="object" then
    local s=d.scenes[scene]
    if s then for _,o in ipairs(s.objects) do if o.id==name then return true end end end
  end
  return false
end
function Selection:set(doc,kind,name,scene)
  if type(name)~="string" or not exists(doc:definition(),kind,name,scene) then return false,"unknown selection" end
  self.kind=kind;self.id=name;self.scene=kind=="object" and scene or nil
  return true
end
function Selection:reconcile(doc)
  if not self.kind then return false end
  if not exists(doc:definition(),self.kind,self.id,self.scene) then self:clear();return false end
  return true
end
return Selection
