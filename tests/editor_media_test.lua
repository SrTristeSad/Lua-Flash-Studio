local Document=require("editor.document")
local Media=require("editor.media")
local Store=require("editor.project_store")
local Controller=require("editor.controller")
local disk,dirs={},{}
local fs={createDirectory=function(p)dirs[p]=true;return true end,
 getInfo=function(p,kind)if disk[p] then return {type="file"} elseif dirs[p] and kind~="file" then return {type="directory"} end end,
 read=function(p)return disk[p]end,write=function(p,b)disk[p]=b;return true end,
 getDirectoryItems=function(p)
   local out,seen={},{}
   for _,t in ipairs({disk,dirs}) do for k in pairs(t) do
     if k:sub(1,#p+1)==p.."/" then local n=k:sub(#p+2):match("^[^/]+");if n and not seen[n] then seen[n]=true;out[#out+1]=n end end
   end end
   return out
 end}
local store=Store.new(fs)
local c=Controller.new(store:at("editor-workspace"),store)
assert(c:create("one","One","scene") and c:save())
local png=string.char(137,80,78,71,13,10,26,10).."test"
local storage=c.workspace.storage
local adapter={validate=function()return true end,createExclusive=storage.createExclusive}
assert(c:importAsset("hero","png",png,adapter))
assert(disk["editor-projects/one/assets/hero.png"]==png)
assert(c:history(false) and not c:definition().assets.hero)
assert(not c:importAsset("HERO","png",png,adapter))
assert(c:history(true) and c:definition().assets.hero)
assert(c:save() and disk["editor-projects/one/project.lfs.bak"])
assert(not c:create("ONE","Duplicate","scene"))
assert(c:create("two","Two","story") and c:save())
assert(#store:list()==2 and c:open("one") and c:definition().assets.hero)
local loaded
local graphics,audio=Media.backends({newImage=function(p)loaded=p end},{newSource=function(p)loaded=p end},c.workspace.storage.root)
graphics.newImage("assets/hero.png");assert(loaded=="editor-projects/one/assets/hero.png")
audio.newSource("assets/music.ogg");assert(loaded=="editor-projects/one/assets/music.ogg")
-- Simulate a backend that reports success despite a short write.
-- A retry must not replace the last valid backup with a corrupt primary.
local primary="editor-projects/one/project.lfs"
local backup=primary..".bak"
local stable=disk[primary]
assert(c:document():edit("Rename",function(m)m.title="Updated" end))
local write=fs.write
fs.write=function(p,b)
  if p==primary then disk[p]=b:sub(1,8);return true end
  return write(p,b)
end
assert(not c:save() and c:document():isDirty())
assert(disk[primary]~=stable and disk[backup]==stable)
fs.write=write
assert(c:save() and not c:document():isDirty())
assert(disk[backup]==stable and disk[primary]==c:document():encode())
assert(Document.fromBytes(disk[backup]):definition().title=="One")
local updated=disk[primary]
assert(c:document():edit("Rename again",function(m)m.title="Updated again" end))
fs.write=function(p,b)
  if p==backup then return true end -- falsely reports successful write
  return write(p,b)
end
assert(not c:save() and c:document():isDirty() and disk[primary]==updated)
fs.write=write
local read=fs.read
fs.read=function(p)
  if p==primary then return nil,"read failure" end
  return read(p)
end
assert(not c:save() and disk[primary]==updated)
fs.read=read
assert(c:save() and not c:document():isDirty())
assert(c:open("one") and c:definition().title=="Updated again")
print("Editor project isolation, asset import, undo, scoped backends and save verification passed")
