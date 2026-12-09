-- Narrative authoring, using the same validated transactions as scene editing.
local Data=require("engine.game_data")
local S={}
local function copy(v)return Data.decode(Data.encode(v))end
local function story(d)return assert(d.story,"project has no story")end
local function node(d,name)return assert(story(d).nodes[name],"unknown node")end
local function id(v)
  assert(type(v)=="string" and #v<=64 and v:match("^[A-Za-z0-9_%-]+$"),"invalid ID");return v
end
-- Explicit link fields only: never rewrite dialogue or variable values.
local function links(n,fn)
  for _,k in ipairs({"next","yes","no","target","fallback"}) do
    if n[k]~=nil then fn(n,k,k) end
  end
  if n.kind=="choice" then
    for i,o in ipairs(n.options) do fn(o,"next","choice "..i) end
  end
end
function S.storyLinks(d,name)
  local out={}
  links(node(d,name),function(t,k,label)out[#out+1]={target=t[k],label=label}end)
  return out
end
function S.createStory(doc)
  return doc:edit("Create story",function(d)
    assert(not d.story,"story already exists")
    d.story={start="start",nodes={start={kind="end"}}}
  end)
end
function S.addNode(doc,name,definition)
  return doc:edit("Add narrative node",function(d)
    local s=story(d);id(name);assert(not s.nodes[name],"node already exists")
    s.nodes[name]=copy(definition or {kind="end"})
  end)
end
function S.replaceNode(doc,name,definition)
  return doc:edit("Replace narrative node",function(d)
    node(d,name);d.story.nodes[name]=copy(definition)
  end)
end
function S.patchNode(doc,name,values)
  return doc:edit("Edit narrative node",function(d)
    local n=node(d,name)
    for k,v in pairs(copy(values)) do assert(k~="kind","use replaceNode for kind changes");n[k]=v end
  end)
end
function S.renameNode(doc,old,new)
  return doc:edit("Rename narrative node",function(d)
    local s=story(d);local n=node(d,old);id(new)
    if old==new then return end
    assert(not s.nodes[new],"node already exists")
    s.nodes[new]=n;s.nodes[old]=nil
    if s.start==old then s.start=new end
    for _,v in pairs(s.nodes) do links(v,function(t,k)if t[k]==old then t[k]=new end end) end
    for _,scene in pairs(d.scenes) do for _,rule in ipairs(scene.logic and scene.logic.rules or {}) do
      for _,a in ipairs(rule.actions) do if a.op=="call_story" and a.target==old then a.target=new end end
    end end
  end)
end
function S.removeNode(doc,name)
  return doc:edit("Remove narrative node",function(d)
    local s=story(d);node(d,name);assert(s.start~=name,"cannot remove start node")
    for key,n in pairs(s.nodes) do if key~=name then
      links(n,function(t,k)assert(t[k]~=name,"node is referenced by "..key)end)
    end end
    s.nodes[name]=nil
  end)
end
function S.setStoryStart(doc,name)
  return doc:edit("Story start",function(d)node(d,name);d.story.start=name end)
end
function S.setChoice(doc,name,index,definition)
  return doc:edit("Edit choice",function(d)
    local n=node(d,name);assert(n.kind=="choice","choice node required")
    assert(type(index)=="number" and index%1==0 and index>=1 and index<=#n.options+1,"invalid option index")
    n.options[index]=copy(definition)
  end)
end
function S.patchChoice(doc,name,index,key,value)
  return doc:edit("Edit choice field",function(d)
    local n=node(d,name);assert(n.kind=="choice","choice node required")
    local option=assert(n.options[index],"unknown choice")
    assert(key=="text" or key=="next","invalid choice field")
    assert(type(value)=="string" and value:match("%S"),"choice value required")
    if key=="next" then node(d,value) end
    option[key]=value
  end)
end
function S.removeChoice(doc,name,index)
  return doc:edit("Remove choice",function(d)
    local n=node(d,name);assert(n.kind=="choice" and n.options[index],"unknown option")
    table.remove(n.options,index)
  end)
end
function S.setFallback(doc,name,target)
  return doc:edit("Choice fallback",function(d)local n=node(d,name);assert(n.kind=="choice");n.fallback=target end)
end
function S.setStoryVariable(doc,key,value)
  return doc:edit("Story variable",function(d)
    local s=story(d);id(key);s.variables=s.variables or {};s.variables[key]=value
  end)
end
function S.declareGame(doc,name)
  return doc:edit("Declare independent game",function(d)d.games[id(name)]=true end)
end
function S.setBackground(doc,name,asset)
  return doc:edit("Background catalog",function(d)
    d.catalog=d.catalog or {};d.catalog.backgrounds=d.catalog.backgrounds or {}
    d.catalog.backgrounds[id(name)]={asset=asset}
  end)
end
function S.setExpression(doc,name,expression,definition)
  return doc:edit("Character expression",function(d)
    d.catalog=d.catalog or {};d.catalog.characters=d.catalog.characters or {}
    local c=d.catalog.characters[id(name)] or {expressions={}}
    c.expressions[id(expression)]=copy(definition);d.catalog.characters[name]=c
  end)
end
function S.setNodeBackground(doc,name,background)
  return doc:edit("Node background",function(d)
    local n=node(d,name);n.view=n.view or {};n.view.background=background
  end)
end
function S.setActor(doc,name,actor)
  return doc:edit("Node actor",function(d)
    local n=node(d,name);n.view=n.view or {};n.view.actors=n.view.actors or {}
    local actors=n.view.actors
    for i,a in ipairs(actors) do if a.id==actor.id then actors[i]=copy(actor);return end end
    actors[#actors+1]=copy(actor)
  end)
end
function S.removeActor(doc,name,actor)
  return doc:edit("Remove actor",function(d)
    local n=node(d,name)
    for i,a in ipairs(n.view and n.view.actors or {}) do if a.id==actor then table.remove(n.view.actors,i);return end end
    error("unknown actor")
  end)
end
function S.setNodeAudio(doc,name,channel,directive)
  return doc:edit("Node audio",function(d)
    local n=node(d,name);n.audio=n.audio or {};n.audio[channel]=directive
  end)
end
-- Typed values: strings remain strings unless explicitly prefixed.
function S.scalar(text)
  if text=="true" then return true elseif text=="false" then return false end
  if text:sub(1,2)=="n:" then
    local n=tonumber(text:sub(3));assert(n and n==n and math.abs(n)<math.huge,"invalid number");return n
  end
  if text:sub(1,2)=="s:" then return text:sub(3) end
  return text
end
function S.formatScalar(v)
  if type(v)=="number" then return "n:"..tostring(v) end
  if type(v)=="boolean" then return tostring(v) end
  return "s:"..tostring(v)
end
-- Quick authoring: IDs are generated, references committed atomically.
local function fresh(t,prefix)
  local i=1
  while t[prefix.."_"..i] do i=i+1 end
  return prefix.."_"..i
end
local function visible(n)
  assert(n.kind=="say" or n.kind=="choice" or n.kind=="end","select a visual node")
end
function S.useBackgroundAsset(doc,name,asset)
  return doc:edit("Choose background image",function(d)
    local n=node(d,name);visible(n)
    local a=assert(d.assets[asset],"unknown image")
    assert(a.kind=="image" or a.kind=="atlas","visual asset required")
    d.catalog=d.catalog or {};d.catalog.backgrounds=d.catalog.backgrounds or {}
    local b=d.catalog.backgrounds
    local key=asset
    if b[key] and (b[key].asset~=asset or b[key].animation or b[key].frame) then key=fresh(b,"background") end
    b[key]=b[key] or {asset=asset}
    n.view=n.view or {};n.view.background=key
  end)
end
function S.useCharacterAsset(doc,name,asset)
  return doc:edit("Add character image",function(d)
    local n=node(d,name);visible(n)
    local a=assert(d.assets[asset],"unknown image")
    assert(a.kind=="image" or a.kind=="atlas","visual asset required")
    d.catalog=d.catalog or {};d.catalog.characters=d.catalog.characters or {}
    local chars=d.catalog.characters;local key=asset
    if chars[key] and (not chars[key].expressions.default or chars[key].expressions.default.asset~=asset or chars[key].expressions.default.rig or chars[key].expressions.default.animation or chars[key].expressions.default.frame) then
      key=fresh(chars,"character")
    end
    chars[key]=chars[key] or {expressions={default={asset=asset}}}
    n.view=n.view or {};n.view.actors=n.view.actors or {}
    for _,actor in ipairs(n.view.actors) do if actor.id==key then return end end
    local positions={.5,.25,.75,.125,.875}
    n.view.actors[#n.view.actors+1]={id=key,expression="default",x=positions[#n.view.actors+1] or .5,y=.85,height=.8}
  end)
end
function S.appendDialogue(doc,name,speaker,text)
  return doc:edit("Add dialogue",function(d)
    local n=node(d,name);local nodes=d.story.nodes
    assert(n.kind=="say" or n.kind=="end","select a dialogue or ending")
    if n.kind=="end" then
      local ending=fresh(nodes,"end")
      nodes[ending]={kind="end",view=n.view and copy(n.view)}
      n.kind="say";n.speaker=speaker;n.text=text;n.next=ending
    else
      local nextId=fresh(nodes,"dialogue")
      nodes[nextId]={kind="say",speaker=speaker,text=text,next=n.next,view=n.view and copy(n.view)}
      n.next=nextId
    end
  end)
end
function S.branchEnding(doc,name,first,second)
  return doc:edit("Create two routes",function(d)
    local n=node(d,name);assert(n.kind=="end","select an ending to branch")
    local nodes=d.story.nodes
    local a=fresh(nodes,"route");nodes[a]={kind="end",view=n.view and copy(n.view)}
    local b=fresh(nodes,"route");nodes[b]={kind="end",view=n.view and copy(n.view)}
    n.kind="choice";n.options={{text=first,next=a},{text=second,next=b}}
  end)
end
function S.retargetLink(doc,name,label,destination)
  return doc:edit("Reconnect narrative link",function(d)
    local n=node(d,name);node(d,destination)
    local changed=false
    links(n,function(t,k,l)
      if l==label then t[k]=destination;changed=true end
    end)
    assert(changed,"unknown narrative link")
  end)
end
-- Catalog entries are reusable; changing expression keeps the actor transform.
function S.useCatalogCharacter(doc,name,character,expression)
  return doc:edit("Choose character expression",function(d)
    local n=node(d,name);visible(n)
    local c=assert(d.catalog and d.catalog.characters and d.catalog.characters[character],"unknown character")
    assert(c.expressions[expression],"unknown expression")
    n.view=n.view or {};n.view.actors=n.view.actors or {}
    for _,a in ipairs(n.view.actors) do
      if a.id==character then a.expression=expression;return end
    end
    local positions={.5,.25,.75,.125,.875}
    n.view.actors[#n.view.actors+1]={id=character,expression=expression,x=positions[#n.view.actors+1] or .5,y=.85,height=.8}
  end)
end
function S.addCatalogExpression(doc,name,character,expression,asset)
  return doc:edit("Create and use expression",function(d)
    local n=node(d,name);visible(n)
    local a=assert(d.assets[asset],"unknown asset")
    assert(a.kind=="image" or a.kind=="atlas","visual asset required")
    local c=assert(d.catalog and d.catalog.characters and d.catalog.characters[character],"unknown character")
    id(expression);assert(not c.expressions[expression],"expression already exists")
    c.expressions[expression]={asset=asset}
    n.view=n.view or {};n.view.actors=n.view.actors or {}
    for _,actor in ipairs(n.view.actors) do if actor.id==character then actor.expression=expression;return end end
    local positions={.5,.25,.75,.125,.875}
    n.view.actors[#n.view.actors+1]={id=character,expression=expression,x=positions[#n.view.actors+1] or .5,y=.85,height=.8}
  end)
end
function S.renameExpression(doc,character,old,new)
  return doc:edit("Rename expression",function(d)
    local c=assert(d.catalog and d.catalog.characters and d.catalog.characters[character],"unknown character")
    local v=assert(c.expressions[old],"unknown expression");id(new)
    if old==new then return end
    assert(not c.expressions[new],"expression already exists")
    c.expressions[new]=v;c.expressions[old]=nil
    for _,n in pairs(d.story and d.story.nodes or {}) do
      for _,a in ipairs(n.view and n.view.actors or {}) do
        if a.id==character and (a.expression or "default")==old then a.expression=new end
      end
    end
  end)
end
function S.removeExpression(doc,character,expression)
  return doc:edit("Remove unused expression",function(d)
    local c=assert(d.catalog and d.catalog.characters and d.catalog.characters[character],"unknown character")
    assert(c.expressions[expression],"unknown expression")
    c.expressions[expression]=nil
    -- Project validation rejects referenced or last expression.
  end)
end
function S.setNovelTheme(doc,values)
  return doc:edit("Novel theme",function(d)
    d.presentation=d.presentation or {};d.presentation.theme=d.presentation.theme or {}
    for k,v in pairs(copy(values)) do d.presentation.theme[k]=v end
  end)
end
function S.resetNovelTheme(doc)
  return doc:edit("Reset novel theme",function(d)
    if d.presentation then d.presentation.theme=nil end
  end)
end
function S.setTransition(doc,name,duration)
  return doc:edit("Narrative transition",function(d)
    local n=node(d,name);visible(n);n.view=n.view or {};n.view.duration=duration
  end)
end
-- Insertion preserves the existing dialogue and continuation.
function S.insertSceneGame(doc,name,sceneName,result)
  return doc:edit("Insert 2D minigame",function(d)
    local n=node(d,name);assert(n.kind=="say" or n.kind=="end","select a dialogue or ending")
    local scene=assert(d.scenes[id(sceneName)],"unknown 2D scene")
    assert(scene.logic,"create scene events first")
    id(result)
    local gameId=fresh(d.games,"scene_game")
    d.games[gameId]={scene=sceneName,result=result}
    local nodes=d.story.nodes
    if n.kind=="say" then
      local nextId=fresh(nodes,"minigame")
      nodes[nextId]={kind="minigame",scene=gameId,resultVar=result,next=n.next}
      n.next=nextId
    else
      local ending=fresh(nodes,"end")
      nodes[ending]=copy(n)
      nodes[name]={kind="minigame",scene=gameId,resultVar=result,next=ending}
    end
  end)
end
-- A cinematic uses the independent scene host and finishes at timeline duration.
local function cinematicGame(d,name)
  assert(d.cinematics and d.cinematics[id(name)],"unknown cinematic scene")
  local best
  for key,v in pairs(d.games) do
    if type(v)=="table" and v.cinematic==true and v.scene==name and (not best or key<best) then best=key end
  end
  if best then return best end
  local key=fresh(d.games,"cinematic")
  d.games[key]={scene=name,cinematic=true}
  return key
end
function S.insertCinematic(doc,name,sceneName)
  return doc:edit("Insert cinematic scene",function(d)
    local n=node(d,name);assert(n.kind=="say" or n.kind=="end","select a dialogue or ending")
    local game=cinematicGame(d,sceneName);local nodes=d.story.nodes
    if n.kind=="say" then
      local nextId=fresh(nodes,"cinematic")
      nodes[nextId]={kind="minigame",scene=game,discardResult=true,next=n.next}
      n.next=nextId
    else
      local ending=fresh(nodes,"end");nodes[ending]=copy(n)
      nodes[name]={kind="minigame",scene=game,discardResult=true,next=ending}
    end
  end)
end
function S.setCinematicActivity(doc,name,sceneName,label)
  return doc:edit("Optional cinematic scene",function(d)
    local n=node(d,name);visible(n)
    local region=n.activity and n.activity.region
    n.activity={game=cinematicGame(d,sceneName),label=label,region=region}
  end)
end
-- Optional activity is a button on a visible node, not a narrative transition.
function S.setSceneActivity(doc,name,sceneName,label,finishVar,resultVar)
  return doc:edit("Optional 2D activity",function(d)
    local n=node(d,name);visible(n)
    local s=assert(d.scenes[id(sceneName)],"unknown scene")
    assert(s.logic,"create scene logic first");id(finishVar)
    if resultVar then id(resultVar) end
    local gameId
    for k,v in pairs(d.games) do if type(v)=="table" and v.scene==sceneName and v.result==finishVar then
      if not gameId or k<gameId then gameId=k end
    end end
    if not gameId then gameId=fresh(d.games,"scene_game");d.games[gameId]={scene=sceneName,result=finishVar} end
    local region=n.activity and n.activity.region
    n.activity={game=gameId,label=label,resultVar=resultVar,region=region}
  end)
end
function S.clearActivity(doc,name)
  return doc:edit("Remove optional activity",function(d)node(d,name).activity=nil end)
end
function S.setActivityRegion(doc,name,region)
  return doc:edit("Activity hotspot",function(d)
    local a=assert(node(d,name).activity,"no activity on node")
    a.region=region and copy(region) or nil
  end)
end
function S.setMainMenu(doc,enabled)
  return doc:edit("Main menu",function(d)
    assert(type(enabled)=="boolean" and d.story,"story required")
    d.presentation=d.presentation or {};d.presentation.menu=enabled
  end)
end
-- Use an existing sprite animation on a single scene element.
-- Do not overwrite expressions shared by other scenes.
function S.applySceneAnimation(doc,name,actorId,animation,clip)
  return doc:edit("Apply scene animation",function(d)
    local n=node(d,name);visible(n)
    local a=assert(d.animations[animation],"unknown animation")
    assert(a.clips[clip],"unknown clip")
    local v={asset=a.asset,animation=animation,clip=clip}
    n.view=n.view or {}
    d.catalog=d.catalog or {}
    if actorId==nil then
      d.catalog.backgrounds=d.catalog.backgrounds or {}
      local b=d.catalog.backgrounds
      local key
      for k,e in pairs(b) do if e.asset==v.asset and e.animation==animation and e.clip==clip then
        if not key or k<key then key=k end
      end end
      if not key then key=fresh(b,"animated_background");b[key]=v end
      n.view.background=key
    else
      local actor
      for _,q in ipairs(n.view.actors or {}) do if q.id==actorId then actor=q;break end end
      assert(actor,"actor is not on this scene")
      local expressions=d.catalog.characters[actorId].expressions
      local key
      for k,e in pairs(expressions) do if e.asset==v.asset and e.animation==animation and e.clip==clip then
        if not key or k<key then key=k end
      end end
      if not key then key=fresh(expressions,"animated");expressions[key]=v end
      actor.expression=key
    end
  end)
end
function S.insertChoices(doc,name,first,second)
  return doc:edit("Add choices after dialogue",function(d)
    local n=node(d,name);assert(n.kind=="say","dialogue required")
    assert(type(first)=="string" and #first>0 and type(second)=="string" and #second>0,"choice text required")
    local nodes=d.story.nodes
    local other=fresh(nodes,"route");nodes[other]={kind="end",view=n.view and copy(n.view)}
    local choice=fresh(nodes,"choice")
    nodes[choice]={kind="choice",view=n.view and copy(n.view),options={{text=first,next=n.next},{text=second,next=other}}}
    n.next=choice
  end)
end
return S
