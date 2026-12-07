-- Linked scene instances. Pure expansion; no Lua evaluation or shared runtime state.
local Composition={}
local function id(v)
  assert(type(v)=="string" and #v<=64 and v:match("^[A-Za-z0-9_%-]+$"),"invalid object or scene ID")
  return v
end
local function fields(t,allowed)
  assert(type(t)=="table","invalid scene or object")
  for k in pairs(t) do assert(allowed[k],"unknown composition field: "..tostring(k)) end
end
local function array(t)
  assert(type(t)=="table" and #t<=2048,"invalid scene objects")
  for k in pairs(t) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#t,"invalid object index") end
  for i=1,#t do assert(t[i]~=nil,"sparse objects") end
end
local function visualOnly(d)
  -- A nested visual scene cannot silently discard gameplay state.
  assert(d.logic==nil,"embedded scene has independent logic")
  for k in pairs(d.config or {}) do
    assert(k=="width" or k=="height","embedded scene has independent configuration: "..k)
  end
end
function Composition.expand(scenes,name)
  local result,active={},{}
  local function visit(sceneId,prefix,container,depth)
    assert(depth<=8,"scene instance nesting limit")
    assert(not active[sceneId],"cyclic scene instance: "..sceneId)
    local d=assert(scenes[id(sceneId)],"unknown instance scene")
    fields(d,{objects=true,logic=true,config=true})
    if container then visualOnly(d) end
    array(d.objects)
    active[sceneId]=true
    local seen={}
    for _,o in ipairs(d.objects) do
      fields(o,{id=true,parent=true,enabled=true,transform=true,sprite=true,instance=true})
      local key=id(o.id)
      assert(not seen[key],"duplicate object ID")
      if o.parent then assert(seen[id(o.parent)],"unknown parent") end
      seen[key]=true
      local full=prefix..key
      local parent=o.parent and prefix..o.parent or container
      assert(#result<2048,"expanded scene object limit")
      result[#result+1]={id=full,parent=parent,enabled=o.enabled,transform=o.transform,sprite=o.sprite}
      if o.instance~=nil then
        assert(not o.sprite,"instance root cannot also be a sprite")
        visit(id(o.instance),full..":",full,depth+1)
      end
    end
    active[sceneId]=nil
  end
  visit(id(name),"",nil,0)
  return result
end
-- Generated IDs contain colons; authored IDs cannot contain them.
function Composition.owner(runtimeId)
  assert(type(runtimeId)=="string")
  return runtimeId:match("^[^:]+")
end
return Composition
