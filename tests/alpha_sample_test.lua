local Store=require("editor.project_store")
local Sample=require("examples.alpha_sample")
local Document=require("editor.document")
local disk,dirs={["assets/alpha_signal.png"]="sample-image"},{}
local fs={createDirectory=function(p)dirs[p]=true;return true end,
  read=function(p)return disk[p]end,write=function(p,b)disk[p]=b;return true end,
  getInfo=function(p,kind)if disk[p] then return {type="file"} elseif dirs[p] and kind~="file" then return {type="directory"} end end,
  getDirectoryItems=function(p)
    local out,seen={},{}
    for _,t in ipairs({disk,dirs}) do for k in pairs(t) do
      if k:sub(1,#p+1)==p.."/" then local n=k:sub(#p+2):match("^[^/]+");if n and not seen[n] then seen[n]=true;out[#out+1]=n end end
    end end
    return out
  end}
local store=Store.new(fs)
local id,created=Sample.install(store);assert(id=="alpha-signal" and created)
local storage=store:storage(id)
assert(storage.read("assets/alpha_signal.png")=="sample-image")
local d=Document.fromBytes(storage.read("project.lfs"))
assert(d:edit("My sample",function(m)m.title="Edited sample" end))
assert(d:save(function(b)return storage.write("project.lfs",b)end))
local before=storage.read("project.lfs")
id,created=Sample.install(store);assert(id=="alpha-signal" and created==false)
assert(storage.read("project.lfs")==before)
print("Editable Alpha sample installed without overwriting user edits")
