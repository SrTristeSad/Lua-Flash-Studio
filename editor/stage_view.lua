-- Static editor renderer: reuse validated scene and Core renderer.
local Project=require("engine.project")
local Composition=require("engine.composition")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Camera=require("engine.camera")
local Media=require("editor.media")
local T=require("engine.transform")
local Tools=require("editor.stage_tools")
local View={}
View.__index=View
function View.new() return setmetatable({},View) end
function View:draw(controller,g,v,w,h,gesture,pose)
  local doc=controller:document();local root=controller.workspace.storage.root
  if self.doc~=doc or self.revision~=doc.revision or self.sceneId~=controller.sceneId or self.root~=root then
    self.doc=doc;self.revision=doc.revision;self.sceneId=controller.sceneId;self.root=root
    local backend=Media.backends(g,nil,root)
    -- Clear stale scene and resources even if a new scene fails to build.
    self.scene=nil;self.renderer=nil;self.map=nil;self.atlas=nil;self.poseOriginal=nil
    local project=Project.decode(doc:encode())
    self.scene=project:scene(controller.sceneId)
    self.renderer=Renderer.new(g,Resources.new(backend))
    local cfg=project:sceneConfig(controller.sceneId)
    if cfg.map then local m,a=project:map(cfg.map);self.map=m;self.atlas=self.renderer.resources:atlas(a.path,a.frameWidth,a.frameHeight) end
  end
  if not self.renderer then return end
  for id,values in pairs(self.poseOriginal or {}) do
    local t=self.scene.objects[id].components.transform
    for k,value in pairs(values) do t[k]=value end
  end
  self.poseOriginal={}
  for id,values in pairs(pose or {}) do
    local t=self.scene.objects[id].components.transform;local old={};self.poseOriginal[id]=old
    for k,value in pairs(values) do old[k]=t[k];t[k]=value end
  end
  local clip=v.clip or v
  local camera=Camera.new(clip.w/v.scale,clip.h/v.scale)
  camera.x=(clip.x+clip.w/2-v.x)/v.scale
  camera.y=(clip.y+clip.h/2-v.y)/v.scale
  function camera:viewport() return clip.x,clip.y,v.scale end
  if self.map then
    g.push("all")
    local ok,err=pcall(function()
      g.setScissor(clip.x,clip.y,clip.w,clip.h);g.setColor(1,1,1,1)
      camera:apply(g,clip.w,clip.h);self.map:drawAtlas(g,camera,self.atlas)
    end)
    g.pop();if not ok then error(err,0) end
  end
  local object=gesture and gesture.values and self.scene.objects[gesture.id]
  local t=object and object.components.transform
  local original={}
  if t then for k,value in pairs(gesture.values) do original[k]=t[k];t[k]=value end end
  local ok,err=pcall(self.renderer.draw,self.renderer,self.scene,camera,clip.w,clip.h)
  if t then for k in pairs(gesture.values) do t[k]=original[k] end end
  if not ok then error(err,0) end
end
function View:hit(wx,wy)
  if not self.renderer or not self.scene then return nil end
  local entries=self.renderer:list(self.scene)
  for i=#entries,1,-1 do
    local e=entries[i];local s=e.sprite
    local image=self.renderer.resources.images[s.path]
    if image then
      local w,h=image:getDimensions()
      if s.frameWidth then w,h=s.frameWidth,s.frameHeight end
      if Tools.spriteHit(T.world(self.scene,e.object),s,w,h,wx,wy) then return Composition.owner(e.object.id) end
    end
  end
end
-- Only sprite animation advances; no physics or visual events.
function View:update(dt)
  if not self.scene then return end
  for _,id in ipairs(self.scene.order) do
    local o=self.scene.objects[id];local a=o.components.animation
    if a and self.scene:isEnabled(o) then a:update(dt) end
  end
end
return View
