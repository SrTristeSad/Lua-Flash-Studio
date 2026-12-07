-- Static editor renderer: reuse validated scene and Core renderer.
local Project=require("engine.project")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Camera=require("engine.camera")
local Media=require("editor.media")
local View={}
View.__index=View
function View.new() return setmetatable({},View) end
function View:draw(controller,g,v,w,h)
  local doc=controller:document();local root=controller.workspace.storage.root
  if self.doc~=doc or self.revision~=doc.revision or self.sceneId~=controller.sceneId or self.root~=root then
    self.doc=doc;self.revision=doc.revision;self.sceneId=controller.sceneId;self.root=root
    local backend=Media.backends(g,nil,root)
    -- Clear stale scene and resources even if a new scene fails to build.
    self.scene=nil;self.renderer=nil
    local project=Project.decode(doc:encode())
    self.scene=project:scene(controller.sceneId)
    self.renderer=Renderer.new(g,Resources.new(backend))
  end
  if not self.renderer then return end
  local camera=Camera.new(w,h)
  -- Core renderer expects full-screen viewport; adapt viewport origin.
  function camera:viewport() return v.x,v.y,v.scale end
  self.renderer:draw(self.scene,camera,v.w,v.h)
end
return View
