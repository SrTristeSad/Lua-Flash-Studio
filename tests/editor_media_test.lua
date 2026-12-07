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
print("Editor project isolation, asset import, undo and scoped backends passed")
