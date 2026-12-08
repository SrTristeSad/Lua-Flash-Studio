-- Provisional desktop UI implemented with LÖVE primitives. No engine changes.
local Text=require("engine.text")
local StageView=require("editor.stage_view")
local Tools=require("editor.stage_tools")
local Frames=require("editor.frame_sequence")
local Media=require("editor.media")
local Story=require("editor.story_commands")
local StoryStage=require("editor.story_stage")
local Graph=require("editor.story_graph")
local Timeline=require("editor.sprite_timeline")
local Resources=require("engine.resources")
local Buffer=require("editor.text_buffer")
local Data=require("engine.game_data")
local Theme=require("engine.novel_theme")
local Region=require("engine.activity_region")
local Brush=require("editor.map_brush")
local Shell={}
Shell.__index=Shell
local colors={bg={.075,.09,.12},panel={.12,.145,.18},bar={.15,.18,.23},button={.21,.25,.31},
  selected={.34,.25,.56},text={.94,.94,.98},muted={.66,.66,.75},accent={.76,.63,.98},stage={.095,.11,.14}}
local function inside(r,x,y) return r and x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function Shell.new(controller,options)
  return setmetatable({c=controller,g=options.graphics,font=options.font,options=options,
    stageView=StageView.new(),storyStage=StoryStage.new(),storyMode="stage",timeline=Timeline.new(),zoom=1,panX=0,panY=0,tool="move",snap=false,inspectorOffset=0,animate=false,width=options.width or 960,height=options.height or 540,tab="scene",screen="editor",advanced=false,offset=0,hits={},closed=false},Shell)
end
function Shell:resize(w,h)
  if self.closed then return end
  self.width=w;self.height=h;self.drag=nil;self.pan=nil;self.hits={};self.storyDrag=nil;self.regionDrag=nil;self.mapStroke=nil;self.mapPan=nil
  if self.c.preview.player then self.c.preview.player:resize(w,h) end
end
function Shell:_fill(r,color)
  local g=self.g;g.setColor(colors[color]);g.rectangle("fill",r.x,r.y,r.w,r.h)
end
function Shell:_text(t,x,y,color)
  self.g.setColor(colors[color or "text"]);self.g.print(tostring(t),x,y)
