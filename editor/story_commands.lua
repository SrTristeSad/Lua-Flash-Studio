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
return S
