local T=require("engine.transform")
local Renderer={}
Renderer.__index=Renderer
function Renderer.new(graphics,resources)
  return setmetatable({g=graphics,resources=resources},Renderer)
end
function Renderer:list(scene)
  local entries={}
  for i,id in ipairs(scene.order) do
    local o=scene.objects[id]
    local s=o.components.rig or o.components.sprite
    if s and s.visible~=false and scene:isEnabled(o) then
      entries[#entries+1]={object=o,sprite=s,rig=o.components.rig,index=i,layer=s.layer or 0,z=s.z or 0}
    end
  end
  table.sort(entries,function(a,b)
    if a.layer~=b.layer then return a.layer<b.layer end
    if a.z~=b.z then return a.z<b.z end
    return a.index<b.index
  end)
  return entries
end
function Renderer:draw(scene,camera,w,h)
  local g=self.g
  g.push("all")
  local ok,err=pcall(function()
    local x,y,s=camera:viewport(w,h)
    g.setScissor(x,y,camera.width*s,camera.height*s)
    camera:apply(g,w,h)
    for _,entry in ipairs(self:list(scene)) do
      local o,sprite=entry.object,entry.sprite
      local chain=T.chain(scene,o)
      local image,quad
      if entry.rig then
        -- Rig draws its own ordered attachments in the object transform below.
      elseif sprite.frameWidth then
        local atlas=self.resources:atlas(sprite.path,sprite.frameWidth,sprite.frameHeight)
        local animation=o.components.animation
        local frame=animation and animation:frame() or sprite.frame or 1
        image=atlas.image;quad=assert(atlas.frames[frame],"invalid sprite frame")
      else image=self.resources:image(sprite.path) end
      local iw,ih
      if image then iw,ih=image:getDimensions() end
      if quad then iw,ih=sprite.frameWidth,sprite.frameHeight end
      local c=sprite.color or {1,1,1,1}
      g.push("all")
      local success,failure=pcall(function()
        for i=#chain,1,-1 do
          local p=chain[i]
          g.translate(p.x or 0,p.y or 0);g.rotate(p.rotation or 0);g.scale(p.scaleX or 1,p.scaleY or 1)
        end
        g.setColor(c[1],c[2],c[3],c[4] or 1)
        if entry.rig then entry.rig:draw(g);return end
        local sx,sy=sprite.flipX and -1 or 1,sprite.flipY and -1 or 1
        local px,py=(sprite.pivotX or .5)*iw,(sprite.pivotY or .5)*ih
        if quad then g.draw(image,quad,0,0,0,sx,sy,px,py)
        else g.draw(image,0,0,0,sx,sy,px,py) end
      end)
      g.pop()
      if not success then error(failure,0) end
    end
  end)
  g.pop()
  if not ok then error(err,0) end
end
return Renderer
