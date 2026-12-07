-- Narrative composition editor uses the actual Core Stage and Renderer.
local Project=require("engine.project")
local Stage=require("engine.novel_stage")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Camera=require("engine.camera")
local Media=require("editor.media")
local View={};View.__index=View
local function clamp(v)return math.max(0,math.min(1,v))end
function View.new()return setmetatable({},View)end
function View:clear()
  if self.stage then pcall(self.stage.setView,self.stage,{},true) end
  self.stage=nil;self.renderer=nil;self.doc=nil;self.rect=nil
end
function View:draw(c,g,node,r)
  local doc=c:document();local root=c.workspace.storage.root
  if self.doc~=doc or self.revision~=doc.revision or self.node~=node or self.root~=root or not self.stage then
    self:clear()
    local project=Project.decode(doc:encode())
    local stage=Stage.new(Resources.new(Media.backends(g,nil,root)),project:catalog())
    self.stage=stage
    stage:setView(assert(project.manifest.story.nodes[node]).view or {},true)
    self.renderer=Renderer.new(g,stage.resources)
    self.doc=doc;self.revision=doc.revision;self.node=node;self.root=root
  end
  local w,h=r.w,r.h
  self.stage:resize(w,h)
  local camera=Camera.new(w,h)
  function camera:viewport()return r.x,r.y,1 end
  self.renderer:draw(self.stage.scene,camera,w,h)
  self.rect=r
end
function View:hit(x,y)
  local r=self.rect
  if not r or not self.stage or x<r.x or x>r.x+r.w or y<r.y or y>r.y+r.h then return end
  x=x-r.x;y=y-r.y
  local entries=self.renderer:list(self.stage.scene)
  for i=#entries,1,-1 do
    local o=entries[i].object;local e=self.stage.entries[o.id]
    if e and not e.background then
      local t=o.components.transform
      local w,h=e.iw*t.scaleX,e.ih*t.scaleY
      if x>=t.x-w/2 and x<=t.x+w/2 and y>=t.y-h and y<=t.y then return o.id:sub(7) end
    end
  end
end
function View:begin(c,node,x,y)
  if self.doc~=c:document() or self.revision~=self.doc.revision or self.node~=node then return end
  local name=self:hit(x,y);if not name then return end
  local n=c:definition().story.nodes[node]
  for _,a in ipairs(n.view.actors) do if a.id==name then
    local actor={};for k,v in pairs(a) do actor[k]=v end
    return {doc=self.doc,revision=self.revision,node=node,actor=actor,x=x,y=y,w=self.rect.w,h=self.rect.h}
  end end
end
function View.position(d,x,y)
  return clamp((d.actor.x or .5)+(x-d.x)/d.w),clamp((d.actor.y or .85)+(y-d.y)/d.h)
end
function View:commit(c,d,x,y)
  if c:document()~=d.doc or d.doc.revision~=d.revision or c.selection.kind~="node" or c.selection.id~=d.node then return false end
  if x==d.x and y==d.y then return true end
  d.actor.x,d.actor.y=View.position(d,x,y)
  return c:command("setActor",d.node,d.actor)
end
function View:update(dt)if self.stage and self.renderer then self.stage:update(dt)end end
return View
