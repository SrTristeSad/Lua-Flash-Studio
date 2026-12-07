-- Provisional desktop UI implemented with LÖVE primitives. No engine changes.
local Text=require("engine.text")
local StageView=require("editor.stage_view")
local Tools=require("editor.stage_tools")
local Shell={}
Shell.__index=Shell
local colors={bg={.075,.09,.12},panel={.12,.145,.18},bar={.15,.18,.23},button={.21,.25,.31},
  selected={.18,.38,.55},text={.92,.94,.97},muted={.65,.7,.77},accent={.36,.76,.88},stage={.095,.11,.14}}
local function inside(r,x,y) return r and x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function Shell.new(controller,options)
  return setmetatable({c=controller,g=options.graphics,font=options.font,options=options,
    stageView=StageView.new(),zoom=1,panX=0,panY=0,tool="move",snap=false,width=options.width or 960,height=options.height or 540,tab="scene",offset=0,hits={},closed=false},Shell)
end
function Shell:resize(w,h)
  if self.closed then return end
  self.width=w;self.height=h;self.drag=nil;self.pan=nil;self.hits={}
  if self.c.preview.player then self.c.preview.player:resize(w,h) end
end
function Shell:_fill(r,color)
  local g=self.g;g.setColor(colors[color]);g.rectangle("fill",r.x,r.y,r.w,r.h)
end
function Shell:_text(t,x,y,color)
  self.g.setColor(colors[color or "text"]);self.g.print(tostring(t),x,y)
