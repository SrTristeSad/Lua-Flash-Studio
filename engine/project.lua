-- Versioned project manifest. Data only: no load(), require from paths, or factories.
local Data=require("engine.game_data")
local Scene=require("engine.scene")
local Composition=require("engine.composition")
local Cinematic=require("engine.cinematic_timeline")
local Tilemap=require("engine.tilemap")
local Narrative=require("engine.narrative")
local Animation=require("engine.sprite_animation")
local Logic=require("engine.visual_events")
local Config=require("engine.scene_config")
local Presentation=require("engine.project_presentation")
local Project={}
Project.__index=Project
local MAGIC="LUAFPROJECT 1\n"
local function integer(v,a,b)
  assert(type(v)=="number" and v%1==0 and v>=a and v<=b,"invalid integer")
  return v
end
local function num(v,a,b)
  assert(type(v)=="number" and v>=a and v<=b,"invalid number")
  return v
end
local function id(v)
  assert(type(v)=="string" and #v<=64 and v:match("^[A-Za-z0-9_%-]+$"),"invalid ID")
  return v
end
local function fields(t,allowed)
  assert(type(t)=="table","expected record")
  for k in pairs(t) do assert(allowed[k],"unknown field: "..tostring(k)) end
end
local function array(t,max)
  assert(type(t)=="table" and #t<=max,"invalid array")
  for k in pairs(t) do integer(k,1,#t) end
  for i=1,#t do assert(t[i]~=nil,"sparse array") end
  return t
end
local function dict(t,max)
  assert(type(t)=="table","invalid dictionary")
  local n=0
  for k in pairs(t) do id(k);n=n+1;assert(n<=max,"dictionary too large") end
  return t
end
local function boolean(v)
  assert(v==nil or type(v)=="boolean","invalid boolean")
end
local formats={image={png=true,jpg=true,jpeg=true},atlas={png=true,jpg=true,jpeg=true},audio={ogg=true,wav=true,mp3=true}}
local function path(p,kind)
  assert(type(p)=="string" and #p<=240 and p:sub(1,7)=="assets/" and p:sub(-1)~="/" and not p:find("//",1,true),"asset path must be inside assets/")
  for part in p:gmatch("[^/]+") do
    assert(part:match("^[A-Za-z0-9_%-][A-Za-z0-9_.%-]*$") and part:sub(-1)~=".","unsafe asset path")
    local base=part:match("^([^.]+)"):upper()
    assert(not ({CON=true,PRN=true,AUX=true,NUL=true})[base] and not base:match("^COM[1-9]$") and not base:match("^LPT[1-9]$"),"reserved filename")
  end
  local ext=p:match("%.([A-Za-z0-9]+)$")
  assert(ext and formats[kind][ext:lower()],"unsupported resource format")
end
local function clone(v) return Data.decode(Data.encode(v)) end
function Project:asset(name,kind)
  local a=assert(self.manifest.assets[id(name)],"unknown asset")
  assert(not kind or a.kind==kind,"asset type mismatch")
  return clone(a)
end
local function transform(t)
  fields(t,{x=true,y=true,rotation=true,scaleX=true,scaleY=true})
  for _,v in pairs(t) do num(v,-1000000,1000000) end
end
function Project:_sprite(s)
  fields(s,{asset=true,frame=true,animation=true,layer=true,z=true,pivotX=true,pivotY=true,flipX=true,flipY=true,visible=true,color=true})
  local a=self:asset(s.asset)
  assert(a.kind=="image" or a.kind=="atlas","sprite needs image or atlas")
  if s.frame~=nil then assert(a.kind=="atlas","frame needs atlas");integer(s.frame,1,65535) end
  if s.animation then
    assert(a.kind=="atlas","animation needs atlas")
    local d=assert(self.manifest.animations[s.animation],"unknown animation")
    assert(d.asset==s.asset,"animation atlas mismatch")
  end
  for _,k in ipairs({"layer","z"}) do if s[k]~=nil then num(s[k],-1000000,1000000) end end
  for _,k in ipairs({"pivotX","pivotY"}) do if s[k]~=nil then num(s[k],0,1) end end
  for _,k in ipairs({"flipX","flipY","visible"}) do boolean(s[k]) end
  if s.color then assert(#array(s.color,4)==4,"RGBA required");for _,v in ipairs(s.color) do num(v,0,1) end end
  local out=clone(s);out.asset=nil;out.animation=nil;out.path=a.path
  out.frameWidth=a.frameWidth;out.frameHeight=a.frameHeight
  return out
end
function Project:scene(name)
  local d=assert(self.manifest.scenes[id(name)],"unknown scene")
  fields(d,{objects=true,logic=true,config=true})
  local scene=Scene.new(name)
  for _,o in ipairs(Composition.expand(self.manifest.scenes,name)) do
    boolean(o.enabled)
    local object=scene:add(o.id,o.parent)
    object.enabled=o.enabled~=false
    if o.transform then
      transform(o.transform)
      for k,v in pairs(o.transform) do object.components.transform[k]=v end
    end
    if o.sprite then
      scene:attach(o.id,"sprite",self:_sprite(o.sprite))
      if o.sprite.animation then
        local a=self.manifest.animations[o.sprite.animation]
        local anim=Animation.new(clone(a.clips));anim:play(a.initial)
        scene:attach(o.id,"animation",anim)
      end
    end
  end
  if d.logic then scene.logic=Logic.new(scene,d.logic) end
  if d.config then Config.validate(self,scene,d.config) end
  return scene
end
function Project:sceneConfig(name)
  local d=assert(self.manifest.scenes[id(name)],"unknown scene")
  return clone(d.config or {})
end
function Project:map(name)
  local d=assert(self.manifest.maps[id(name)],"unknown map")
  fields(d,{width=true,height=true,size=true,atlas=true,layers=true})
  local a=self:asset(d.atlas,"atlas")
  local m=Tilemap.new(d.width,d.height,d.size)
  for _,l in ipairs(array(d.layers,32)) do
    fields(l,{name=true,solid=true,visible=true,parallax=true,tiles=true})
    boolean(l.solid);boolean(l.visible)
    local layer=m:addLayer(id(l.name),l)
    for _,cell in ipairs(array(l.tiles or {},16384)) do
      assert(#array(cell,3)==3,"tile must be x,y,frame")
      local x,y,frame=cell[1],cell[2],integer(cell[3],1,65535)
      assert(not layer.cells[m:_index(x,y)],"duplicate tile")
      m:set(l.name,x,y,frame)
    end
  end
  return m,a
end
-- Convert visual IDs to the existing Stage catalog without loading any Lua.
function Project:_expression(d)
  fields(d,{asset=true,frame=true,animation=true,clip=true})
  local a=self:asset(d.asset)
  assert(a.kind=="image" or a.kind=="atlas","invalid visual asset")
  local out={path=a.path,frameWidth=a.frameWidth,frameHeight=a.frameHeight}
  if d.frame~=nil then
    assert(a.kind=="atlas" and not d.animation,"static frame requires atlas")
    out.frame=integer(d.frame,1,65535)
  end
  if d.animation then
    local anim=assert(self.manifest.animations[id(d.animation)],"unknown visual animation")
    assert(a.kind=="atlas" and anim.asset==d.asset,"visual atlas mismatch")
    out.clips=clone(anim.clips);out.clip=d.clip or anim.initial
    assert(out.clips[id(out.clip)],"unknown visual clip")
  else assert(d.clip==nil,"clip requires animation") end
  return out
end
function Project:catalog()
  local d=self.manifest.catalog or {}
  fields(d,{backgrounds=true,characters=true})
  local result={backgrounds={},characters={}}
  for name,b in pairs(dict(d.backgrounds or {},256)) do
    result.backgrounds[name]=self:_expression(b)
  end
  for name,c in pairs(dict(d.characters or {},256)) do
    fields(c,{expressions=true})
    local expressions={}
    for expression,v in pairs(dict(c.expressions,128)) do
      if v.rig then fields(v,{rig=true});expressions[expression]=Presentation.rig(self,v.rig)
      else expressions[expression]=self:_expression(v) end
    end
    assert(next(expressions),"empty character")
    result.characters[name]={expressions=expressions}
  end
  return result
end
local function validateView(view,catalog)
  fields(view,{background=true,actors=true,duration=true})
  if view.duration~=nil then num(view.duration,0,10) end
  if view.background then assert(catalog.backgrounds[id(view.background)],"unknown background") end
  local seen={}
  for _,a in ipairs(array(view.actors or {},128)) do
    fields(a,{id=true,expression=true,x=true,y=true,height=true,z=true})
    local name=id(a.id)
    assert(not seen[name],"duplicate actor");seen[name]=true
    local c=assert(catalog.characters[name],"unknown character")
    assert(c.expressions[id(a.expression or "default")],"unknown expression")
    for _,k in ipairs({"x","y"}) do if a[k]~=nil then num(a[k],0,1) end end
    if a.height~=nil then num(a.height,.05,2) end
    if a.z~=nil then num(a.z,-9999,9999) end
  end
end
function Project:presentation() return Presentation.settings(self.manifest.presentation) end
function Project:story()
  local d=assert(self.manifest.story,"project has no story")
  fields(d,{start=true,nodes=true,variables=true})
  dict(d.nodes,4096)
  local catalog=self:catalog()
  for _,n in pairs(d.nodes) do
    assert(type(n)=="table","invalid node")
    if n.view then validateView(n.view,catalog) end
    if n.kind=="minigame" then
      local game=assert(self.manifest.games[n.scene],"undeclared game")
      local cinematic=type(game)=="table" and game.cinematic==true
      assert((n.discardResult==true)==cinematic,"cinematic result policy mismatch")
    end
    if n.activity then
      assert(n.kind=="say" or n.kind=="choice" or n.kind=="end","activity requires visible node")
      local a=n.activity;fields(a,{game=true,label=true,resultVar=true,region=true})
      local game=assert(self.manifest.games[id(a.game)],"undeclared activity")
      if type(game)=="table" and game.cinematic then assert(a.resultVar==nil,"cinematic activity has no result variable") end
      assert(type(a.label)=="string" and #a.label>0 and #a.label<=128,"invalid activity label")
      require("engine.text").validate(a.label)
      if a.resultVar then id(a.resultVar) end
      if a.region then
        fields(a.region,{x=true,y=true,w=true,h=true,hidden=true})
        local r=a.region
        for _,k in ipairs({"x","y","w","h"}) do num(r[k],0,1) end
        assert(r.w>0 and r.h>0 and r.x+r.w<=1.000001 and r.y+r.h<=1.000001,"activity region outside stage")
        boolean(r.hidden)
      end
    end
    if n.kind=="choice" then array(n.options,128) end
    Presentation.validateAudio(self,n)
  end
  return Narrative.new(clone(d.nodes),d.start,clone(d.variables or {}))
end
function Project.new(definition)
  local d=clone(definition)
  fields(d,{version=true,id=true,title=true,entry=true,assets=true,animations=true,scenes=true,maps=true,story=true,games=true,catalog=true,presentation=true,cinematics=true})
  assert(d.version==1,"unsupported project version");id(d.id)
  assert(type(d.title)=="string" and #d.title>0 and #d.title<=256,"invalid title")
  d.assets=d.assets or {};d.animations=d.animations or {};d.scenes=d.scenes or {};d.maps=d.maps or {};d.games=d.games or {}
  local self=setmetatable({manifest=d},Project)
  for _,a in pairs(dict(d.assets,512)) do
    fields(a,{kind=true,path=true,frameWidth=true,frameHeight=true})
    assert(formats[a.kind],"unknown resource type");path(a.path,a.kind)
    if a.kind=="atlas" then integer(a.frameWidth,1,4096);integer(a.frameHeight,1,4096)
    else assert(a.frameWidth==nil and a.frameHeight==nil,"frame size only for atlas") end
  end
  for _,a in pairs(dict(d.animations,128)) do
    fields(a,{asset=true,clips=true,initial=true})
    self:asset(a.asset,"atlas")
    for _,c in pairs(dict(a.clips,128)) do
      fields(c,{frames=true,fps=true,loop=true})
      assert(#array(c.frames,4096)>0,"empty animation")
      for _,v in ipairs(c.frames) do integer(v,1,65535) end
      num(c.fps,.001,240);boolean(c.loop)
    end
    assert(a.clips[id(a.initial)],"unknown initial clip")
  end
  Presentation.settings(d.presentation)
  self:catalog()
  -- Cinematic scenes share the scene dictionary but cannot contain gameplay state.
  -- Optional metadata keeps pre-cinematic projects readable and unchanged.
  for name,c in pairs(dict(d.cinematics or {},128)) do
    local s=assert(d.scenes[name],"unknown cinematic scene")
    Cinematic.validate(c,s)
    assert(not s.logic,"cinematic scene cannot contain game logic")
    for k in pairs(s.config or {}) do
      assert(k=="width" or k=="height","cinematic scene cannot contain gameplay configuration")
    end
  end
  for _,v in pairs(dict(d.games,128)) do
    if v~=true then
      fields(v,{scene=true,result=true,cinematic=true})
      assert(d.scenes[id(v.scene)],"unknown game scene")
      boolean(v.cinematic)
      if v.cinematic then
        assert(d.cinematics and d.cinematics[v.scene],"unknown cinematic scene")
        assert(v.result==nil,"cinematic completion is automatic")
      else
        assert(not (d.cinematics and d.cinematics[v.scene]),"cinematic scene is not a game")
        assert(type(v.result)=="string" and #v.result<=96 and v.result:match("^[A-Za-z0-9_.:%-]+$"),"invalid game result variable")
        assert(d.scenes[v.scene].logic,"scene game requires logic")
      end
    end
  end
  for name,s in pairs(dict(d.scenes,128)) do
    self:scene(name)
    for _,rule in ipairs(s.logic and s.logic.rules or {}) do
      for _,action in ipairs(rule.actions) do
        if action.op=="call_story" then
          local n=assert(d.story and d.story.nodes[id(action.target)],"unknown story call target")
          assert(n.kind=="say" or n.kind=="choice" or n.kind=="end","story call target must be a visible node")
        end
      end
    end
  end
  for name in pairs(dict(d.maps,64)) do self:map(name) end
  if d.story then self:story() end
  fields(d.entry,{kind=true,id=true})
  if d.entry.kind=="story" then assert(d.story and d.entry.id==nil,"invalid story entry")
  elseif d.entry.kind=="scene" then assert(d.scenes[id(d.entry.id)],"unknown entry scene")
  else error("unsupported project entry") end
  return self
end
function Project.encode(definition)
  local p=Project.new(definition)
  return MAGIC..Data.encode(p.manifest)
end
function Project.decode(bytes)
  assert(type(bytes)=="string" and #bytes<=2*1024*1024+#MAGIC and bytes:sub(1,#MAGIC)==MAGIC,"invalid project format")
  return Project.new(Data.decode(bytes:sub(#MAGIC+1)))
end
function Project:openEntry()
  local e=self.manifest.entry
  if e.kind=="story" then return "story",self:story() end
  return "scene",self:scene(e.id)
end
-- Explicit trusted adapter. Does not cache Sources; each playback owns its source.
function Project:audioFactory(audio)
  return function(name,mode)
    local a=self:asset(name,"audio")
    assert(mode=="static" or mode=="stream","invalid audio mode")
    return audio.newSource(a.path,mode)
  end
end
-- Optional graphics preflight before execution; verify real atlas bounds.
function Project:preflight(resources)
  local counts={}
  for name,a in pairs(self.manifest.assets) do
    if a.kind=="image" then resources:image(a.path)
    elseif a.kind=="atlas" then counts[name]=#resources:atlas(a.path,a.frameWidth,a.frameHeight).frames end
  end
  for _,a in pairs(self.manifest.animations) do
    for _,c in pairs(a.clips) do
      for _,f in ipairs(c.frames) do assert(f<=counts[a.asset],"animation frame outside atlas") end
    end
  end
  for _,d in pairs(self.manifest.scenes) do
    for _,o in ipairs(d.objects) do
      local s=o.sprite
      if s and s.frame then assert(s.frame<=counts[s.asset],"sprite frame outside atlas") end
    end
  end
  local catalog=self.manifest.catalog or {}
  local function checkVisual(v)
    if v.frame then assert(v.frame<=counts[v.asset],"visual frame outside atlas") end
  end
  for _,b in pairs(catalog.backgrounds or {}) do checkVisual(b) end
  for _,c in pairs(catalog.characters or {}) do for _,v in pairs(c.expressions) do checkVisual(v) end end
  for _,m in pairs(self.manifest.maps) do
    for _,l in ipairs(m.layers) do
      for _,c in ipairs(l.tiles or {}) do assert(c[3]<=counts[m.atlas],"tile outside atlas") end
    end
  end
  return true
end
return Project
