local Bus = require("engine.events")
local Scene = {}
Scene.__index = Scene
function Scene.new(id)
  assert(type(id) == "string" and id ~= "", "invalid scene id")
  return setmetatable({id=id, objects={}, order={}, events=Bus.new()}, Scene)
end
function Scene:add(id, parent)
  assert(type(id)=="string" and id~="" and not self.objects[id], "invalid or duplicate object")
  assert(not parent or self.objects[parent], "unknown parent")
  local object = {id=id,parent=parent,enabled=true,components={transform={x=0,y=0,rotation=0,scaleX=1,scaleY=1}},componentOrder={"transform"}}
  self.objects[id]=object
  self.order[#self.order+1]=id
  self.events:emit("object.added",object)
  return object
end
function Scene:attach(id, name, component)
  local object=assert(self.objects[id],"unknown object")
  assert(type(name)=="string" and type(component)=="table" and not object.components[name],"invalid or duplicate component")
  object.components[name]=component
  object.componentOrder[#object.componentOrder+1]=name
  self.events:emit("component.added",object,name,component)
  return component
end
function Scene:remove(id)
  if not self.objects[id] then return false end
  local children={}
  for _,other in ipairs(self.order) do
    if self.objects[other].parent==id then children[#children+1]=other end
  end
  for _,child in ipairs(children) do self:remove(child) end
  local object=self.objects[id]
  self.objects[id]=nil
  for i,v in ipairs(self.order) do if v==id then table.remove(self.order,i);break end end
  self.events:emit("object.removed",object)
  return true
end
function Scene:isEnabled(object)
  while object do
    if not object.enabled then return false end
    object=object.parent and self.objects[object.parent] or nil
  end
  return true
end
function Scene:update(dt)
  local snapshot={}
  for i,id in ipairs(self.order) do snapshot[i]=self.objects[id] end
  for _,object in ipairs(snapshot) do
    if self.objects[object.id]==object and self:isEnabled(object) then
      local names={}
      for i,n in ipairs(object.componentOrder) do names[i]=n end
      for _,name in ipairs(names) do
        if self.objects[object.id]~=object or not self:isEnabled(object) then break end
        local c=object.components[name]
        if c and c.update then c:update(dt,object,self) end
      end
    end
  end
  if self.physics then self.physics:update(dt) end
  if self.logic then self.logic:emit("update");self.logic:flush() end
end
return Scene