end
function Shell:_button(r,label,fn,active)
  local g=self.g;g.setColor(colors[active and "selected" or "button"]);g.rectangle("fill",r.x,r.y,r.w,r.h,5,5)
  g.setColor(colors.text);g.printf(label,r.x+3,r.y+math.max(2,(r.h-self.font:getHeight())/2),math.max(1,r.w-6),"center")
  self.hits[#self.hits+1]={r=r,fn=fn}
end
function Shell:_prompt(label,value,apply,multiline)
  self.modal=Buffer.new(tostring(value or ""),multiline and 65536 or 256)
  self.modal.label=label;self.modal.apply=apply;self.modal.multiline=multiline==true
end
function Shell:_setTab(tab) self.objectListRect=nil;self.dialogueForm=nil;self.elementPicker=nil;self.screen="editor";self.tab=tab;self.mapStroke=nil;self.mapPan=nil;self.regionMode=nil;self.regionDrag=nil;self.eventOffset=0;self.eventRule=nil;self.offset=0;self.drag=nil;self.pan=nil;self.storyDrag=nil;self.storyPicker=nil;self.graphPan=nil;self.graphLink=nil;if tab~="node" then self.storyStage:clear() end end
function Shell:_new(kind)
  self:_prompt("Project ID (local workspace)",kind.."_project",function(id)
    if self.c:create(id,id,kind) then self:goHome() end
  end)
end
function Shell:_preview(selected)
  local o={}
  for k,v in pairs(self.options) do o[k]=v end
  o.width=self.width;o.height=self.height
  if selected then
    if self.tab=="node" and self.c.selection.kind=="node" then o.storyStart=self.c.selection.id
    elseif self.c.sceneId and self.tab~="node" then o.entryScene=self.c.sceneId
    else self.c.status="Select a story node or 2D scene";return end
  end
  self.c:startPreview(o)
end
function Shell:_toolbar()
  local items={
    {"New VN",function()self:_new("story")end},{"New 2D",function()self:_new("scene")end},
    {"Open",function()
      if self.c.store then
        local list=self.c.store:list()
        self.c.status=#list>0 and ("Projects: "..table.concat(list,", ")) or "No saved projects"
        self:_prompt("Open project ID",list[1] or "",function(id)self.c:open(id)end)
      else self.c:open() end
    end},{"Save",function()self.c:save()end},
    {"Undo",function()self.c:history(false)end},{"Redo",function()self.c:history(true)end},
    {"Play",function()self:_preview()end},{"Test here",function()self:_preview(true)end}
  }
  self:_fill(rect(0,0,self.width,64),"bar")
  local d=self.c:document();local def=self.c:definition()
  self:_text("Lua-Flash Studio 0.25  |  "..(def and def.title or "No project")..(d and d:isDirty() and " *" or ""),10,5)
  local bw=math.min(85,(self.width-16)/#items-4)
  for i,v in ipairs(items) do self:_button(rect(8+(i-1)*(bw+4),30,bw,27),v[1],v[2]) end
end
function Shell:_browser(r)
  self:_fill(r,"panel")
  local tabs={{"scene","Cenas"},{"object","Obj."},{"asset","Arq."},{"animation","Anim."},{"node","VN"}}
  local bw=r.w/#tabs
  for i,t in ipairs(tabs) do self:_button(rect(r.x+(i-1)*bw,r.y,bw-1,27),t[2],function()self:_setTab(t[1])end,self.tab==t[1]) end
  local add
  if self.tab=="scene" then add=function() self:_prompt("Scene ID","scene",function(id)
    if self.c:command("addScene",id) then self.c:select("scene",id) end
  end) end
  elseif self.tab=="object" then add=function() self.c:addObject() end
  elseif self.tab=="asset" then add=function() self.c.status="Drop PNG/JPG/OGG/WAV/MP3 into the window" end
  elseif self.tab=="animation" then add=function() self:_newAnimation() end
  elseif self.tab=="node" then add=function()
    local d=self.c:definition();if not d then return end
    if not d.story then self.c:command("createStory");return end
    self:_prompt("Node ID","node",function(id)if self.c:command("addNode",id) then self.c:select("node",id) end end)
  end end
  if add then self:_button(rect(r.x+6,r.y+32,r.w-12,26),self.tab=="asset" and "Import (drop file)" or "+ Add",add) end
  local extra=self.tab=="object" and self.c.sceneId~=nil
  if extra then self:_button(rect(r.x+6,r.y+62,r.w-12,26),"+ Instance",function()
    self:_prompt("Source scene ID","",function(source)
      self:_prompt("Instance ID","instance",function(name)
        local scene=self.c.sceneId
        if self.c:command("addSceneInstance",scene,name,source) then self.c:select("object",name,scene) end
      end)
    end)
  end) end
  local rowKind=(self.tab=="event" or self.tab=="map") and "scene" or self.tab
  local rows=self.c:rows(rowKind)
  local top=r.y+(extra and 94 or 64)
  local count=math.max(0,math.floor((r.y+r.h-top)/24))
  self.offset=math.max(0,math.min(self.offset,math.max(0,#rows-count)))
  self.g.setScissor(r.x,top,r.w,math.max(0,r.y+r.h-top))
  for i=self.offset+1,math.min(#rows,self.offset+count) do
    local row=rows[i];local y=top+(i-self.offset-1)*24
    local selected=self.c.selection.kind==rowKind and self.c.selection.id==row.id
    local rr=rect(r.x+4,y,r.w-8,23)
    if selected then self:_fill(rr,"selected") end
    self:_text(row.id,r.x+9+math.min(6,row.depth or 0)*10,y+3)
    local name,kind=row.id,rowKind
    self.hits[#self.hits+1]={r=rr,fn=function()self.c:select(kind,name,self.c.sceneId)end}
  end
  self.g.setScissor()
end
function Shell:_inspector(r)
  self:_fill(r,"panel");self:_text("Propriedades",r.x+8,r.y+8)
  local s=self.c.selection;local o=self.c:selectedObject();local def=self.c:definition()
  local key=(s.kind or "")..":"..(s.scene or "")..":"..(s.id or "")
  if self.inspectorKey~=key then self.inspectorOffset=0;self.inspectorKey=key end
  local top=r.y+32
  self.inspectorRect=rect(r.x,top,r.w,r.h-32)
  self.g.setScissor(r.x,top,r.w,r.h-32)
  local y=top-self.inspectorOffset
  local function button(label,fn)
    if y>=top and y+26<=r.y+r.h then self:_button(rect(r.x+8,y,r.w-16,26),label,fn) end
    y=y+31
  end
  local function number(label,value,fn)
    button(label..": "..tostring(value),function()self:_prompt(label,value,function(text)
      local n=tonumber(text);if n then fn(n) else self.c.status="Invalid number" end
    end)end)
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
    if o.instance then
      button("Instance: "..o.instance,function()
        self:_prompt("Source scene ID",o.instance,function(v)self.c:command("setSceneInstance",s.scene,s.id,v)end)
      end)
      button("Edit source scene",function()self.c:select("scene",o.instance);self:_setTab("object")end)
    else
      button("Sprite",function() self:_prompt("Image/atlas asset ID (empty removes)",o.sprite and o.sprite.asset or "",function(id)
        self.c:command("setSprite",s.scene,s.id,id~="" and {asset=id} or nil)
      end)end)
    end
    button("Parent",function()self:_prompt("Parent ID (empty = root)",o.parent or "",function(v)
      self.c:command("setParent",s.scene,s.id,v~="" and v or nil)
    end)end)
    if o.sprite then
      local sp=o.sprite
      for _,k in ipairs({"layer","z","pivotX","pivotY"}) do
        local key=k;local default=(k=="pivotX" or k=="pivotY") and .5 or 0
        number(k,sp[k] or default,function(v)self.c:command("patchSprite",s.scene,s.id,{[key]=v})end)
      end
      for _,k in ipairs({"flipX","flipY"}) do
        local key=k;button(k..": "..tostring(sp[k]==true),function()
          self.c:command("patchSprite",s.scene,s.id,{[key]=not sp[key]})
        end)
      end
      local asset=def.assets[sp.asset]
      if asset and asset.kind=="atlas" then
        number("Frame",sp.frame or 1,function(v)
          local count=self:_atlasCount(sp.asset)
          if v%1==0 and v>=1 and v<=count then self.c:command("setFrame",s.scene,s.id,v)
          else self.c.status="Frame outside atlas" end
        end)
        button("Animation: "..(sp.animation or "none"),function()
          self:_prompt("Animation ID (empty = none)",sp.animation or "",function(v)
            self.c:command("setAnimation",s.scene,s.id,v~="" and v or nil)
          end)
        end)
      end
    end
    local cfg=def.scenes[s.scene].config or {};local body=(cfg.bodies or {})[s.id]
    if def.cinematics and def.cinematics[s.scene] then
      -- Cinematic compositions use visual nodes only.
    elseif not body then
      button("+ Physics body",function()self.c:command("setBody",s.scene,s.id,{kind="dynamic",shape="box",width=32,height=32})end)
    else
      button("Body: "..(body.kind or "dynamic"),function()self:_prompt("dynamic / static / kinematic",body.kind or "dynamic",function(v)
        self.c:command("patchBody",s.scene,s.id,{kind=v})
      end)end)
      button("Shape: "..(body.shape or "box"),function()
        self.c:command("patchBody",s.scene,s.id,{shape=body.shape=="circle" and "box" or "circle"})
      end)
      local fields=body.shape=="circle" and {{"radius",16}} or {{"width",32},{"height",32}}
      for _,p in ipairs({{"density",1},{"friction",.3},{"restitution",0},{"gravityScale",1},{"linearDamping",0},{"angularDamping",0}}) do fields[#fields+1]=p end
      for _,p in ipairs(fields) do local k=p[1]
        number(k,body[k] or p[2],function(v)self.c:command("patchBody",s.scene,s.id,{[k]=v})end)
      end
      for _,k in ipairs({"sensor","fixedRotation","bullet"}) do local key=k
        button(k..": "..tostring(body[k]==true),function()self.c:command("patchBody",s.scene,s.id,{[key]=not body[key]})end)
      end
      button("Remove body",function()self.c:command("setBody",s.scene,s.id,nil)end)
    end
    button("Rename",function() self:_prompt("Object ID",o.id,function(id)
      local scene,old=s.scene,s.id
      if self.c:command("renameObject",scene,old,id) then self.c:select("object",id,scene) end
    end)end)
    button("Delete",function()self.c:command("removeObject",s.scene,s.id,false)end)
  elseif def and s.kind=="scene" and def.scenes[s.id] then
    self:_text(s.id,r.x+8,y,"accent");y=y+24
    local cfg=def.scenes[s.id].config or {}
    number("Width",cfg.width or 640,function(v)self.c:command("setSceneDimensions",s.id,v,cfg.height or 360)end)
    number("Height",cfg.height or 360,function(v)self.c:command("setSceneDimensions",s.id,cfg.width or 640,v)end)
    if not (def.cinematics and def.cinematics[s.id]) then
    local physics=cfg.physics or {}
    number("Gravity X",physics.gravityX or 0,function(v)self.c:command("setGravity",s.id,v,physics.gravityY or 980)end)
    number("Gravity Y",physics.gravityY or 980,function(v)self.c:command("setGravity",s.id,physics.gravityX or 0,v)end)
    button("Tilemap editor",function()self:_setTab("map")end)
    button("Events / logic",function()self:_setTab("event")end)
    button("Set as entry",function()self.c:command("setEntry","scene",s.id)end)
    end
    button("Rename",function()self:_prompt("Scene ID",s.id,function(id)
      local old=s.id;if self.c:command("renameScene",old,id) then self.c:select("scene",id)end
    end)end)
    button("Delete",function()self.c:command("removeScene",s.id)end)
  elseif def and s.kind=="asset" and def.assets[s.id] then
    self:_text(s.id,r.x+8,y,"accent");y=y+24
    self.g.setColor(colors.muted);self.g.printf(def.assets[s.id].path,r.x+8,y,r.w-16);y=y+48
    button("Unregister",function()self.c:command("removeAsset",s.id)end)
  elseif def and s.kind=="animation" and def.animations[s.id] then
    local a=def.animations[s.id]
    button("Add / edit clip",function()self:_prompt("Clip ID",a.initial,function(name)
      self:_clipPrompt(a.asset,a.clips[name],function(clip)self.c:command("setAnimationClip",s.id,name,clip)end)
    end)end)
    local names={};for k in pairs(a.clips) do names[#names+1]=k end;table.sort(names)
    for _,name in ipairs(names) do local clipName=name;local clip=a.clips[name]
      button((name==a.initial and "* " or "")..name.." ("..#clip.frames..")",function()
        local ok,err=pcall(self._clipPrompt,self,a.asset,clip,function(v)self.c:command("setAnimationClip",s.id,clipName,v)end)
        if not ok then self.c.status=tostring(err) end
      end)
    end
    button("Initial clip",function()self:_prompt("Clip ID",a.initial,function(v)self.c:command("setInitialClip",s.id,v)end)end)
    button("Remove clip",function()self:_prompt("Clip ID","",function(v)self.c:command("removeAnimationClip",s.id,v)end)end)
    button("Remove animation",function()self.c:command("removeAnimation",s.id)end)
  elseif def and s.kind=="node" and def.story and def.story.nodes[s.id] then
    self:_storyInspector(button,s.id,def.story.nodes[s.id],def)
  else self:_text("Select an item",r.x+8,y,"muted") end
  self.g.setScissor()
  self.inspectorMax=math.max(0,y+self.inspectorOffset-(r.y+r.h))
  self.inspectorOffset=math.min(self.inspectorOffset,self.inspectorMax)
end
function Shell:_atlasCount(name)
  local a=assert(self.c:definition().assets[name],"unknown asset")
  assert(a.kind=="atlas","atlas required")
  local g=Media.backends(self.g,nil,self.c.workspace.storage.root)
  local image=g.newImage(a.path)
  local w,h=image:getDimensions();image:release()
  assert(w%a.frameWidth==0 and h%a.frameHeight==0,"invalid atlas dimensions")
  local count=w/a.frameWidth*h/a.frameHeight
  assert(count>=1 and count<=65535,"atlas frame limit");return count
end
function Shell:_clipPrompt(asset,clip,apply)
  local count=self:_atlasCount(asset)
  local text=clip and table.concat(clip.frames,",") or "1-"..math.min(count,8)
  self:_prompt("Frames (1-"..count.."; comma/range)",text,function(v)
    local frames=Frames.parse(v,count)
    self:_prompt("Frames per second",clip and clip.fps or 8,function(fps)
      local rate=assert(tonumber(fps),"invalid FPS")
      self:_prompt("Loop? yes / no",clip and clip.loop==false and "no" or "yes",function(loop)
        assert(loop=="yes" or loop=="no","use yes or no")
        apply({frames=frames,fps=rate,loop=loop=="yes"})
      end)
    end)
  end)
end
function Shell:_newAnimation()
  self:_prompt("Nome / ID da animação","animation",function(name)
    self:_chooseAsset("Escolher atlas da animação","atlas",function(asset)
      self:_prompt("Nome da sequência","idle",function(clipName)
        self:_clipPrompt(asset,nil,function(clip)
          if self.c:command("addAnimation",name,asset,clipName,clip) then self:_openItem("animation",name) end
        end)
      end)
    end)
  end)
end
-- Narrative editing is deliberately separate from the 2D stage.
function Shell:_storyInspector(button,id,n,d)
  local function patch(values)self.c:command("patchNode",id,values)end
  local function field(label,value,fn,multi)
    button(label,function()self:_prompt(label,value,fn,multi)end)
  end
  local function target(label,k)
    field(label..": "..tostring(n[k] or ""),n[k] or d.story.start,function(v)patch({[k]=v})end)
  end
  button("Type: "..n.kind,function()
    self:_prompt("say / choice / branch / set / chapter / call / return / minigame / end",n.kind,function(kind)
      -- Conversion is explicit and replaces the old node; no partial invalid state.
      local nextId=n.next or d.story.start
      local x={kind=kind}
      if kind=="say" then x.text=n.text or "";x.next=nextId
      elseif kind=="choice" then x.options={{text="Continue",next=nextId}}
      elseif kind=="branch" then x.when={var="flag",op="eq",value=true};x.yes=nextId;x.no=nextId
      elseif kind=="set" then x.values={flag=true};x.next=nextId
      elseif kind=="chapter" then x.next=nextId;x.locals={}
      elseif kind=="call" then x.target=nextId;x.next=nextId;x.locals={}
      elseif kind=="minigame" then
        self:_prompt("Trusted game factory ID","challenge",function(game)
          self:_prompt("Result variable","won",function(var)
            local doc=self.c:document()
            local ok,err=doc:edit("Convert to minigame",function(m)
              assert(type(game)=="string" and game:match("^[A-Za-z0-9_%-]+$"),"invalid game ID")
              m.games[game]=true;m.story.nodes[id]={kind="minigame",scene=game,resultVar=var,next=nextId}
            end)
            self.c:_result(ok,err)
          end)
        end)
        return
      elseif kind~="end" and kind~="return" then error("unknown node type") end
      self.c:command("replaceNode",id,x)
    end)
  end)
  if n.kind=="say" then
    field("Speaker",n.speaker or "",function(v)patch({speaker=v})end)
    field("Dialogue (Ctrl+Enter applies)",n.text,function(v)patch({text=v})end,true)
  elseif n.kind=="choice" then
    for i,o in ipairs(n.options) do local index=i
      field("Choice "..i,o.text,function(text)
        self:_prompt("Choice destination",o.next,function(dest)
          local v={};for k,value in pairs(o) do v[k]=value end;v.text=text;v.next=dest
          self.c:command("setChoice",id,index,v)
        end)
      end,true)
    end
    button("+ Choice",function()
      self:_prompt("Choice text","",function(text)
        self:_prompt("Destination",d.story.start,function(dest)self.c:command("setChoice",id,#n.options+1,{text=text,next=dest})end)
      end,true)
    end)
    field("Remove choice (index)","",function(v)self.c:command("removeChoice",id,tonumber(v))end)
    field("Fallback (empty = none)",n.fallback or "",function(v)self.c:command("setFallback",id,v~="" and v or nil)end)
  elseif n.kind=="branch" then
    field("Condition variable",n.when.var,function(var)
      self:_prompt("eq / ne / lt / le / gt / ge",n.when.op,function(op)
        self:_prompt("Value (n: number, true/false, s: text)",Story.formatScalar(n.when.value),function(value)
          patch({when={var=var,op=op,value=Story.scalar(value),scope=n.when.scope}})
        end)
      end)
    end)
    target("Yes","yes");target("No","no")
  elseif n.kind=="set" then
    field("Set variable","flag",function(key)
      self:_prompt("Value (n: / s: / true / false)","true",function(value)
        local values={};for k,v in pairs(n.values) do values[k]=v end;values[key]=Story.scalar(value);patch({values=values})
      end)
    end)
  elseif n.kind=="call" then target("Call target","target")
  elseif n.kind=="minigame" then
    local game=d.games[n.scene]
    if type(game)=="table" then button((game.cinematic and "Animação: " or "Cena 2D: ")..game.scene,function()self:_openItem("scene",game.scene)end)
    else field("Game factory ID",n.scene,function(v)patch({scene=v})end) end
    if not n.discardResult then field("Result variable",n.resultVar,function(v)patch({resultVar=v})end) end
  end
  if n.next then target("Next","next") end
  if n.kind=="say" or n.kind=="end" then
    button("+ 2D minigame",function()
      self:_prompt("2D scene ID","",function(scene)
        self:_prompt("Result variable (set by scene events)","won",function(result)self.c:command("insertSceneGame",id,scene,result)end)
      end)
    end)
  end
  button("Novel theme",function()self.storyMode="theme";self.storyPicker=nil;self.themeOffset=0 end)
  if n.kind=="say" or n.kind=="choice" or n.kind=="end" then
    local activityGame=n.activity and d.games[n.activity.game]
    if type(activityGame)=="table" and activityGame.cinematic then
      button("Editar animação opcional",function()self:_pickSceneAnimation(id)end)
    else button(n.activity and "Edit optional activity" or "+ Optional activity",function()
      local previous=n.activity and d.games[n.activity.game]
      self:_prompt("2D scene ID",type(previous)=="table" and previous.scene or "",function(scene)
        self:_prompt("Button label",n.activity and n.activity.label or "Play",function(label)
          self:_prompt("Scene completion variable",type(previous)=="table" and previous.result or "done",function(finish)
            self:_prompt("Story result variable (empty = ignore)",n.activity and n.activity.resultVar or "",function(result)
              self.c:command("setSceneActivity",id,scene,label,finish,result~="" and result or nil)
            end)
          end)
        end)
      end)
    end) end
    if n.activity then
      button("Draw hotspot",function()
        self.storyMode="stage";self.storyPicker=nil;self.regionMode={doc=self.c:document(),revision=self.c:document().revision,node=id}
        self.c.status="Drag a rectangle over the story stage; Esc cancels"
      end)
      if n.activity.region then
        button(n.activity.region.hidden and "Show hotspot label" or "Hide hotspot label",function()
          local r=Data.decode(Data.encode(n.activity.region));r.hidden=not r.hidden
          self.c:command("setActivityRegion",id,r)
        end)
        button("Use fixed activity button",function()self.c:command("setActivityRegion",id,nil)end)
      end
      button("Remove optional activity",function()self.c:command("clearActivity",id)end)
    end
    field("Transition seconds",n.view and n.view.duration or .25,function(v)self.c:command("setTransition",id,assert(tonumber(v)))end)
    field("Background ID",n.view and n.view.background or "",function(v)self.c:command("setNodeBackground",id,v~="" and v or nil)end)
    button("+ Catalog background",function()
      self:_prompt("Background ID","room",function(name)
        self:_prompt("Image asset ID","",function(asset)
          self.c:command("setBackground",name,asset)
        end)
      end)
    end)
    button("+ Character expression",function()
      self:_prompt("Character ID","character",function(name)
        self:_prompt("Expression ID","default",function(expr)
          self:_prompt("Image asset ID","",function(asset)self.c:command("setExpression",name,expr,{asset=asset})end)
        end)
      end)
    end)
    button("Add / edit actor",function()
      self:_prompt("Character ID","character",function(name)
        local current
        for _,a in ipairs(n.view and n.view.actors or {}) do if a.id==name then current=a end end
        self:_prompt("Expression",current and current.expression or "default",function(expr)
          local actor={};for k,v in pairs(current or {}) do actor[k]=v end
          actor.id=name;actor.expression=expr
          self:_prompt("X position (0 to 1)",actor.x or .5,function(x)
            actor.x=assert(tonumber(x),"invalid X")
            self:_prompt("Y position (0 to 1)",actor.y or .85,function(y)
              actor.y=assert(tonumber(y),"invalid Y")
              self:_prompt("Height (0.05 to 2)",actor.height or .8,function(h)
                actor.height=assert(tonumber(h),"invalid height");self.c:command("setActor",id,actor)
              end)
            end)
          end)
        end)
      end)
    end)
    for _,a in ipairs(n.view and n.view.actors or {}) do local name=a.id
      button("Remove actor: "..name,function()self.c:command("removeActor",id,name)end)
    end
    for _,channel in ipairs({"music","voice","effect"}) do local ch=channel
      local old=n.audio and n.audio[ch]
      field(ch,type(old)=="table" and old.asset or old==false and "stop" or "",function(v)
        local directive
        if v=="stop" then directive=false elseif v~="" then directive={asset=v} end
        self.c:command("setNodeAudio",id,ch,directive)
      end)
    end
  end
  button("Set story start",function()self.c:command("setStoryStart",id)end)
  button("Story as entry",function()self.c:command("setEntry","story")end)
  field("Rename node",id,function(v)if self.c:command("renameNode",id,v) then self.c:select("node",v) end end)
  button("Delete node",function()self.c:command("removeNode",id)end)
end
function Shell:_storyLinksView(r)
  local d=self.c:definition()
  if not d or not d.story then self:_text("Create a story from the Story tab",r.x+12,r.y+12,"muted");return end
  local s=d.story;local id=self.c.selection.kind=="node" and self.c.selection.id or s.start
  local n=s.nodes[id];if not n then return end
  self:_text("STORY | Start: "..s.start,r.x+10,r.y+8,"accent")
  local w=r.w-24;local y=r.y+36
  self:_fill(rect(r.x+12,y,w,84),"bar")
  self:_text(id.." ["..n.kind.."]",r.x+20,y+6,"accent")
  self.g.setScissor(r.x+16,y+26,w-8,54)
  self.g.setColor(colors.text);self.g.printf(n.text or n.speaker or n.kind,r.x+20,y+28,w-16)
  self.g.setScissor();y=y+96
  local links=Story.storyLinks(d,id)
  self:_text("Outgoing links",r.x+12,y,"muted");y=y+22
  local count=math.max(0,math.floor((r.y+r.h-y-10)/31))
  self.storyOffset=math.max(0,math.min(self.storyOffset or 0,math.max(0,#links-count)))
  for i=self.storyOffset+1,math.min(#links,self.storyOffset+count) do
    local link=links[i]
    self:_button(rect(r.x+12,y,w,27),link.label.."  ->  "..link.target,function()self.c:select("node",link.target);self.storyOffset=0 end)
    y=y+31
  end
  self.storyRect=r
end
function Shell:_graphView(r)
  local d=self.c:definition();local doc=self.c:document()
  if self.graphDoc~=doc or self.graphRevision~=doc.revision then
    self.graph=Graph.build(d);self.graphDoc=doc;self.graphRevision=doc.revision;self.graphLink=nil
    self.graphFocus=true
  end
  local graph=self.graph
  local id=self.c.selection.kind=="node" and self.c.selection.id or d.story.start
  local area=rect(r.x+2,r.y+32,r.w-4,r.h-34);self.graphRect=area
  local b=(r.w-16)/3
  self:_button(rect(r.x+4,r.y+2,b,26),"Focus",function()self.graphFocus=true end)
  self:_button(rect(r.x+8+b,r.y+2,b,26),self.graphLink and "Cancel link" or "Connect",function()
    if self.graphLink then self.graphLink=nil;return end
    local links=Story.storyLinks(d,id)
    if #links==0 then self.c.status="No outgoing links on this node";return end
    if #links==1 then self.graphLink={source=id,label=links[1].label};self.c.status="Select destination node";return end
    self:_prompt("Link number (see Links tab)",1,function(v)
      local i=tonumber(v);local link=i and links[i];assert(link,"unknown link")
      self.graphLink={source=id,label=link.label};self.c.status="Select destination node"
    end)
  end,self.graphLink~=nil)
  self:_button(rect(r.x+12+2*b,r.y+2,b,26),"Open stage",function()self.storyMode="stage";self.graphLink=nil end)
  if self.graphFocus or self.graphSelected~=id then
    self.graphX,self.graphY=Graph.focus(graph,area,id);self.graphFocus=false;self.graphSelected=id
  end
  self.graphX,self.graphY=Graph.pan(graph,area,self.graphX or 0,self.graphY or 0)
  local x0,y0=area.x-self.graphX,area.y-self.graphY
  local g=self.g
  g.setScissor(area.x,area.y,area.w,area.h)
  for _,e in ipairs(graph.edges) do
    local a,bn=graph.byId[e.source],graph.byId[e.target]
    local x,y=x0+a.x+a.w,y0+a.y+a.h/2
    local tx,ty=x0+bn.x,y0+bn.y+bn.h/2
    if math.max(x,tx)>=area.x-180 and math.min(x,tx)<=area.x+area.w+180 and math.max(y,ty)>=area.y-92 and math.min(y,ty)<=area.y+area.h+92 then
      g.setColor(e.source==id and colors.accent or colors.muted)
      if a==bn then g.line(x,y,x+12,y,x+12,y-40,x-a.w/2,y-40,x-a.w/2,y-a.h/2)
      else local mid=(x+tx)/2;g.line(x,y,mid,y,mid,ty,tx,ty);g.line(tx-5,ty-4,tx,ty,tx-5,ty+4) end
    end
  end
  for _,n in ipairs(graph.nodes) do
    local x,y=x0+n.x,y0+n.y
    if x+n.w>area.x and x<area.x+area.w and y+n.h>area.y and y<area.y+area.h then
      local rr=rect(x,y,n.w,n.h)
      self:_fill(rr,n.id==id and "selected" or "bar")
      local label=(n.id==d.story.start and "START / " or "")..n.kind..(n.unreachable and " (unlinked)" or "")
      g.setScissor(math.max(x,area.x),math.max(y,area.y),math.max(0,math.min(x+n.w,area.x+area.w)-math.max(x,area.x)),math.max(0,math.min(y+n.h,area.y+area.h)-math.max(y,area.y)))
      self:_text(label,x+5,y+4,"accent");self:_text(n.id,x+5,y+21)
      local data=d.story.nodes[n.id];g.setColor(colors.muted);g.printf(data.text or data.speaker or "",x+5,y+38,n.w-10)
      g.setScissor(area.x,area.y,area.w,area.h)
      local left,top=math.max(x,area.x),math.max(y,area.y)
      local hit=rect(left,top,math.min(x+n.w,area.x+area.w)-left,math.min(y+n.h,area.y+area.h)-top)
      local target=n.id
      self.hits[#self.hits+1]={r=hit,fn=function()
        if self.graphLink then
          local link=self.graphLink;self.graphLink=nil
          self.c:command("retargetLink",link.source,link.label,target)
        else self.c:select("node",target) end
      end}
    end
  end
  g.setScissor()
end
function Shell:_timelineView(r)
  local d=self.c:definition();local doc=self.c:document()
  local name=self.c.selection.kind=="animation" and self.c.selection.id
  local def=name and d and d.animations[name]
  self.timelineRect=r
  if not def then self:_text("Selecione ou crie uma animação de sprites.",r.x+8,r.y+12,"muted");return end
  local clips={};for k in pairs(def.clips) do clips[#clips+1]=k end;table.sort(clips)
  local clipName=self.timeline.name==name and self.timeline.doc==doc and self.timeline.clip or def.initial
  if not def.clips[clipName] then clipName=def.initial end
  local clip=def.clips[clipName];local t=self.timeline
  t:sync(doc,name,clipName,clip)
  local a=d.assets[def.asset];local root=self.c.workspace.storage.root
  local key=tostring(root)..":"..a.path..":"..a.frameWidth..":"..a.frameHeight
  if self.timelineAssetDoc~=doc or self.timelineAssetKey~=key then
    self.timelineAssetDoc=doc;self.timelineAssetKey=key;self.timelineResources=Resources.new(Media.backends(self.g,nil,root))
  end
  local ok,atlas=pcall(self.timelineResources.atlas,self.timelineResources,a.path,a.frameWidth,a.frameHeight)
  if not ok then self:_text("Atlas unavailable",r.x+8,r.y+12,"muted");self.c.status=tostring(atlas);return end
  local g=self.g
  self:_text(name.." / "..clipName,r.x+8,r.y+5,"accent")
  self:_button(rect(r.x+8,r.y+24,r.w-16,25),"Sequência ("..#clips..")",function()
    local i=1;for j,k in ipairs(clips) do if k==clipName then i=j end end
    t:sync(doc,name,clips[i%#clips+1],def.clips[clips[i%#clips+1]])
  end)
  local function image(frame,x,y,w,h)
    local quad=atlas.frames[frame];if not quad then return end
    local s=math.min(w/atlas.width,h/atlas.height)
    g.setColor(1,1,1,1);g.draw(atlas.image,quad,x+(w-atlas.width*s)/2,y+(h-atlas.height*s)/2,0,s,s)
  end
  local ph=math.max(25,r.h-205)
  image(t.animation:frame(),r.x+12,r.y+55,r.w-24,ph)
  local y=r.y+60+ph;local b=(r.w-20)/3
  self:_button(rect(r.x+4,y,b,25),t.animation.playing and "Pausar" or "Reproduzir",function()t:toggle()end)
  self:_button(rect(r.x+8+b,y,b,25),"FPS: "..clip.fps,function()
    self:_prompt("Frames per second",clip.fps,function(v)
      self.c:command("setAnimationClip",name,clipName,{frames=clip.frames,fps=assert(tonumber(v)),loop=clip.loop})
    end)
  end)
  self:_button(rect(r.x+12+2*b,y,b,25),clip.loop==false and "Uma vez" or "Repetir",function()
    self.c:command("setAnimationClip",name,clipName,{frames=clip.frames,fps=clip.fps,loop=clip.loop==false})
  end)
  y=y+30
  local count=math.max(1,math.floor((r.w-12)/58))
  t.offset=math.max(0,math.min(math.max(0,#clip.frames-count),t.offset or 0))
  if t.animation.playing then t.offset=math.max(0,math.min(math.max(0,#clip.frames-count),t.animation.index-count+1)) end
  self:_text(t.animation.index.." / "..#clip.frames.." | "..string.format("%.2fs",#clip.frames/clip.fps),r.x+8,y,"muted")
  y=y+17
  for i=t.offset+1,math.min(#clip.frames,t.offset+count) do
    local x=r.x+6+(i-t.offset-1)*58;local rr=rect(x,y,55,56);local index=i
    self:_fill(rr,i==t.animation.index and "selected" or "bar")
    image(clip.frames[i],x+3,y+2,49,36);self:_text(tostring(clip.frames[i]),x+4,y+39)
    self.hits[#self.hits+1]={r=rr,fn=function()t:seek(index)end}
  end
  y=y+60
  local items={{"<","left"},{">","right"},{"+","insert"},{"Set","replace"},{"Del","remove"}}
  local bw=(r.w-16)/#items
  for i,item in ipairs(items) do local action=item[2]
    self:_button(rect(r.x+4+(i-1)*(bw+2),y,bw,25),item[1],function()
      local index=t.animation.index
      local function apply(value)
        local good,newClip,newIndex=pcall(Timeline.edit,clip,index,action,value,#atlas.frames)
        if not good then self.c.status=tostring(newClip);return end
        if self.c:command("setAnimationClip",name,clipName,newClip) then
          t:sync(doc,name,clipName,newClip);t:seek(newIndex);t.offset=math.max(0,newIndex-count+1)
        end
      end
      if action=="insert" or action=="replace" then self:_prompt("Atlas frame (1-"..#atlas.frames..")",clip.frames[index],function(v)apply(tonumber(v))end)
      else apply() end
    end)
  end
end
-- Thumbnail picker caches imported images, scoped to this document.
function Shell:_assetThumb(d,name,r)
  local a=d.assets[name];local doc=self.c:document();local root=self.c.workspace.storage.root
  if self.thumbDoc~=doc or self.thumbRevision~=doc.revision or self.thumbRoot~=root then
    self.thumbDoc=doc;self.thumbRevision=doc.revision;self.thumbRoot=root
    self.thumbResources=Resources.new(Media.backends(self.g,nil,root))
  end
  local ok,image=pcall(self.thumbResources.image,self.thumbResources,a.path)
  if not ok then return end
  local iw,ih=image:getDimensions();local scale=math.min(r.w/iw,r.h/ih)
  self.g.setColor(1,1,1,1);self.g.draw(image,r.x+(r.w-iw*scale)/2,r.y+(r.h-ih*scale)/2,0,scale,scale)
end
function Shell:_actionPrompt(apply,old)
  self:_prompt("Ação: set / add / emit / enable / transform / play / call_story",old and old.op or "set",function(op)
    local function ask(label,value,fn)self:_prompt(label,value,fn)end
    if op=="set" or op=="add" then
      ask("Variable",old and old.var or "score",function(var)
        ask("Value (n: number, true/false, s: text)",old and old.value~=nil and Story.formatScalar(old.value) or "n:1",function(v)
          apply({op=op,var=var,value=Story.scalar(v)})
        end)
      end)
    elseif op=="call_story" then self:_chooseStoryCall(apply,old)
    elseif op=="emit" then ask("Event",old and old.event or "custom",function(event)apply({op=op,event=event})end)
    elseif op=="enable" or op=="transform" or op=="play" then
      ask("Object ID",old and old.object or "",function(object)
        if op=="enable" then ask("Enabled: true / false",old and old.value==false and "false" or "true",function(v)
          assert(v=="true" or v=="false","invalid flag");apply({op=op,object=object,value=v=="true"})
        end)
        elseif op=="play" then ask("Animation clip",old and old.clip or "idle",function(v)apply({op=op,object=object,clip=v})end)
        else ask("Property: x / y / rotation / scaleX / scaleY",old and old.property or "x",function(property)
          ask("Value",old and old.value or 0,function(v)apply({op=op,object=object,property=property,value=assert(tonumber(v))})end)
        end)end
      end)
    else error("Unknown action") end
  end)
end
function Shell:_eventView(r)
  local d=self.c:definition();local id=self.c.sceneId
  local scene=d and d.scenes[id];self.eventRect=r
  if not scene then self:_text("Select a 2D scene.",r.x+8,r.y+10,"muted");return end
  if self.eventScene~=id or self.eventDoc~=self.c:document() then self.eventScene=id;self.eventDoc=self.c:document();self.eventRule=nil;self.eventOffset=0 end
  local logic=scene.logic or {};local rules=logic.rules or {}
  local index=self.eventRule
  if index and not rules[index] then index=nil;self.eventRule=nil end
  self:_text("EVENTS | "..id,r.x+8,r.y+5,"accent")
  local items={}
  local function add(label,fn)items[#items+1]={label=label,fn=fn}end
  local function save(rule)self.c:command("setLogicRule",id,index,rule)end
  if index then
    local rule=rules[index]
    local function modify(fn)local copy=Data.decode(Data.encode(rule));fn(copy);save(copy)end
    add("Back to rules",function()self.eventRule=nil;self.eventOffset=0 end)
    add("When: "..rule.event,function()self:_prompt("Event",rule.event,function(v)modify(function(q)q.event=v end)end)end)
    add("+ Condition",function()
      self:_prompt("Variable","score",function(var)
        self:_prompt("Operator: eq / ne / lt / le / gt / ge","eq",function(op)
          self:_prompt("Value (n: / true / s:)","n:0",function(v)
            modify(function(q)q.when=q.when or {};q.when[#q.when+1]={var=var,op=op,value=Story.scalar(v)}end)
          end)
        end)
      end)
    end)
    for i,c in ipairs(rule.when or {}) do local k=i
      add("Remove condition "..i..": "..c.var.." "..c.op.." "..tostring(c.value),function()
        modify(function(q)table.remove(q.when,k)end)
      end)
    end
    add("+ Action",function()self:_actionPrompt(function(a)modify(function(q)q.actions[#q.actions+1]=a end)end)end)
    add("+ Chamar cena narrativa",function()self:_chooseStoryCall(function(a)modify(function(q)q.actions[#q.actions+1]=a end)end)end)
    for i,a in ipairs(rule.actions) do local k=i
      add("Edit action "..i..": "..a.op.." "..(a.var or a.object or a.event or ""),function()
        self:_actionPrompt(function(v)modify(function(q)q.actions[k]=v end)end,a)
      end)
      add("Remove action "..i,function()modify(function(q)table.remove(q.actions,k)end)end)
    end
    add("Delete rule",function()if self.c:command("removeLogicRule",id,index) then self.eventRule=nil;self.eventOffset=0 end end)
  else
    add("+ Rule",function()self:_prompt("Event: start / update / input.pressed:ACTION / custom","start",function(v)
      if self.c:command("setLogicRule",id,#rules+1,{event=v,actions={}}) then self.eventRule=#rules+1;self.eventOffset=0 end
    end)end)
    add("+ Keyboard binding",function()self:_prompt("Action name","jump",function(action)
      self:_prompt("Key (e.g. space, left)","space",function(key)self.c:command("addKeyBinding",id,action,key)end)
    end)end)
    add("+ Variable",function()self:_prompt("Variable name","score",function(key)
      self:_prompt("Initial value (n: / true / s:)","n:0",function(v)self.c:command("setLogicVariable",id,key,Story.scalar(v))end)
    end)end)
    local cfg=scene.config or {}
    local function collision(index,old)
      old=old or {}
      self:_prompt("First body ID",old.a or "",function(a)
        self:_prompt("Second body ID",old.b or "",function(b)
          self:_prompt("Phase: begin / end",old.phase or "begin",function(phase)
            self:_prompt("Event name",old.event or "contact",function(event)
              self.c:command("setCollisionRule",id,index,{a=a,b=b,phase=phase,event=event})
            end)
          end)
        end)
      end)
    end
    add("+ Collision event",function()collision(#(cfg.collisions or {})+1)end)
    for i,v in ipairs(cfg.collisions or {}) do local k=i;local old=v
      add("Collision "..v.a.." / "..v.b.." -> "..v.event,function()collision(k,old)end)
      add("Remove collision "..i,function()self.c:command("removeCollisionRule",id,k)end)
    end
    local function touch(old)
      old=old or {}
      local function geometry(action)
        local defaults={old.x or .75,old.y or .75,old.w or .2,old.h or .2}
        self:_prompt("Touch rect x,y,width,height (0..1)",table.concat(defaults,","),function(v)
          local numbers={};for part in (v..","):gmatch("(.-),") do numbers[#numbers+1]=assert(tonumber(part),"invalid rectangle") end
          assert(#numbers==4,"four numbers required")
          self.c:command("setTouchControl",id,{action=action,x=numbers[1],y=numbers[2],w=numbers[3],h=numbers[4]})
        end)
      end
      if old.action then geometry(old.action) else self:_prompt("Touch action","jump",geometry) end
    end
    add("+ Touch button",function()touch()end)
    for _,v in ipairs(cfg.controls or {}) do local old=v
      add("Touch: "..v.action,function()touch(old)end)
      add("Remove touch: "..v.action,function()self.c:command("removeTouchControl",id,old.action)end)
    end
    local keys={};for k in pairs(logic.variables or {}) do keys[#keys+1]=k end;table.sort(keys)
    for _,k in ipairs(keys) do local key=k;local value=logic.variables[k]
      add(key.." = "..tostring(value),function()self:_prompt("Initial value",Story.formatScalar(value),function(v)self.c:command("setLogicVariable",id,key,Story.scalar(v))end)end)
    end
    for i,rule in ipairs(rules) do local k=i
      add(i..". "..rule.event.." ("..#rule.actions.." actions)",function()self.eventRule=k;self.eventOffset=0 end)
    end
  end
  local count=math.max(1,math.floor((r.h-38)/30))
  self.eventOffset=math.max(0,math.min(self.eventOffset or 0,math.max(0,#items-count)))
  for i=self.eventOffset+1,math.min(#items,self.eventOffset+count) do
    local item=items[i];self:_button(rect(r.x+6,r.y+30+(i-self.eventOffset-1)*30,r.w-12,27),item.label,item.fn)
  end
end
function Shell:_castView(r,d,id,n)
  local chars=d.catalog and d.catalog.characters or {}
  local names={};for k in pairs(chars) do names[#names+1]=k end;table.sort(names)
  local doc=self.c:document()
  if self.castDoc~=doc then self.castDoc=doc;self.castCharacter=nil;self.castOffset=0 end
  if self.castCharacter and not chars[self.castCharacter] then self.castCharacter=nil end
  local current=self.castCharacter
  local items={}
  local function add(label,asset,fn)items[#items+1]={label=label,asset=asset,fn=fn}end
  local function pick(mode,character,expression)
    self.storyMode="stage";self.storyPicker={id=id,doc=doc,mode=mode,character=character,expression=expression,offset=0}
  end
  self.storyStage:clear();self.storyDrag=nil
  self:_text("CHARACTERS | "..(current or "Library"),r.x+8,r.y+6,"accent")
  if not current then
    add("+ Character from image",nil,function()pick("character")end)
    for _,name in ipairs(names) do local key=name
      local c=chars[key];local first=c.expressions.default
      if not first then local keys={};for k in pairs(c.expressions) do keys[#keys+1]=k end;table.sort(keys);first=c.expressions[keys[1]] end
      add(key,first and first.asset,function()self.castCharacter=key;self.castOffset=0 end)
    end
  else
    add("Back to characters",nil,function()self.castCharacter=nil;self.castOffset=0 end)
    add("+ Expression",nil,function()
      self:_prompt("Expression name","happy",function(expression)pick("expression",current,expression)end)
    end)
    local placed
    for _,a in ipairs(n.view and n.view.actors or {}) do if a.id==current then placed=a end end
    if placed then
      add("Remove from this scene",nil,function()self.c:command("removeActor",id,current)end)
    end
    local keys={};for k in pairs(chars[current].expressions) do keys[#keys+1]=k end;table.sort(keys)
    for _,expr in ipairs(keys) do local name=expr;local v=chars[current].expressions[name]
      local active=placed and (placed.expression or "default")==name
      add((active and "* " or "").."Use: "..name,v.asset,function()
        self.c:command("useCatalogCharacter",id,current,name)
      end)
      add("Rename: "..name,nil,function()
        self:_prompt("New expression ID",name,function(value)self.c:command("renameExpression",current,name,value)end)
      end)
      add("Delete unused: "..name,nil,function()self.c:command("removeExpression",current,name)end)
    end
  end
  local count=math.max(1,math.floor((r.h-64)/48))
  self.castOffset=math.max(0,math.min(self.castOffset or 0,math.max(0,#items-count)))
  for i=self.castOffset+1,math.min(#items,self.castOffset+count) do
    local item=items[i];local rr=rect(r.x+6,r.y+30+(i-self.castOffset-1)*48,r.w-12,44)
    self:_fill(rr,"button")
    local x=rr.x+8
    if item.asset and d.assets[item.asset] then self:_assetThumb(d,item.asset,rect(rr.x+3,rr.y+3,52,38));x=rr.x+62 end
    self.g.setScissor(x,rr.y,math.max(1,rr.x+rr.w-x-3),rr.h);self:_text(item.label,x,rr.y+13);self.g.setScissor()
    self.hits[#self.hits+1]={r=rr,fn=item.fn}
  end
  local w=(r.w-16)/2
  self:_button(rect(r.x+4,r.y+r.h-28,w,25),"Prev",function()self.castOffset=math.max(0,self.castOffset-count)end)
  self:_button(rect(r.x+8+w,r.y+r.h-28,w,25),"Próxima",function()self.castOffset=math.min(math.max(0,#items-count),self.castOffset+count)end)
end
function Shell:_themeView(r,d)
  local t=Theme.new(d.presentation and d.presentation.theme)
  self.storyStage:clear();self.storyDrag=nil
  self:_text("NOVEL THEME",r.x+8,r.y+6,"accent")
  local g=self.g;local sample=rect(r.x+8,r.y+29,r.w-16,84)
  self:_fill(sample,"bg")
  g.setColor(t.panel);g.rectangle("fill",sample.x+5,sample.y+5,sample.w-10,sample.h-10,t.radius,t.radius)
  g.setColor(t.speaker);g.print("Character",sample.x+14,sample.y+12)
  g.setColor(t.text);g.printf("A new story begins...",sample.x+14,sample.y+33,sample.w-28)
  local items={}
  for _,name in ipairs({"panel","speaker","text","button"}) do local key=name
    items[#items+1]={label=key.." RGBA",color=t[key],fn=function()
      self:_prompt(key.." RGBA (0..1)",table.concat(t[key],","),function(v)
        local a={};for part in (v..","):gmatch("(.-),") do a[#a+1]=assert(tonumber(part),"invalid color") end
        assert(#a==4,"four values required");self.c:command("setNovelTheme",{[key]=a})
      end)
    end}
  end
  for _,name in ipairs({"radius","speed"}) do local key=name
    items[#items+1]={label=key..": "..t[key],fn=function()self:_prompt(key,t[key],function(v)self.c:command("setNovelTheme",{[key]=assert(tonumber(v))})end)end}
  end
  items[#items+1]={label=(d.presentation and d.presentation.menu) and "Main menu: ON" or "Main menu: OFF",fn=function()self.c:command("setMainMenu",not (d.presentation and d.presentation.menu))end}
  items[#items+1]={label="Reset theme",fn=function()self.c:command("resetNovelTheme")end}
  local count=math.max(1,math.floor((r.h-120)/30))
  self.themeOffset=math.max(0,math.min(self.themeOffset or 0,math.max(0,#items-count)))
  for i=self.themeOffset+1,math.min(#items,self.themeOffset+count) do
    local item=items[i];local rr=rect(r.x+8,r.y+116+(i-self.themeOffset-1)*30,r.w-16,26)
    self:_button(rr,item.label,item.fn)
    if item.color then g.setColor(item.color);g.rectangle("fill",rr.x+4,rr.y+4,18,18) end
  end
end
function Shell:_storyView(r)
  local d=self.c:definition()
  if not d or not d.story then self.storyStage:clear();return self:_storyLinksView(r) end
  local id=self.c.selection.kind=="node" and self.c.selection.id or d.story.start
  local n=d.story.nodes[id];if not n then return end
  self.storyRect=r
  local bw=(r.w-20)/5
  self:_button(rect(r.x+4,r.y+2,bw,25),"Cena",function()self.storyMode="stage";self.storyPicker=nil end,self.storyMode=="stage")
  self:_button(rect(r.x+6+bw,r.y+2,bw,25),"Conexões",function()self.storyMode="links";self.storyPicker=nil end,self.storyMode=="links")
  self:_button(rect(r.x+8+2*bw,r.y+2,bw,25),"Fluxo",function()self.storyMode="graph";self.storyPicker=nil;self.graphFocus=true end,self.storyMode=="graph")
  self:_button(rect(r.x+10+3*bw,r.y+2,bw,25),"Elenco",function()self.storyMode="cast";self.storyPicker=nil;self.castOffset=0 end,self.storyMode=="cast")
  self:_button(rect(r.x+12+4*bw,r.y+2,bw,25),"Animar",function()self.animate=not self.animate end,self.animate)
  local inner=rect(r.x,r.y+29,r.w,r.h-29)
  if self.storyMode=="theme" then return self:_themeView(inner,d) end
  if self.storyMode=="graph" then self.storyStage:clear();self.storyDrag=nil;return self:_graphView(inner) end
  if self.storyMode=="links" or (n.kind~="say" and n.kind~="choice" and n.kind~="end") then
    self.storyStage:clear();self.storyDrag=nil;self.storyPicker=nil;return self:_storyLinksView(inner)
  end
  if self.c.selection.kind~="node" then self.c:select("node",id) end
  if self.storyMode=="cast" then return self:_castView(inner,d,id,n) end
  local p=self.storyPicker
  if p and (p.id~=id or p.doc~=self.c:document()) then self.storyPicker=nil;p=nil end
  if p then
    self.storyStage.rect=nil
    self:_text(p.mode=="background" and "Escolha o cenário" or "Escolha o personagem",inner.x+8,inner.y+6,"accent")
    local assets={}
    for name,a in pairs(d.assets) do if a.kind=="image" or a.kind=="atlas" then assets[#assets+1]=name end end
    table.sort(assets)
    local count=math.max(1,math.floor((inner.h-64)/58))
    p.offset=math.max(0,math.min(p.offset or 0,math.max(0,#assets-count)))
    if #assets==0 then self:_text("Arraste imagens para a janela para importar.",inner.x+8,inner.y+36,"muted") end
    for i=p.offset+1,math.min(#assets,p.offset+count) do
      local name=assets[i]
      local rr=rect(inner.x+8,inner.y+30+(i-p.offset-1)*58,inner.w-16,54)
      self:_fill(rr,"button");self:_assetThumb(d,name,rect(rr.x+4,rr.y+4,64,46))
      self.g.setScissor(rr.x+72,rr.y,math.max(1,rr.w-74),rr.h);self:_text(name,rr.x+74,rr.y+17);self.g.setScissor()
      self.hits[#self.hits+1]={r=rr,fn=function()
        if p.mode=="expression" then
          if self.c:command("addCatalogExpression",id,p.character,p.expression,name) then self.storyMode="cast" end
        else self.c:command(p.mode=="background" and "useBackgroundAsset" or "useCharacterAsset",id,name) end
        self.storyPicker=nil
      end}
    end
    local w=(inner.w-20)/3
    self:_button(rect(inner.x+4,inner.y+inner.h-28,w,25),"Prev",function()p.offset=math.max(0,p.offset-count)end)
    self:_button(rect(inner.x+8+w,inner.y+inner.h-28,w,25),"Cancelar",function()self.storyPicker=nil end)
    self:_button(rect(inner.x+12+2*w,inner.y+inner.h-28,w,25),"Próxima",function()p.offset=math.min(math.max(0,#assets-count),p.offset+count)end)
    return
  end
  local w=math.min(inner.w-16,(inner.h-101)*16/9);local h=w*9/16
  if w<20 or h<20 then return end
  local stage=rect(inner.x+(inner.w-w)/2,inner.y+5,w,h)
  self:_fill(stage,"bg")
  local ok,err=pcall(self.storyStage.draw,self.storyStage,self.c,self.g,id,stage)
  if not ok then self.storyStage:clear();self.c.status="Story stage: "..tostring(err) end
  self.g.setScissor(stage.x,stage.y,stage.w,stage.h)
  self.activityStage=stage
  if n.activity then
    local theme=Theme.new(d.presentation and d.presentation.theme)
    local region=n.activity.region
    local r=Region.rect(region,stage)
    if region then
      self.g.setColor(.2,.85,.65,.22);self.g.rectangle("fill",r.x,r.y,r.w,r.h)
      self.g.setColor(.2,.85,.65,1);self.g.rectangle("line",r.x,r.y,r.w,r.h)
    else
      self.g.setColor(theme.button);self.g.rectangle("fill",r.x,r.y,r.w,r.h,4,4)
    end
    self.g.setColor(theme.text);self.g.printf(n.activity.label,r.x,r.y+3,r.w,"center")
  end
  if self.regionDrag then
    local q=self.regionDrag
    local r=Region.fromDrag(stage,q.x,q.y,q.mx or q.x,q.my or q.y,false)
    if r then r=Region.rect(r,stage);self.g.setColor(.3,.9,.7,.8);self.g.rectangle("line",r.x,r.y,r.w,r.h) end
  end
  local panel=rect(stage.x+6,stage.y+stage.h*.75,stage.w-12,stage.h*.25-5)
  local theme=Theme.new(d.presentation and d.presentation.theme)
  local radius=math.min(theme.radius,panel.h/2)
  self.g.setColor(theme.panel);self.g.rectangle("fill",panel.x,panel.y,panel.w,panel.h,radius,radius)
  self.g.setScissor(panel.x,panel.y,panel.w,panel.h)
  self.g.setColor(theme.speaker);self.g.print(n.speaker or id,panel.x+6,panel.y+3)
  local f=self.dialogueForm
  local body=n.kind=="say" and n.text or n.kind=="choice" and table.concat((function()local t={};for _,o in ipairs(n.options) do t[#t+1]=o.text end;return t end)()," / ") or "End"
  if f and f.node==id and not f.append then body=f.body.value end
  self.g.setColor(theme.text);self.g.printf(body,panel.x+6,panel.y+18,math.max(1,panel.w-12))
  self.g.setScissor()
  if self.storyDrag then
    local a=self.storyDrag.actor
    local x,y=StoryStage.position(self.storyDrag,self.storyDrag.mx or self.storyDrag.x,self.storyDrag.my or self.storyDrag.y)
    self.g.setColor(colors.accent);self.g.circle("line",stage.x+x*w,stage.y+y*h,7)
  end
  local y=stage.y+h+6;local b=(inner.w-20)/3
  local function pick(mode)self.storyPicker={id=id,doc=self.c:document(),mode=mode,offset=0};self.storyDrag=nil end
  self:_button(rect(inner.x+4,y,b,25),"Cenário",function()pick("background")end)
  self:_button(rect(inner.x+8+b,y,b,25),"+ Personagem",function()pick("character")end)
  self:_button(rect(inner.x+12+2*b,y,b,25),n.kind=="end" and "Nova fala" or "Editar diálogo",function()self:_dialogueForm(id,false)end)
  y=y+29
  self:_button(rect(inner.x+4,y,b,25),"+ Elemento",function()self:_sceneElements(id,n)end,true)
  self:_button(rect(inner.x+8+b,y,b,25),"+ Escolhas",function()self:_addSceneChoices(id,n)end)
  self:_button(rect(inner.x+12+2*b,y,b,25),"Próxima",function()
    if n.next then self.c:select("node",n.next) else self.storyMode="links" end
  end)
end
function Shell:_mapView(r)
  local d=self.c:definition();local sceneId=self.c.sceneId;local s=d and d.scenes[sceneId]
  self.mapGrid=nil
  if not s then self:_text("Select a 2D scene.",r.x+8,r.y+8,"muted");return end
  local cfg=s.config or {};local name=cfg.map;local m=name and d.maps[name]
  local function newMap()
    self:_prompt("Map ID","map",function(id)
      self:_prompt("Atlas asset ID","",function(atlas)
        self:_prompt("Width,height,tile size","20,12,32",function(v)
          local w,h,size=v:match("^(%d+),%s*(%d+),%s*(%d+)$")
          assert(w,"use width,height,size")
          self.c:command("createSceneMap",sceneId,id,atlas,tonumber(w),tonumber(h),tonumber(size))
        end)
      end)
    end)
  end
  local b=(r.w-16)/2
  self:_button(rect(r.x+4,r.y+2,b,25),"+ Map",newMap)
  self:_button(rect(r.x+8+b,r.y+2,b,25),"Use map",function()
    self:_prompt("Existing map ID",name or "",function(v)self.c:command("assignSceneMap",sceneId,v)end)
  end)
  if not m then self:_text("Create a map from an imported atlas.",r.x+8,r.y+38,"muted");return end
  local doc=self.c:document();local a=d.assets[m.atlas]
  if self.mapDoc~=doc or self.mapName~=name or self.mapScene~=sceneId then
    self.mapDoc=doc;self.mapName=name;self.mapScene=sceneId;self.mapLayer=1;self.mapFrame=1;self.mapCol=1;self.mapRow=1;self.mapStroke=nil
  end
  self.mapLayer=math.max(1,math.min(self.mapLayer,#m.layers))
  local layer=m.layers[self.mapLayer]
  local root=self.c.workspace.storage.root
  local key=tostring(root)..":"..a.path..":"..a.frameWidth..":"..a.frameHeight
  if self.mapResourceDoc~=doc or self.mapResourceKey~=key then
    self.mapResourceDoc=doc;self.mapResourceKey=key;self.mapResources=Resources.new(Media.backends(self.g,nil,root))
  end
  local ok,atlas=pcall(self.mapResources.atlas,self.mapResources,a.path,a.frameWidth,a.frameHeight)
  if not ok then self:_text("Atlas unavailable",r.x+8,r.y+40,"muted");return end
  self.mapFrame=math.min(self.mapFrame,#atlas.frames)
  local bw=(r.w-20)/3
  self:_button(rect(r.x+4,r.y+32,bw,25),"Layer: "..layer.name,function()self.mapLayer=self.mapLayer%#m.layers+1 end)
  self:_button(rect(r.x+8+bw,r.y+32,bw,25),"+ Layer",function()
    self:_prompt("Layer ID","layer",function(v)if self.c:command("addMapLayer",name,v) then self.mapLayer=#m.layers+1 end end)
  end)
  self:_button(rect(r.x+12+2*bw,r.y+32,bw,25),layer.visible==false and "Hidden" or "Visible",function()
    self.c:command("patchMapLayer",name,layer.name,{visible=layer.visible==false})
  end)
  local collider=false;for _,v in ipairs(cfg.mapColliders or {}) do if v==layer.name then collider=true end end
  self:_button(rect(r.x+4,r.y+62,bw,25),layer.solid and "Solid" or "Decorative",function()
    self.c:command("patchMapLayer",name,layer.name,{solid=not layer.solid})
  end)
  self:_button(rect(r.x+8+bw,r.y+62,bw,25),collider and "Collision ON" or "Collision OFF",function()
    self.c:command("setMapCollider",sceneId,layer.name,not collider)
  end)
  self:_button(rect(r.x+12+2*bw,r.y+62,bw,25),"Frame: "..self.mapFrame,function()
    self:_prompt("Atlas frame (0 = erase)",self.mapFrame,function(v)
      local n=assert(tonumber(v));assert(n%1==0 and n>=0 and n<=#atlas.frames,"invalid frame");self.mapFrame=n
    end)
  end)
  local g=self.g
  local function image(frame,x,y,w,h)
    local quad=atlas.frames[frame];if quad then g.setColor(1,1,1,1);g.draw(atlas.image,quad,x,y,0,w/atlas.width,h/atlas.height) end
  end
  local count=math.max(1,math.floor((r.w-12)/34))
  local first=math.max(1,math.floor((math.max(1,self.mapFrame)-1)/count)*count+1)
  for i=first,math.min(#atlas.frames,first+count-1) do
    local frame=i;local rr=rect(r.x+6+(i-first)*34,r.y+92,32,32)
    self:_fill(rr,frame==self.mapFrame and "selected" or "bar");image(i,rr.x+3,rr.y+3,26,26)
    self.hits[#self.hits+1]={r=rr,fn=function()self.mapFrame=frame end}
  end
  local grid=rect(r.x+6,r.y+132,r.w-12,r.h-164)
  if grid.h<24 then return end
  local cell=24;local cols=math.max(1,math.floor(grid.w/cell));local rows=math.max(1,math.floor(grid.h/cell))
  self.mapCol=math.max(1,math.min(math.max(1,m.width-cols+1),self.mapCol))
  self.mapRow=math.max(1,math.min(math.max(1,m.height-rows+1),self.mapRow))
  grid.w=math.min(cols,m.width-self.mapCol+1)*cell;grid.h=math.min(rows,m.height-self.mapRow+1)*cell
  grid.col=self.mapCol;grid.row=self.mapRow;grid.size=cell
  grid.doc=doc;grid.revision=doc.revision;grid.name=name;grid.layer=layer.name;grid.scene=sceneId
  grid.mapW=m.width;grid.mapH=m.height;grid.frameLimit=#atlas.frames
  self.mapGrid=grid
  local stroke=self.mapStroke
  if stroke and (stroke.doc~=doc or stroke.revision~=doc.revision or stroke.name~=name or stroke.layer~=layer.name) then self.mapStroke=nil;stroke=nil end
  self:_fill(grid,"bg");g.setScissor(grid.x,grid.y,grid.w,grid.h)
  for _,l in ipairs(m.layers) do
    if l.visible~=false or l==layer then
      for _,v in ipairs(l.tiles or {}) do
        local x,y=v[1],v[2]
        if x>=grid.col and y>=grid.row and x<grid.col+cols and y<grid.row+rows then
          local key=(y-1)*m.width+x
          if not (stroke and l==layer and stroke.brush.seen[key]~=nil) then image(v[3],grid.x+(x-grid.col)*cell,grid.y+(y-grid.row)*cell,cell,cell) end
        end
      end
      if stroke and l==layer then for _,v in ipairs(stroke.brush.cells) do image(v[3],grid.x+(v[1]-grid.col)*cell,grid.y+(v[2]-grid.row)*cell,cell,cell) end end
    end
  end
  g.setColor(.6,.7,.8,.2)
  for x=grid.x,grid.x+grid.w,cell do g.line(x,grid.y,x,grid.y+grid.h) end
  for y=grid.y,grid.y+grid.h,cell do g.line(grid.x,y,grid.x+grid.w,y) end
  g.setScissor()
  self:_text("Paint | middle-drag pan | frame 0 erases",r.x+6,r.y+r.h-24,"muted")
end
function Shell:_viewport(r)
  self:_fill(r,"stage")
  if self.tab=="node" then self.view=nil;self.markers={};self:_storyView(r);return end
  if self.tab=="animation" then self.view=nil;self.markers={};self:_timelineView(r);return end
  if self.tab=="event" then self.view=nil;self.markers={};self:_eventView(r);return end
  if self.tab=="map" then self.view=nil;self.markers={};self:_mapView(r);return end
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
  local drag=self.drag
  if drag and (drag.doc~=self.c:document() or drag.revision~=drag.doc.revision or drag.scene~=self.c.sceneId) then self.drag=nil;drag=nil end
  local pose=self:_isCinematic() and self:_cinematicPose() or nil
  local rendered,reason=pcall(self.stageView.draw,self.stageView,self.c,self.g,view,w,h,drag,pose)
  if not rendered then self.c.status="Viewport: "..tostring(reason) end
  self.g.setScissor(clip.x,clip.y,clip.w,clip.h)
  local objects=self.c:worldObjects(drag,pose)
  if self.hitbox then
    for _,o in ipairs(objects) do
      local body=(cfg.bodies or {})[o.id]
      if body then
        local g=self.g;local m=o.matrix
        g.push("all");g.translate(view.x+m.tx*scale,view.y+m.ty*scale);g.rotate(math.atan2 and math.atan2(m.b,m.a) or math.atan(m.b/m.a))
        if body.sensor then g.setColor(.95,.68,.25,.9) else g.setColor(.32,.9,.58,.9) end
        if body.shape=="circle" then g.circle("line",0,0,(body.radius or 16)*scale)
        else local bw,bh=(body.width or 32)*scale,(body.height or 32)*scale;g.rectangle("line",-bw/2,-bh/2,bw,bh) end
        g.pop()
      end
    end
  end
  for _,o in ipairs(objects) do
    local x,y=view.x+o.matrix.tx*scale,view.y+o.matrix.ty*scale
    local selected=self.c.selection.kind=="object" and self.c.selection.id==o.id
    self.g.setColor(colors[selected and "accent" or o.enabled and "muted" or "button"])
    self.g.rectangle("line",x-8,y-8,16,16);self.g.line(x-12,y,x+12,y);self.g.line(x,y-12,x,y+12)
    self:_text(o.id,x+12,y-8,selected and "accent" or "muted")
    self.markers[#self.markers+1]={id=o.id,x=x,y=y}
  end
  self.g.setScissor()
  local items={{"Mover","move"},{"Girar","rotate"},{"Escala","scale"},{"Grade","snap"},{"Ajustar","fit"},{"Animar","animate"},{"Colisão","hitbox"}}
  local bw=math.min(82,(r.w-8)/#items-2)
  for i,t in ipairs(items) do
    local mode=t[2]
    self:_button(rect(r.x+4+(i-1)*(bw+2),r.y+1,bw,24),t[1],function()
      if mode=="snap" then self.snap=not self.snap
      elseif mode=="fit" then self.zoom=1;self.panX=0;self.panY=0
      elseif mode=="animate" then self.animate=not self.animate
      elseif mode=="hitbox" then self.hitbox=not self.hitbox
      else self.tool=mode end
    end,self.tool==mode or (mode=="snap" and self.snap) or (mode=="animate" and self.animate) or (mode=="hitbox" and self.hitbox))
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
    self:_studioHeader()
    local stage=rect(0,52,w,h-120)
    if not self.c:document() then self.screen="projects" end
    if self.elementPicker then self:_chooseView(stage)
    elseif self.screen=="home" or self.screen=="projects" then self:_studioHome(stage)
    elseif self.tab=="asset" then self:_libraryView(stage)
    elseif self:_is2D() then stage=self:_2dWorkspace(stage)
    elseif (self.tab=="node" or self.tab=="animation") and not self.advanced then
      self.inspectorRect=nil;self.browser=nil;self:_viewport(stage)
    else
      local side=math.floor(math.min(210,w*.24));local inspector=math.floor(math.min(240,w*.25))
      self.browser=rect(0,52,side,h-120)
      stage=rect(side+4,52,w-side-inspector-8,h-120)
      self:_browser(self.browser);self:_viewport(stage);self:_inspector(rect(w-inspector,52,inspector,h-120))
    end
    if not self.elementPicker then self:_studioFooter() end
    self:_fill(rect(0,h-24,w,24),"bar")
    self:_text(self.c.status,8,h-21,"muted")
    if self.dialogueForm and not self.modal then self:_dialogueOverlay(stage) end
    if self.modal then
      self.hits={}
      local tall=self.modal.multiline
      local mw=math.min(w-32,tall and 640 or 380);local mh=tall and math.min(h-40,320) or 128
      local m=rect((w-mw)/2,(h-mh)/2,mw,mh)
      if self.modal.inline then m=rect(stage.x+5,stage.y+stage.h*.37,stage.w-10,stage.h*.63-5) end
      self:_fill(m,"bar");self:_text(self.modal.label,m.x+12,m.y+10)
      local field=rect(m.x+12,m.y+40,m.w-24,m.h-84)
      self:_fill(field,"bg");g.setScissor(field.x,field.y,field.w,field.h)
      if tall then
        local b=self.modal;local shown=b.value:sub(1,b.cursor).."|"..b.value:sub(b.cursor+1)
        local _,lines=self.font:getWrap(shown,math.max(1,field.w-8))
        local count=math.max(1,math.floor((field.h-8)/self.font:getHeight()))
        local _,prior=self.font:getWrap(b.value:sub(1,b.cursor).."|",math.max(1,field.w-8))
        local first=math.max(1,math.min(#lines-count+1,#prior-count+1))
        for i=first,math.min(#lines,first+count-1) do self:_text(lines[i],field.x+4,field.y+4+(i-first)*self.font:getHeight(),b.all and "accent" or "text") end
      else local b=self.modal;local before=b.value:sub(1,b.cursor);local shown=before.."|"..b.value:sub(b.cursor+1)
        self:_text(shown,field.x+4-math.max(0,self.font:getWidth(before)-field.w+16),field.y+6,b.all and "accent" or "text") end
      g.setScissor()
      self:_button(rect(m.x+12,m.y+m.h-44,(m.w-36)/2,28),"Cancelar",function()self.modal=nil end)
      self:_button(rect(m.x+m.w/2+6,m.y+m.h-44,(m.w-36)/2,28),"Aplicar",function()self:_apply()end)
    end
  end)
  g.pop();if not ok then error(err,0) end
end
function Shell:importFile(filename,bytes)
  if self.closed or self.modal or self.dialogueForm or self.c.preview.player or not self.c:document() then return false end
  local ext=filename:match("%.([A-Za-z0-9]+)$")
  if not ext or not self.options.mediaAdapter then self.c.status="Unsupported import";return false end
  local name=filename:match("[^/\\\\]+$") or filename
  name=name:gsub("%.[^.]+$",""):gsub("[^A-Za-z0-9_%-]","_"):sub(1,64)
  local target=self.storyPicker
  local doc=self.c:document();local revision=doc.revision
  local base=name~="" and name or "recurso";name=base;local i=2
  while self.c:definition().assets[name] do name=base:sub(1,56).."_"..i;i=i+1 end
  self:_prompt("Nome do recurso",name,function(id)
    local function finish(options)
      if self.c:document()~=doc or doc.revision~=revision then self.c.status="O projeto mudou.";return end
      local adapter=self.options.mediaAdapter(self.c.workspace.storage)
      if self.c:importAsset(id,ext,bytes,adapter,options) then
        local a=self.c:definition().assets[id]
        if target and target.doc==doc and self.tab=="node" and (a.kind=="image" or a.kind=="atlas") then
          local ok
          if target.mode=="expression" then ok=self.c:command("addCatalogExpression",target.id,target.character,target.expression,id)
          else ok=self.c:command(target.mode=="background" and "useBackgroundAsset" or "useCharacterAsset",target.id,id) end
          if ok then self.storyPicker=nil;if target.mode=="expression" then self.storyMode="cast" end end
        else self:_setTab("asset");self.c:select("asset",id);self.libraryFilter="all";self.libraryOffset=0 end
      end
    end
    local kind=ext:lower()
    if kind=="png" or kind=="jpg" or kind=="jpeg" then
      if target then finish();return end
      self:_prompt("Tamanho do quadro do atlas (vazio = imagem)","",function(value)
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
  if self.dialogueForm and not self.modal then return self:_dialogueInput(text) end
  if self.modal then
    if not self.modal.multiline then text=text:gsub("[\\r\\n]"," ") end
    local ok,err=pcall(Buffer.insert,self.modal,text);if not ok then self.c.status=tostring(err) end
  end
end
function Shell:keypressed(key,ctrl,shift)
  if self.closed then return end
  if self.c.preview.player then
    if key=="escape" then
      if self.c.preview.player.historyView then return self.c.preview.player:closeHistory() end
      if self.c.preview.player:cancelStoryCall() then return true end
      if self.c.preview.player.activity then return self.c.preview.player:cancelActivity() end
      return self.c:stopPreview()
    end
    return self.c.preview.player:dispatch("keypressed",key)
  end
  if self.modal then
    if key=="escape" then self.modal=nil
    elseif key=="return" and self.modal.multiline and not ctrl then self:textinput("\n")
    elseif key=="return" then self:_apply()
    elseif ctrl and key=="a" then Buffer.key(self.modal,"all")
    elseif ctrl and key=="v" and self.options.getClipboard then self:textinput(self.options.getClipboard())
    elseif ctrl and key=="c" and self.options.setClipboard and self.modal.all then self.options.setClipboard(self.modal.value)
    elseif key=="left" or key=="right" or key=="home" or key=="end" or key=="delete" or key=="backspace" then Buffer.key(self.modal,key)
    end
    return
  end
  if self.dialogueForm then return self:_dialogueKey(key,ctrl) end
  if self.elementPicker then if key=="escape" then self.elementPicker=nil end;return end
  if ctrl and key=="s" then return self.c:save()
  elseif ctrl and key=="z" then return self.c:history(shift==true)
  elseif ctrl and key=="y" then return self.c:history(true)
  elseif key=="f6" then return self:_preview()
  elseif key=="f7" then return self:_preview(true)
  elseif key=="f8" then self:goHome();return
  elseif key=="escape" then self.mapStroke=nil;self.mapPan=nil;self.regionMode=nil;self.regionDrag=nil;self.drag=nil;self.pan=nil;self.storyDrag=nil;self.storyPicker=nil;self.graphPan=nil;self.graphLink=nil
  elseif key=="g" then self.tool="move"
  elseif key=="r" then self.tool="rotate"
  elseif key=="s" and not ctrl then self.tool="scale" end
end
function Shell:pointer(phase,x,y,button)
  if self.closed then return end
  if self.c.preview.player then return self.c.preview.player:dispatch("pointer","mouse",button,phase,x,y,self.width,self.height) end
  if self.dialogueForm or self.elementPicker or self.screen=="home" or self.screen=="projects" or self.tab=="asset" then
    if phase=="down" and button==1 then for i=#self.hits,1,-1 do local hit=self.hits[i];if inside(hit.r,x,y) then hit.fn();return end end end
    return
  end
  local v=self.view
  if button==3 and self.tab=="map" then
    if phase=="down" and not self.modal and inside(self.mapGrid,x,y) then self.mapPan={x=x,y=y,col=self.mapCol,row=self.mapRow}
    elseif phase=="move" and self.mapPan then self.mapCol=math.max(1,self.mapPan.col+math.floor((self.mapPan.x-x)/24));self.mapRow=math.max(1,self.mapPan.row+math.floor((self.mapPan.y-y)/24))
    elseif phase=="up" then self.mapPan=nil end
    return
  end
  if button==3 and self.tab=="node" and self.storyMode=="graph" then
    if phase=="down" and inside(self.graphRect,x,y) and not self.modal then self.graphPan={x=x,y=y,px=self.graphX,py=self.graphY}
    elseif phase=="move" and self.graphPan then self.graphX,self.graphY=Graph.pan(self.graph,self.graphRect,self.graphPan.px+x*-1+self.graphPan.x,self.graphPan.py+y*-1+self.graphPan.y)
    elseif phase=="up" then self.graphPan=nil end
    return
  end
  if button==3 then
    if phase=="down" and not self.modal and v and inside(v.clip,x,y) then self.pan={x=x,y=y,px=self.panX,py=self.panY}
    elseif phase=="move" and self.pan then self.panX=self.pan.px+x-self.pan.x;self.panY=self.pan.py+y-self.pan.y
    elseif phase=="up" then self.pan=nil end
    return
  end
  if button~=1 then return end
  if phase=="down" then
    for i=#self.hits,1,-1 do local hit=self.hits[i];if inside(hit.r,x,y) then hit.fn();return end end
    if not self.modal and self.tab=="map" then
      local grid=self.mapGrid;local cx,cy=Brush.cell(grid,x,y)
      if cx then
        self.mapStroke={doc=grid.doc,revision=grid.revision,name=grid.name,layer=grid.layer,scene=grid.scene,grid=grid,brush=Brush.new(self.mapFrame,grid.mapW,grid.mapH)}
        Brush.add(self.mapStroke.brush,cx,cy)
      end
      return
    end
    if not self.modal and self.tab=="node" and self.storyMode=="stage" and not self.storyPicker then
      local mode=self.regionMode
      if mode then
        local doc=self.c:document()
        if mode.doc~=doc or mode.revision~=doc.revision or mode.node~=self.c.selection.id then self.regionMode=nil
        elseif inside(self.activityStage,x,y) then
          self.regionDrag={x=x,y=y,stage=self.activityStage,mode=mode};return
        else return end
      end
      self.storyDrag=self.storyStage:begin(self.c,self.c.selection.id,x,y)
      return
    end
    if not self.modal and v and inside(v.clip,x,y) then
      local wx,wy=Tools.world(v,x,y)
      local id
      -- Selected origin and empty objects remain selectable; sprites use actual transformed bounds.
      for i=#self.markers,1,-1 do local m=self.markers[i]
        if math.abs(x-m.x)<=12 and math.abs(y-m.y)<=12 then id=m.id;break end
      end
      id=id or self.stageView:hit(wx,wy)
      if id and self.c:select("object",id,self.c.sceneId) then
        if self:_isCinematic() and self.cinematicDock then return end
        local o=self.c:selectedObject()
        local _,byId=self.c:worldObjects()
        local parent=o.parent and byId[o.parent].matrix
        local d,err=Tools.begin(self.tool,o,parent,wx,wy)
        if d then d.revision=self.c:document().revision;d.doc=self.c:document();d.scene=self.c.sceneId;self.drag=d
        else self.c.status=err end
      else self.c.selection:clear() end
    end
  elseif self.mapStroke and (phase=="move" or phase=="up") then
    local s=self.mapStroke;local cx,cy=Brush.cell(s.grid,x,y)
    if cx then Brush.add(s.brush,cx,cy) else s.brush.lastX=nil;s.brush.lastY=nil end
    if phase=="up" then
      self.mapStroke=nil
      if self.c:document()==s.doc and s.doc.revision==s.revision and self.c.sceneId==s.scene then self.c:command("paintMap",s.name,s.layer,s.brush.cells,s.grid.frameLimit) end
    end
  elseif self.regionDrag and phase=="move" then
    self.regionDrag.mx=x;self.regionDrag.my=y
  elseif self.regionDrag and phase=="up" then
    local q=self.regionDrag;self.regionDrag=nil;self.regionMode=nil
    local doc=self.c:document();local mode=q.mode
    if doc==mode.doc and doc.revision==mode.revision and self.c.selection.id==mode.node then
      local a=self.c:definition().story.nodes[mode.node].activity
      local region=Region.fromDrag(q.stage,q.x,q.y,x,y,a.region and a.region.hidden)
      if region then self.c:command("setActivityRegion",mode.node,region) else self.c.status="Hotspot too small" end
    end
  elseif self.storyDrag and phase=="move" then
    self.storyDrag.mx=x;self.storyDrag.my=y
  elseif self.storyDrag and phase=="up" then
    local drag=self.storyDrag;self.storyDrag=nil;self.storyStage:commit(self.c,drag,x,y)
  elseif self.drag and v and phase=="move" then
    local d=self.drag;local wx,wy=Tools.world(v,x,y)
    d.values=Tools.change(d,wx,wy,self.snap)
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
  if self.modal or self.dialogueForm or self.drag or self.pan or self.mapStroke or self.mapPan then return end
  if self.tab=="asset" and not self.elementPicker then self.libraryOffset=math.max(0,(self.libraryOffset or 0)-math.floor(y));return end
  if self.elementPicker then self.elementPicker.offset=math.max(0,self.elementPicker.offset-math.floor(y*3));return end
  if self.screen=="home" or self.screen=="projects" then self.homeOffset=math.max(0,(self.homeOffset or 0)-math.floor(y*3));return end
  if self.tab=="node" and x and inside(self.storyRect,x,mouseY) then
    if self.storyMode=="theme" then self.themeOffset=math.max(0,(self.themeOffset or 0)-math.floor(y*3))
    elseif self.storyMode=="cast" then self.castOffset=math.max(0,(self.castOffset or 0)-math.floor(y*3))
    elseif self.storyPicker then self.storyPicker.offset=math.max(0,(self.storyPicker.offset or 0)-math.floor(y*3))
    elseif self.storyMode=="graph" and self.graph then self.graphX,self.graphY=Graph.pan(self.graph,self.graphRect,self.graphX,self.graphY-y*75)
    else self.storyOffset=math.max(0,(self.storyOffset or 0)-math.floor(y*3)) end
  elseif self.tab=="map" and x and inside(self.mapGrid,x,mouseY) then
    self.mapRow=math.max(1,self.mapRow-math.floor(y*3))
  elseif self.tab=="event" and x and inside(self.eventRect,x,mouseY) then
    self.eventOffset=math.max(0,(self.eventOffset or 0)-math.floor(y*3))
  elseif self.tab=="animation" and x and inside(self.timelineRect,x,mouseY) then
    self.timeline.offset=math.max(0,(self.timeline.offset or 0)-math.floor(y*3))
  elseif self:_is2D() and x and inside(self.objectListRect,x,mouseY) then
    self.offset=math.max(0,(self.offset or 0)-math.floor(y*3))
  elseif x and inside(self.inspectorRect,x,mouseY) then
    self.inspectorOffset=math.max(0,math.min(self.inspectorMax or 0,self.inspectorOffset-y*62))
  elseif x and self.view and inside(self.view.clip,x,mouseY) then
    self.zoom,self.panX,self.panY=Tools.zoom(self.view,self.zoom,self.panX,self.panY,y,x,mouseY)
  else self.offset=math.max(0,self.offset-math.floor(y*3)) end
end
function Shell:update(dt)
  if self.closed then return end
  if self.c.preview.player then self.c.preview.player:update(dt)
  elseif self:_is2D() and self:_isCinematic() and self.cinematicDock then self:_cinematicUpdate(dt)
  elseif self.tab=="animation" then self.timeline:update(dt)
  elseif self.animate then if self.tab=="node" then self.storyStage:update(dt) else self.stageView:update(dt) end end
end
function Shell:quit()
  if self.closed then return false end
  local d=self.c:document()
  if self.dialogueForm then self.c.status="Aplique ou cancele a fala antes de sair.";return true end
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
require("editor.studio_navigation").install(Shell)
require("editor.studio_elements").install(Shell)
require("editor.studio_library").install(Shell)
require("editor.studio_2d").install(Shell)
require("editor.studio_cinematic").install(Shell)
return Shell
