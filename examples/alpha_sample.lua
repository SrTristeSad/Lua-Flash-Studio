-- Copy the bundled sample into an editable local project, never overwrite a user's work.
local Document=require("editor.document")
local Sample={}
function Sample.install(store)
  local def=require("examples.alpha_manifest")
  for _,id in ipairs(store:list()) do
    if id==def.id then return id,false end
    if id:lower()==def.id:lower() then return nil,"sample ID already in use" end
  end
  local ok,result=pcall(function()
    local doc=Document.fromDefinition(def)
    local storage=store:storage(def.id,true)
    local path=def.assets.signal.path
    local bytes=assert(store.fs.read(path),"bundled sample image missing")
    assert(storage.createExclusive(path,bytes))
    assert(doc:save(function(raw)return storage.write("project.lfs",raw)end))
    return def.id
  end)
  if not ok then return nil,tostring(result) end
  return result,true
end
return Sample
