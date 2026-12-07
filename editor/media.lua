-- Import through the validated Core adapter, retain files on undo.
local Project=require("engine.project")
local Import=require("engine.media_import")
local Media={}
function Media.import(doc,id,ext,bytes,adapter,options)
  return doc:edit("Import asset",function(d)
    local candidate,err=Import.add(Project.new(d),id,ext,bytes,adapter,options)
    assert(candidate,err)
    d.assets=candidate.manifest.assets
  end)
end
-- Scope only asset-loading methods; preserve other graphics/audio methods.
function Media.backends(graphics,audio,root)
  if not root then return graphics,audio end
  local function path(p)
    assert(type(p)=="string" and p:sub(1,7)=="assets/","invalid asset path")
    return root.."/"..p
  end
  local g=setmetatable({newImage=function(p,...)return graphics.newImage(path(p),...)end},{__index=graphics})
  local a=audio and setmetatable({newSource=function(p,...)return audio.newSource(path(p),...)end},{__index=audio})
  return g,a
end
return Media
