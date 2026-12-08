-- Explicit authoring operations. Every command is one validated undo entry.
local Data=require("engine.game_data")
local C={}
local function copy(v) return Data.decode(Data.encode(v)) end
local function id(v)
  assert(type(v)=="string" and #v<=64 and v:match("^[A-Za-z0-9_%-]+$"),"invalid ID")
  return v
end
local function record(t,k)
  return assert(t[id(k)],"unknown ID: "..k)
end
local function vacant(t,k)
  id(k);assert(t[k]==nil,"ID already exists: "..k)
end
local function scene(d,k) return record(d.scenes,k) end
local function object(s,k)
  id(k)
  for i,o in ipairs(s.objects) do if o.id==k then return o,i end end
  error("unknown object: "..k,0)
end
local function freeObject(s,k)
  id(k)
  for _,o in ipairs(s.objects) do assert(o.id~=k,"object ID already exists") end
end
local function rename(t,old,new)
  local v=record(t,old)
  if old==new then return false end
  vacant(t,new);t[new]=v;t[old]=nil;return true
end
function C.setTitle(doc,title)
  return doc:edit("Project title",function(d) d.title=title end)
end
function C.setEntry(doc,kind,name)
  return doc:edit("Entry point",function(d) d.entry={kind=kind,id=name} end)
end
function C.addScene(doc,name)
  return doc:edit("Add scene",function(d) vacant(d.scenes,name);d.scenes[name]={objects={}} end)
end
function C.addCinematic(doc,name)
  return doc:edit("Create cinematic scene",function(d)
    vacant(d.scenes,name)
    d.scenes[name]={objects={},config={width=960,height=540}}
    d.cinematics=d.cinematics or {};d.cinematics[name]={duration=5}
  end)
end
function C.setCinematicDuration(doc,name,duration)
  return doc:edit("Cinematic duration",function(d)
    local c=record(d.cinematics or {},name);c.duration=duration
  end)
end
function C.setCinematicKey(doc,name,node,property,time,value,step)
  return doc:edit("Cinematic keyframe",function(d)
    local c=record(d.cinematics or {},name);object(scene(d,name),node)
    c.tracks=c.tracks or {};c.tracks[node]=c.tracks[node] or {}
    local tracks=c.tracks[node];local keys=tracks[property] or {}
    tracks[property]=keys
    local key={time=time,value=value,step=step}
    for i,k in ipairs(keys) do
      if k.time==time then keys[i]=key;return end
      if k.time>time then table.insert(keys,i,key);return end
    end
    keys[#keys+1]=key
  end)
end
function C.removeCinematicKey(doc,name,node,property,time)
  return doc:edit("Remove cinematic keyframe",function(d)
    local c=record(d.cinematics or {},name)
    local tracks=assert(c.tracks and c.tracks[node],"unknown cinematic node track")
    local keys=assert(tracks[property],"unknown cinematic track")
    for i,k in ipairs(keys) do if k.time==time then
      table.remove(keys,i)
      if #keys==0 then tracks[property]=nil end
      if not next(tracks) then c.tracks[node]=nil end
      if not next(c.tracks) then c.tracks=nil end
      return
    end end
    error("no keyframe at this time")
  end)
end
function C.duplicateScene(doc,source,name)
  return doc:edit("Duplicate scene",function(d)
    vacant(d.scenes,name);d.scenes[name]=copy(scene(d,source))
    if d.cinematics and d.cinematics[source] then d.cinematics[name]=copy(d.cinematics[source]) end
  end)
end
function C.renameScene(doc,old,new)
  return doc:edit("Rename scene",function(d)
    if rename(d.scenes,old,new) then
      if d.entry.kind=="scene" and d.entry.id==old then d.entry.id=new end
      if d.cinematics and d.cinematics[old] then rename(d.cinematics,old,new) end
      for _,s in pairs(d.scenes) do for _,o in ipairs(s.objects) do if o.instance==old then o.instance=new end end end
      for _,v in pairs(d.games) do if type(v)=="table" and v.scene==old then v.scene=new end end
    end
    -- Narrative minigame scene names refer to trusted game factories, not these scene IDs.
  end)
end
function C.removeScene(doc,name)
  return doc:edit("Remove scene",function(d)
    scene(d,name);assert(d.entry.kind~="scene" or d.entry.id~=name,"cannot remove entry scene")
    for _,s in pairs(d.scenes) do for _,o in ipairs(s.objects) do assert(o.instance~=name,"scene is instanced") end end
    d.scenes[name]=nil
    if d.cinematics then d.cinematics[name]=nil;if not next(d.cinematics) then d.cinematics=nil end end
  end)
end
function C.addObject(doc,sceneId,definition)
  return doc:edit("Add object",function(d)
    local s=scene(d,sceneId);freeObject(s,definition.id)
    s.objects[#s.objects+1]=copy(definition)
  end)
end
-- Node presets are a UI-level mapping to existing validated components.
function C.addTypedNode(doc,sceneId,name,kind,parent,resource)
  return doc:edit("Add scene node",function(d)
    local s=scene(d,sceneId);freeObject(s,name)
    if parent then object(s,parent) end
    local cfg=s.config or {}
    local o={id=name,parent=parent,transform={x=parent and 0 or (cfg.width or 640)/2,y=parent and 0 or (cfg.height or 360)/2}}
    if kind=="Sprite2D" then
      local a=record(d.assets,resource);assert(a.kind=="image" or a.kind=="atlas","image required")
      o.sprite={asset=resource}
    elseif kind=="AnimatedSprite2D" then
      local a=record(d.animations,resource);o.sprite={asset=a.asset,animation=resource}
    elseif kind=="SceneInstance" then
      scene(d,resource);o.instance=resource
    elseif kind=="RigidBody2D" or kind=="StaticBody2D" or kind=="KinematicBody2D" or kind=="Area2D" then
      assert(not parent,"physics bodies must be scene roots")
      s.config=s.config or {};s.config.physics=s.config.physics or {};s.config.bodies=s.config.bodies or {}
      local k=kind=="RigidBody2D" and "dynamic" or kind=="StaticBody2D" and "static" or "kinematic"
      s.config.bodies[name]={kind=k,shape="box",width=32,height=32,sensor=kind=="Area2D"}
    else assert(kind=="Node2D","unsupported node type") end
    s.objects[#s.objects+1]=o
  end)
end
-- Stable topological order, preserving original order whenever possible.
local function orderObjects(s)
  local pending,ordered,seen={}, {}, {}
  for _,o in ipairs(s.objects) do pending[#pending+1]=o end
  while #pending>0 do
    local nextPass={};local progress=false
    for _,o in ipairs(pending) do
      if not o.parent or seen[o.parent] then
        ordered[#ordered+1]=o;seen[o.id]=true;progress=true
      else nextPass[#nextPass+1]=o end
    end
    assert(progress,"cyclic or missing object parent");pending=nextPass
  end
  s.objects=ordered
end
function C.setParent(doc,sceneId,name,parent)
  return doc:edit("Reparent object",function(d)
    local s=scene(d,sceneId);local o=object(s,name)
    if parent~=nil then object(s,parent) end
    o.parent=parent;orderObjects(s)
  end)
end
function C.setTransform(doc,sceneId,name,values)
  return doc:edit("Edit transform",function(d)
    local o=object(scene(d,sceneId),name)
    o.transform=o.transform or {}
    for k,v in pairs(copy(values)) do o.transform[k]=v end
  end)
end
function C.setSprite(doc,sceneId,name,sprite)
  return doc:edit("Edit sprite",function(d)
    local o=object(scene(d,sceneId),name);o.sprite=sprite and copy(sprite) or nil
  end)
end
function C.setEnabled(doc,sceneId,name,value)
  return doc:edit("Object visibility",function(d)
    assert(type(value)=="boolean","enabled must be boolean")
    object(scene(d,sceneId),name).enabled=value
  end)
end
local function rewriteObject(s,old,new)
  for _,o in ipairs(s.objects) do if o.parent==old then o.parent=new end end
  local cfg=s.config or {}
  if cfg.bodies and cfg.bodies[old] then
    cfg.bodies[new]=cfg.bodies[old];cfg.bodies[old]=nil
  end
  for _,list in ipairs({cfg.joints or {},cfg.collisions or {}}) do
    for _,r in ipairs(list) do if r.a==old then r.a=new end;if r.b==old then r.b=new end end
  end
  for _,r in ipairs(s.logic and s.logic.rules or {}) do
    for _,a in ipairs(r.actions) do if a.object==old then a.object=new end end
  end
end
function C.renameObject(doc,sceneId,old,new)
  return doc:edit("Rename object",function(d)
    local s=scene(d,sceneId);local o=object(s,old)
    if old~=new then
      freeObject(s,new);o.id=new;rewriteObject(s,old,new)
      local c=d.cinematics and d.cinematics[sceneId]
      if c and c.tracks and c.tracks[old] then c.tracks[new]=c.tracks[old];c.tracks[old]=nil end
    end
  end)
end
-- Copy one object, including its body (if present), but not children,
-- joints, collision rules or visual event rules.
function C.duplicateObject(doc,sceneId,source,name)
  return doc:edit("Duplicate object",function(d)
    local s=scene(d,sceneId);local o=copy(object(s,source));freeObject(s,name)
    o.id=name;s.objects[#s.objects+1]=o
    local bodies=s.config and s.config.bodies
    if bodies and bodies[source] then bodies[name]=copy(bodies[source]) end
  end)
end
function C.removeObject(doc,sceneId,name,subtree)
  return doc:edit("Remove object",function(d)
    local s=scene(d,sceneId);object(s,name)
    local removing={[name]=true}
    for _,o in ipairs(s.objects) do
      if o.parent and removing[o.parent] then
        assert(subtree==true,"object has children")
        removing[o.id]=true
      end
    end
    local kept={}
    for _,o in ipairs(s.objects) do if not removing[o.id] then kept[#kept+1]=o end end
    -- Do not silently remove gameplay dependencies. Validation rejects
    -- dangling references in bodies, joints, collisions or logic.
    s.objects=kept
    -- Reject deletion of animated nodes until their tracks are removed.
    -- Manifest validation protects all existing timeline references.
  end)
end
local function visitAssets(d,fn)
  for _,a in pairs(d.animations) do fn(a,"asset") end
  for _,m in pairs(d.maps) do fn(m,"atlas") end
  for _,s in pairs(d.scenes) do
    for _,o in ipairs(s.objects) do if o.sprite then fn(o.sprite,"asset") end end
  end
  local cat=d.catalog or {}
  local function visual(v)
    if v.rig then
      for _,p in ipairs(v.rig.parts or {}) do fn(p,"asset") end
      for _,m in ipairs(v.rig.meshes or {}) do fn(m,"asset") end
    else fn(v,"asset") end
  end
  for _,v in pairs(cat.backgrounds or {}) do visual(v) end
  for _,c in pairs(cat.characters or {}) do for _,v in pairs(c.expressions) do visual(v) end end
  for _,n in pairs(d.story and d.story.nodes or {}) do
    for _,k in ipairs({"music","voice","effect"}) do
      local a=n.audio and n.audio[k]
      if type(a)=="table" then fn(a,"asset") end
    end
  end
end
function C.assetReferences(doc,name)
  local d=doc:definition();record(d.assets,name)
  local count=0
  visitAssets(d,function(t,k) if t[k]==name then count=count+1 end end)
  return count
end
-- Register metadata for an existing file. File selection, decoding and
-- copying belong to the import adapter, not document commands.
function C.addAsset(doc,name,definition)
  return doc:edit("Register asset",function(d)
    vacant(d.assets,name);d.assets[name]=copy(definition)
  end)
end
function C.renameAsset(doc,old,new)
  return doc:edit("Rename asset ID",function(d)
    if rename(d.assets,old,new) then
      visitAssets(d,function(t,k) if t[k]==old then t[k]=new end end)
    end
  end)
end
function C.removeAsset(doc,name)
  return doc:edit("Unregister asset",function(d)
    record(d.assets,name)
    visitAssets(d,function(t,k) assert(t[k]~=name,"asset is referenced") end)
    d.assets[name]=nil
  end)
end
function C.replaceAsset(doc,name,definition)
  return doc:edit("Replace asset metadata",function(d)
    record(d.assets,name);d.assets[name]=copy(definition)
  end)
end
function C.patchSprite(doc,sceneId,name,values)
  return doc:edit("Sprite properties",function(d)
    local s=assert(object(scene(d,sceneId),name).sprite,"object has no sprite")
    for k,v in pairs(copy(values)) do s[k]=v end
  end)
end
function C.setFrame(doc,sceneId,name,frame)
  return doc:edit("Sprite frame",function(d)
    local s=assert(object(scene(d,sceneId),name).sprite,"object has no sprite")
    s.frame=frame;s.animation=nil
  end)
end
function C.setAnimation(doc,sceneId,name,animation)
  return doc:edit("Assign animation",function(d)
    local s=assert(object(scene(d,sceneId),name).sprite,"object has no sprite")
    s.animation=animation;if animation then s.frame=nil end
  end)
end
function C.addAnimation(doc,name,atlas,clipName,clip)
  return doc:edit("Add sprite animation",function(d)
    vacant(d.animations,name);id(clipName)
    d.animations[name]={asset=atlas,initial=clipName,clips={[clipName]=copy(clip)}}
  end)
end
function C.setAnimationClip(doc,name,clipName,clip)
  return doc:edit("Edit animation clip",function(d)
    local a=record(d.animations,name);id(clipName);a.clips[clipName]=copy(clip)
  end)
end
function C.setInitialClip(doc,name,clipName)
  return doc:edit("Initial animation clip",function(d)
    record(d.animations,name).initial=id(clipName)
  end)
end
function C.removeAnimation(doc,name)
  return doc:edit("Remove animation",function(d)
    record(d.animations,name);d.animations[name]=nil
  end)
end
function C.removeAnimationClip(doc,name,clipName)
  return doc:edit("Remove animation clip",function(d)
    local a=record(d.animations,name);record(a.clips,clipName);a.clips[clipName]=nil
  end)
end
function C.setSceneDimensions(doc,sceneId,w,h)
  return doc:edit("Scene dimensions",function(d)
    local s=scene(d,sceneId);s.config=s.config or {};s.config.width=w;s.config.height=h
  end)
end
function C.setGravity(doc,sceneId,x,y)
  return doc:edit("Scene gravity",function(d)
    local s=scene(d,sceneId);s.config=s.config or {};s.config.physics=s.config.physics or {}
    s.config.physics.gravityX=x;s.config.physics.gravityY=y
  end)
end
function C.setBody(doc,sceneId,name,definition)
  return doc:edit("Physics body",function(d)
    local s=scene(d,sceneId);object(s,name)
    s.config=s.config or {};s.config.bodies=s.config.bodies or {}
    if definition then
      s.config.physics=s.config.physics or {};s.config.bodies[name]=copy(definition)
    else s.config.bodies[name]=nil end
  end)
end
function C.patchBody(doc,sceneId,name,values)
  return doc:edit("Body properties",function(d)
    local s=scene(d,sceneId)
    local body=assert(s.config and s.config.bodies and s.config.bodies[name],"object has no body")
    for k,v in pairs(copy(values)) do body[k]=v end
  end)
end
function C.addSceneInstance(doc,sceneId,name,source,parent)
  return doc:edit("Add scene instance",function(d)
    local s=scene(d,sceneId);scene(d,source);freeObject(s,name)
    s.objects[#s.objects+1]={id=name,instance=source,parent=parent,transform={x=0,y=0}}
  end)
end
function C.setSceneInstance(doc,sceneId,name,source)
  return doc:edit("Change scene instance",function(d)
    local o=object(scene(d,sceneId),name)
    assert(o.instance,"object is not an instance")
    scene(d,source);o.instance=source
  end)
end
local function logic(s)
  s.logic=s.logic or {variables={},rules={}}
  s.logic.variables=s.logic.variables or {};s.logic.rules=s.logic.rules or {}
  return s.logic
end
function C.setLogicVariable(doc,sceneId,key,value)
  return doc:edit("Logic variable",function(d)logic(scene(d,sceneId)).variables[key]=value end)
end
function C.setLogicRule(doc,sceneId,index,rule)
  return doc:edit("Logic rule",function(d)
    local s=scene(d,sceneId);local rules=logic(s).rules
    assert(type(index)=="number" and index%1==0 and index>=1 and index<=#rules+1,"invalid rule index")
    for _,a in ipairs(rule.actions or {}) do
      if a.op=="transform" then assert(not (s.config and s.config.bodies and s.config.bodies[a.object]),"physics owns this transform") end
    end
    rules[index]=copy(rule)
  end)
end
function C.removeLogicRule(doc,sceneId,index)
  return doc:edit("Remove logic rule",function(d)
    local rules=logic(scene(d,sceneId)).rules
    assert(type(index)=="number" and index%1==0 and rules[index],"unknown rule")
    table.remove(rules,index)
  end)
end
function C.addKeyBinding(doc,sceneId,action,key)
  return doc:edit("Keyboard binding",function(d)
    local s=scene(d,sceneId);s.config=s.config or {};s.config.bindings=s.config.bindings or {}
    local b=s.config.bindings[action] or {}
    for _,v in ipairs(b) do if v.kind=="key" and v.code==key then return end end
    b[#b+1]={kind="key",code=key};s.config.bindings[action]=b
  end)
end
function C.setCollisionRule(doc,sceneId,index,definition)
  return doc:edit("Collision event",function(d)
    local s=scene(d,sceneId);logic(s)
    s.config=s.config or {};s.config.collisions=s.config.collisions or {}
    local list=s.config.collisions
    assert(type(index)=="number" and index%1==0 and index>=1 and index<=#list+1,"invalid collision index")
    list[index]=copy(definition)
  end)
end
function C.removeCollisionRule(doc,sceneId,index)
  return doc:edit("Remove collision event",function(d)
    local s=scene(d,sceneId)
    local list=assert(s.config and s.config.collisions,"no collisions")
    assert(type(index)=="number" and index%1==0 and list[index],"invalid collision index")
    table.remove(list,index)
  end)
end
function C.setTouchControl(doc,sceneId,definition)
  return doc:edit("Touch control",function(d)
    local s=scene(d,sceneId);local a=copy(definition)
    s.config=s.config or {};local cfg=s.config
    cfg.bindings=cfg.bindings or {};cfg.controls=cfg.controls or {}
    local bindings=cfg.bindings[a.action] or {};local found=false
    for _,b in ipairs(bindings) do if b.kind=="virtual" and b.code==a.action then found=true end end
    if not found then bindings[#bindings+1]={kind="virtual",code=a.action} end
    cfg.bindings[a.action]=bindings
    for i,v in ipairs(cfg.controls) do if v.action==a.action then cfg.controls[i]=a;return end end
    cfg.controls[#cfg.controls+1]=a
  end)
end
function C.removeTouchControl(doc,sceneId,action)
  return doc:edit("Remove touch control",function(d)
    local s=scene(d,sceneId);local cfg=assert(s.config,"no scene config")
    local list=cfg.controls or {}
    for i,v in ipairs(list) do if v.action==action then
      table.remove(list,i)
      -- Keep other bindings and logic references intact.
      local kept={}
      for _,b in ipairs(cfg.bindings[action] or {}) do
        if b.kind~="virtual" or b.code~=action then kept[#kept+1]=b end
      end
      cfg.bindings[action]=kept
      return
    end end
    error("unknown touch control")
  end)
end
local function mapLayer(map,name)
  for i,l in ipairs(map.layers) do if l.name==name then return l,i end end
  error("unknown map layer")
end
function C.createSceneMap(doc,sceneId,name,atlas,w,h,size)
  return doc:edit("Create tilemap",function(d)
    local s=scene(d,sceneId);vacant(d.maps,name);record(d.assets,atlas)
    d.maps[name]={atlas=atlas,width=w,height=h,size=size,layers={{name="ground",tiles={}}}}
    s.config=s.config or {};s.config.map=name;s.config.mapColliders=nil
  end)
end
function C.assignSceneMap(doc,sceneId,name)
  return doc:edit("Assign tilemap",function(d)
    local s=scene(d,sceneId);record(d.maps,name);s.config=s.config or {}
    if s.config.map~=name then s.config.map=name;s.config.mapColliders=nil end
  end)
end
function C.addMapLayer(doc,name,layer)
  return doc:edit("Add map layer",function(d)
    local m=record(d.maps,name);id(layer)
    for _,v in ipairs(m.layers) do assert(v.name~=layer,"layer already exists") end
    m.layers[#m.layers+1]={name=layer,tiles={}}
  end)
end
function C.patchMapLayer(doc,name,layer,values)
  return doc:edit("Map layer properties",function(d)
    local l=mapLayer(record(d.maps,name),layer)
    for k,v in pairs(values) do
      assert(k=="visible" or k=="solid" or k=="parallax","invalid layer property")
      l[k]=v
    end
  end)
end
function C.setMapCollider(doc,sceneId,layer,enabled)
  return doc:edit("Tile collision layer",function(d)
    local s=scene(d,sceneId);local cfg=assert(s.config,"no scene config")
    local l=mapLayer(record(d.maps,cfg.map),layer)
    assert(type(enabled)=="boolean")
    local list=cfg.mapColliders or {};local out={}
    for _,v in ipairs(list) do if v~=layer then out[#out+1]=v end end
    if enabled then assert(l.solid,"mark layer solid first");out[#out+1]=layer;cfg.physics=cfg.physics or {} end
    cfg.mapColliders=out
  end)
end
function C.paintMap(doc,name,layer,cells,frameLimit)
  return doc:edit("Paint tile stroke",function(d)
    local m=record(d.maps,name);local l=mapLayer(m,layer)
    assert(type(frameLimit)=="number" and frameLimit%1==0 and frameLimit>=1 and frameLimit<=65535,"invalid atlas size")
    assert(type(cells)=="table" and #cells<=16384,"stroke limit")
    local values={}
    for _,v in ipairs(l.tiles or {}) do values[(v[2]-1)*m.width+v[1]]=v end
    for _,v in ipairs(cells) do
      local x,y,f=v[1],v[2],v[3]
      assert(x%1==0 and y%1==0 and x>=1 and x<=m.width and y>=1 and y<=m.height,"tile outside map")
      assert(f%1==0 and f>=0 and f<=frameLimit,"tile outside atlas")
      local k=(y-1)*m.width+x;values[k]=f~=0 and {x,y,f} or nil
    end
    local keys={};for k in pairs(values) do keys[#keys+1]=k end;table.sort(keys)
    l.tiles={};for _,k in ipairs(keys) do l.tiles[#l.tiles+1]=values[k] end
  end)
end
for k,v in pairs(require("editor.story_commands")) do
  if k~="storyLinks" and k~="scalar" and k~="formatScalar" then assert(not C[k]);C[k]=v end
end
return C