end
function Shell:_button(r,label,fn,active)
  self:_fill(r,active and "selected" or "button")
  self.g.setColor(colors.text);self.g.printf(label,r.x+2,r.y+4,math.max(1,r.w-4),"center")
  self.hits[#self.hits+1]={r=r,fn=fn}
end
function Shell:_prompt(label,value,apply)
  self.modal={label=label,value=tostring(value or ""),apply=apply}
end
function Shell:_setTab(tab) self.tab=tab;self.offset=0 end
function Shell:_new(kind)
  self:_prompt("Project ID (local workspace)",kind.."_project",function(id)
    self.c:create(id,id,kind);self:_setTab(kind=="scene" and "scene" or "node")
  end)
end
function Shell:_preview()
  local o={}
  for k,v in pairs(self.options) do o[k]=v end
  o.width=self.width;o.height=self.height
  self.c:startPreview(o)
end
function Shell:_toolbar()
  local items={
    {"New 2D",function()self:_new("scene")end},{"New VN",function()self:_new("story")end},
    {"Open",function()
      if self.c.store then
        local list=self.c.store:list()
        self.c.status=#list>0 and ("Projects: "..table.concat(list,", ")) or "No saved projects"
        self:_prompt("Open project ID",list[1] or "",function(id)self.c:open(id)end)
      else self.c:open() end
    end},{"Save",function()self.c:save()end},
    {"Undo",function()self.c:history(false)end},{"Redo",function()self.c:history(true)end},
    {"Play",function()self:_preview()end}
  }
  self:_fill(rect(0,0,self.width,64),"bar")
  local d=self.c:document();local def=self.c:definition()
  self:_text("Lua-Flash Studio 0.5  |  "..(def and def.title or "No project")..(d and d:isDirty() and " *" or ""),10,5)
  local bw=math.min(85,(self.width-16)/#items-4)
  for i,v in ipairs(items) do self:_button(rect(8+(i-1)*(bw+4),30,bw,27),v[1],v[2]) end
end
function Shell:_browser(r)
  self:_fill(r,"panel")
  local tabs={{"scene","Scenes"},{"object","Objects"},{"asset","Assets"},{"node","Story"}}
  local bw=r.w/4
  for i,t in ipairs(tabs) do self:_button(rect(r.x+(i-1)*bw,r.y,bw-1,27),t[2],function()self:_setTab(t[1])end,self.tab==t[1]) end
  local add
  if self.tab=="scene" then add=function() self:_prompt("Scene ID","scene",function(id)
    if self.c:command("addScene",id) then self.c:select("scene",id) end
  end) end
  elseif self.tab=="object" then add=function() self.c:addObject() end
  elseif self.tab=="asset" then add=function() self.c.status="Drop PNG/JPG/OGG/WAV/MP3 into the window" end end
  if add then self:_button(rect(r.x+6,r.y+32,r.w-12,26),self.tab=="asset" and "Import (drop file)" or "+ Add",add) end
  local rows=self.c:rows(self.tab)
  local top=r.y+64
  local count=math.max(0,math.floor((r.y+r.h-top)/24))
  self.offset=math.max(0,math.min(self.offset,math.max(0,#rows-count)))
  self.g.setScissor(r.x,top,r.w,math.max(0,r.y+r.h-top))
  for i=self.offset+1,math.min(#rows,self.offset+count) do
    local row=rows[i];local y=top+(i-self.offset-1)*24
    local selected=self.c.selection.kind==self.tab and self.c.selection.id==row.id
    local rr=rect(r.x+4,y,r.w-8,23)
    if selected then self:_fill(rr,"selected") end
    self:_text(row.id,r.x+9+math.min(6,row.depth or 0)*10,y+3)
    local name,kind=row.id,self.tab
    self.hits[#self.hits+1]={r=rr,fn=function()self.c:select(kind,name,self.c.sceneId)end}
  end
  self.g.setScissor()
end
function Shell:_inspector(r)
  self:_fill(r,"panel");self:_text("Inspector",r.x+8,r.y+8)
  local s=self.c.selection;local o=self.c:selectedObject();local def=self.c:definition()
  local y=r.y+34
  local function button(label,fn)
    local height=math.min(26,math.max(18,math.floor((r.h-65)/9)-3))
    if y+height<=r.y+r.h then self:_button(rect(r.x+8,y,r.w-16,height),label,fn) end
    y=y+height+3
  end
  if o then
    self:_text(o.id,r.x+8,y,"accent");y=y+24
    for _,k in ipairs({"x","y","rotation","scaleX","scaleY"}) do
      local value=(o.transform or {})[k] or ((k=="scaleX" or k=="scaleY") and 1 or 0)
      button(k..": "..string.format("%.3f",value),function()
        self:_prompt(k,value,function(text)
          local n=tonumber(text)
          if n then self.c:command("setTransform",s.scene,s.id,{[k]=n}) else self.c.status="Invalid number" end
        end)
      end)
    end
    button(o.enabled==false and "Enable" or "Disable",function()self.c:command("setEnabled",s.scene,s.id,o.enabled==false)end)
    button("Sprite",function() self:_prompt("Image/atlas asset ID (empty removes)",o.sprite and o.sprite.asset or "",function(id)
      self.c:command("setSprite",s.scene,s.id,id~="" and {asset=id} or nil)
    end)end)
    button("Rename",function() self:_prompt("Object ID",o.id,function(id)
      local scene,old=s.scene,s.id
      if self.c:command("renameObject",scene,old,id) then self.c:select("object",id,scene) end
    end)end)
    button("Delete",function()self.c:command("removeObject",s.scene,s.id,false)end)
  elseif def and s.kind=="scene" and def.scenes[s.id] then
    self:_text(s.id,r.x+8,y,"accent");y=y+24
    button("Set as entry",function()self.c:command("setEntry","scene",s.id)end)
    button("Rename",function()self:_prompt("Scene ID",s.id,function(id)
      local old=s.id;if self.c:command("renameScene",old,id) then self.c:select("scene",id)end
    end)end)
    button("Delete",function()self.c:command("removeScene",s.id)end)
  elseif def and s.kind=="asset" and def.assets[s.id] then
    self:_text(s.id,r.x+8,y,"accent");y=y+24
    self.g.setColor(colors.muted);self.g.printf(def.assets[s.id].path,r.x+8,y,r.w-16);y=y+48
    button("Unregister",function()self.c:command("removeAsset",s.id)end)
  elseif def and s.kind=="node" and def.story and def.story.nodes[s.id] then
    local n=def.story.nodes[s.id];self:_text(n.kind,r.x+8,y,"accent");y=y+25
    self.g.setColor(colors.muted);self.g.printf(n.text or s.id,r.x+8,y,r.w-16)
  else self:_text("Select an item",r.x+8,y,"muted") end
end
function Shell:_viewport(r)
  self:_fill(r,"stage")
  local d=self.c:definition();local s=d and d.scenes[self.c.sceneId]
  self.view=nil;self.markers={}
  if not s then
    self.g.setColor(colors.muted);self.g.printf("Select or create a 2D scene.\nNarrative preview: Play.",r.x+10,r.y+r.h/2,r.w-20,"center")
    return
  end
  local cfg=s.config or {};local w,h=cfg.width or 640,cfg.height or 360
  if self.viewDoc~=self.c:document() or self.viewScene~=self.c.sceneId then
    self.zoom=1;self.panX=0;self.panY=0
    self.viewDoc=self.c:document();self.viewScene=self.c.sceneId;self.drag=nil
  end
  local view=Tools.view(r,w,h,self.zoom,self.panX,self.panY)
  if not view then return end
  local scale=view.scale
  self.view=view
  local clip=view.clip
  self.g.setScissor(clip.x,clip.y,clip.w,clip.h)
  self:_fill(view,"bg")
  self.g.setColor(colors.bar)
  local step=math.max(32,math.ceil(20/scale/32)*32)
  local x0,y0=Tools.world(view,clip.x,clip.y)
  local x1,y1=Tools.world(view,clip.x+clip.w,clip.y+clip.h)
  for x=math.max(0,math.ceil(x0/step)*step),math.min(w,x1),step do self.g.line(view.x+x*scale,view.y,view.x+x*scale,view.y+view.h) end
  for y=math.max(0,math.ceil(y0/step)*step),math.min(h,y1),step do self.g.line(view.x,view.y+y*scale,view.x+view.w,view.y+y*scale) end
  local rendered,reason=pcall(self.stageView.draw,self.stageView,self.c,self.g,view,w,h)
  if not rendered then self.c.status="Viewport: "..tostring(reason) end
  self.g.setScissor(clip.x,clip.y,clip.w,clip.h)
  local objects=self.c:worldObjects()
  for _,o in ipairs(objects) do
    local x,y=view.x+o.matrix.tx*scale,view.y+o.matrix.ty*scale
    if self.drag and self.drag.id==o.id and self.drag.mode=="move" then x=self.drag.previewX or x;y=self.drag.previewY or y end
    local selected=self.c.selection.kind=="object" and self.c.selection.id==o.id
    self.g.setColor(colors[selected and "accent" or o.enabled and "muted" or "button"])
    self.g.rectangle("line",x-8,y-8,16,16);self.g.line(x-12,y,x+12,y);self.g.line(x,y-12,x,y+12)
    self:_text(o.id,x+12,y-8,selected and "accent" or "muted")
    self.markers[#self.markers+1]={id=o.id,x=x,y=y}
  end
  self.g.setScissor()
  local items={{"Move","move"},{"Rotate","rotate"},{"Scale","scale"},{"Snap","snap"},{"Fit","fit"}}
  local bw=math.min(60,(r.w-8)/#items-2)
  for i,t in ipairs(items) do
    local mode=t[2]
    self:_button(rect(r.x+4+(i-1)*(bw+2),r.y+1,bw,24),t[1],function()
      if mode=="snap" then self.snap=not self.snap
      elseif mode=="fit" then self.zoom=1;self.panX=0;self.panY=0
      else self.tool=mode end
    end,self.tool==mode or (mode=="snap" and self.snap))
  end
end
function Shell:draw()
  if self.closed then return end
  if self.c.preview.player then self.c.preview.player:draw();return end
  local g=self.g;self.hits={};g.push("all")
  local ok,err=pcall(function()
    g.origin();g.setScissor();g.setFont(self.font);g.clear(colors.bg)
    local w,h=self.width,self.height
    if w<640 or h<400 then self.view=nil;self.markers={};self:_text("Resize window to at least 640 x 400",8,8);return end
    self:_toolbar()
    local side=math.floor(math.min(240,w*.26));local inspector=math.floor(math.min(240,w*.25))
    self.browser=rect(0,64,side,h-88)
    local stage=rect(side+4,64,w-side-inspector-8,h-88)
    self:_browser(self.browser);self:_viewport(stage);self:_inspector(rect(w-inspector,64,inspector,h-88))
    self:_fill(rect(0,h-24,w,24),"bar")
    self:_text(self.c.status,8,h-21,"muted")
    if self.modal then
      self.hits={}
      local m=rect(w/2-190,h/2-64,380,128)
      self:_fill(m,"bar");self:_text(self.modal.label,m.x+12,m.y+10)
      self:_fill(rect(m.x+12,m.y+40,m.w-24,30),"bg")
      g.setScissor(m.x+12,m.y+40,m.w-24,30);self:_text(self.modal.value,m.x+16,m.y+46);g.setScissor()
      self:_button(rect(m.x+12,m.y+84,170,28),"Cancel",function()self.modal=nil end)
      self:_button(rect(m.x+198,m.y+84,170,28),"Apply",function()self:_apply()end)
    end
  end)
  g.pop();if not ok then error(err,0) end
end
function Shell:importFile(filename,bytes)
  if self.closed or self.modal or self.c.preview.player or not self.c:document() then return false end
  local ext=filename:match("%.([A-Za-z0-9]+)$")
  if not ext or not self.options.mediaAdapter then self.c.status="Unsupported import";return false end
  local name=filename:match("[^/\\\\]+$") or filename
  name=name:gsub("%.[^.]+$",""):gsub("[^A-Za-z0-9_%-]","_"):sub(1,64)
  self:_prompt("Asset ID",name,function(id)
    local function finish(options)
      local adapter=self.options.mediaAdapter(self.c.workspace.storage)
      if self.c:importAsset(id,ext,bytes,adapter,options) then self:_setTab("asset");self.c:select("asset",id) end
    end
    local kind=ext:lower()
    if kind=="png" or kind=="jpg" or kind=="jpeg" then
      self:_prompt("Atlas frame W x H (empty = image)","",function(value)
        if value=="" then finish();return end
        local fw,fh=value:match("^(%d+)%s*[xX]%s*(%d+)$")
        if not fw then self.c.status="Use WIDTH x HEIGHT";return end
        finish({frameWidth=tonumber(fw),frameHeight=tonumber(fh)})
      end)
    else finish() end
  end)
  return true
end
function Shell:_apply()
  local m=self.modal;if not m then return end
  self.modal=nil
  local ok,err=pcall(m.apply,m.value)
  if not ok then self.c.status=tostring(err) end
end
function Shell:textinput(text)
  if self.closed then return end
  if self.c.preview.player then return self.c.preview.player:dispatch("textinput",text) end
  if self.modal and #self.modal.value+#text<=256 then self.modal.value=self.modal.value..text end
end
function Shell:keypressed(key,ctrl,shift)
  if self.closed then return end
  if self.c.preview.player then
    if key=="escape" then return self.c:stopPreview() end
    return self.c.preview.player:dispatch("keypressed",key)
  end
  if self.modal then
    if key=="escape" then self.modal=nil
    elseif key=="return" then self:_apply()
    elseif ctrl and key=="a" then self.modal.value=""
    elseif key=="backspace" then
      local ends=Text.ends(self.modal.value);self.modal.value=self.modal.value:sub(1,ends[#ends-1] or 0)
    end
    return
  end
  if ctrl and key=="s" then return self.c:save()
  elseif ctrl and key=="z" then return self.c:history(shift==true)
  elseif ctrl and key=="y" then return self.c:history(true)
  elseif key=="f6" then return self:_preview()
  elseif key=="escape" then self.drag=nil;self.pan=nil
  elseif key=="g" then self.tool="move"
  elseif key=="r" then self.tool="rotate"
  elseif key=="s" and not ctrl then self.tool="scale" end
end
function Shell:pointer(phase,x,y,button)
  if self.closed then return end
  if self.c.preview.player then return self.c.preview.player:dispatch("pointer","mouse",button,phase,x,y,self.width,self.height) end
  local v=self.view
  if button==3 then
    if phase=="down" and not self.modal and v and inside(v.clip,x,y) then self.pan={x=x,y=y,px=self.panX,py=self.panY}
    elseif phase=="move" and self.pan then self.panX=self.pan.px+x-self.pan.x;self.panY=self.pan.py+y-self.pan.y
    elseif phase=="up" then self.pan=nil end
    return
  end
  if button~=1 then return end
  if phase=="down" then
    for i=#self.hits,1,-1 do local hit=self.hits[i];if inside(hit.r,x,y) then hit.fn();return end end
    if not self.modal and v and inside(v.clip,x,y) then
      local wx,wy=Tools.world(v,x,y)
      local id
      -- Selected origin and empty objects remain selectable; sprites use actual transformed bounds.
      for i=#self.markers,1,-1 do local m=self.markers[i]
        if math.abs(x-m.x)<=12 and math.abs(y-m.y)<=12 then id=m.id;break end
      end
      id=id or self.stageView:hit(wx,wy)
      if id and self.c:select("object",id,self.c.sceneId) then
        local o=self.c:selectedObject()
        local _,byId=self.c:worldObjects()
        local parent=o.parent and byId[o.parent].matrix
        local d,err=Tools.begin(self.tool,o,parent,wx,wy)
        if d then d.revision=self.c:document().revision;d.doc=self.c:document();d.scene=self.c.sceneId;self.drag=d
        else self.c.status=err end
      else self.c.selection:clear() end
    end
  elseif self.drag and v and phase=="move" then
    local d=self.drag;local wx,wy=Tools.world(v,x,y)
    local values=Tools.change(d,wx,wy,self.snap)
    if values and values.x then
      local px,py=values.x,values.y
      if d.parent then
        px=d.parent.a*values.x+d.parent.c*values.y+d.parent.tx
        py=d.parent.b*values.x+d.parent.d*values.y+d.parent.ty
      end
      d.previewX=v.x+px*v.scale;d.previewY=v.y+py*v.scale
    end
  elseif self.drag and phase=="up" then
    local d=self.drag;self.drag=nil
    if v and self.c:document()==d.doc and d.doc.revision==d.revision and self.c.sceneId==d.scene then
      local wx,wy=Tools.world(v,x,y)
      local values=Tools.change(d,wx,wy,self.snap)
      if values then self.c:command("setTransform",d.scene,d.id,values) end
    end
  end
end
function Shell:wheel(y,x,mouseY)
  if self.closed then return end
  if self.c.preview.player then return self.c.preview.player:dispatch("wheelmoved",0,y) end
  if self.modal or self.drag or self.pan then return end
  if x and self.view and inside(self.view.clip,x,mouseY) then
    self.zoom,self.panX,self.panY=Tools.zoom(self.view,self.zoom,self.panX,self.panY,y,x,mouseY)
  else self.offset=math.max(0,self.offset-math.floor(y*3)) end
end
function Shell:update(dt)
  if not self.closed and self.c.preview.player then self.c.preview.player:update(dt) end
end
function Shell:quit()
  if self.closed then return false end
  local d=self.c:document()
  if d and d:isDirty() then
    self.c.status="Unsaved changes. Save first, or confirm discard."
    self:_prompt("Type DISCARD to quit without saving","",function(text)
      if text=="DISCARD" then self.c:stopPreview();self.closed=true;self.options.quit() end
    end)
    if self.c.preview.player then self.c:stopPreview() end
    return true
  end
  self.c:stopPreview();self.closed=true;return false
end
return Shell
