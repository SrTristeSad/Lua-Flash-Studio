-- End-to-end authoring, persistence and independent scene runtime regression.
local Controller=require("editor.controller")
local Document=require("editor.document")
local disk={}
local storage={
  read=function(k)return disk[k]end,
  write=function(k,v)disk[k]=v;return true end
}
local c=Controller.new(storage)
assert(c:create("alpha-flow","Alpha integration","story"))
local function cmd(name,...) assert(c:command(name,...)) end
cmd("appendDialogue","start","Guide","Ready?")
local ending=c:definition().story.nodes.start.next
cmd("addCinematic","opening")
cmd("setCinematicDuration","opening",2)
cmd("addTypedNode","opening","group","Node2D")
cmd("addTypedNode","opening","marker","Node2D","group")
cmd("setCinematicKey","opening","group","x",0,0)
cmd("setCinematicKey","opening","group","x",2,100)
cmd("setCinematicKey","opening","marker","y",0,0)
cmd("setCinematicKey","opening","marker","y",2,40)
cmd("insertCinematic","start","opening")
cmd("addScene","challenge")
cmd("addScene","prop")
cmd("addTypedNode","prop","marker","Node2D")
cmd("addSceneInstance","challenge","prop_a","prop")
cmd("addSceneInstance","challenge","prop_b","prop")
cmd("addKeyBinding","challenge","win","space")
cmd("addKeyBinding","challenge","lose","backspace")
cmd("setLogicRule","challenge",1,{event="input.pressed:win",actions={{op="set",var="won",value=true}}})
cmd("setLogicRule","challenge",2,{event="input.pressed:lose",actions={{op="set",var="won",value=false}}})
cmd("addNode","play",{kind="end"})
cmd("addNode","skip",{kind="end"})
cmd("addNode","victory",{kind="end"})
cmd("addNode","defeat",{kind="end"})
cmd("insertSceneGame","play","challenge","won")
local result=c:definition().story.nodes.play.next
cmd("replaceNode",result,{kind="branch",when={var="won",op="eq",value=true},yes="victory",no="defeat"})
cmd("replaceNode",ending,{kind="choice",options={{text="Play",next="play"},{text="Skip",next="skip"}}})
local bytes=c:document():encode()
local rev=c:document().revision
assert(not c:command("removeScene","opening"))
assert(not c:command("replaceNode",ending,{kind="say",text="Broken",next="missing"}))
assert(c:document():encode()==bytes and c:document().revision==rev)
cmd("renameScene","challenge","arena")
assert(c:history(false) and c:document():encode()==bytes)
assert(c:history(true) and c:definition().scenes.arena)
assert(c:history(false) and c:document():encode()==bytes)
assert(c:save() and not c:document():isDirty())
local saved=disk["project.lfs"]
assert(saved==bytes)
local reopened=Controller.new(storage)
assert(reopened:open() and reopened:document():encode()==bytes)
assert(not reopened:document():isDirty())
local g={push=function()end,pop=function()end,origin=function()end,setScissor=function()end,setColor=function()end,setFont=function()end,rectangle=function()end,printf=function()end,translate=function()end,scale=function()end,rotate=function()end}
local font={getHeight=function()return 12 end,getWrap=function(_,t)return #t,{t}end}
local opts={graphics=g,font=font}
local function start()
  local ok,p=reopened:startPreview(opts);assert(ok,p)
  assert(p.story.current=="start")
  p:advance();assert(p:advance())
  local cut=p.host.active.game.player
  assert(cut.scene.id=="opening")
  assert(not p:save(1)) -- active declarative timelines have no checkpoint
  p:update(1)
  assert(cut.scene.objects.group.components.transform.x==50)
  assert(cut.scene.objects.marker.components.transform.y==20)
  p:resize(800,450);assert(cut.width==800);p:draw()
  p:update(1)
  assert(cut.closed and not p.host.active and p.story.current==ending)
  assert(not next(p.story.variables))
  return p
end
local p=start()
assert(p:save(1) and p:inspectSlot(1).status=="ready")
assert(p:choose(1))
local game=p.host.active.game.player
assert(game.scene.id=="challenge")
local a,b=game.scene.objects["prop_a:marker"],game.scene.objects["prop_b:marker"]
assert(a and b and a~=b)
a.components.transform.x=123
assert(b.components.transform.x~=123)
assert(not p:save(2))
p:dispatch("keypressed","space");p:update(.01)
assert(game.closed and not p.host.active and p.story.current=="victory" and p.story.variables.won==true)
assert(p:load(1) and p.story.current==ending and p.story.variables.won==nil)
assert(p:choose(1))
game=p.host.active.game.player
assert(game.scene.objects["prop_a:marker"].components.transform.x~=123)
p:dispatch("keypressed","backspace");p:update(.01)
assert(game.closed and p.story.current=="defeat" and p.story.variables.won==false)
assert(p:load(1) and p:choose(2) and p.story.current=="skip")
assert(reopened:stopPreview() and p.closed)
-- Preview sessions must not persist runtime saves or alter authored content.
p=start()
assert(p:inspectSlot(1).status~="ready")
assert(p:choose(1));game=p.host.active.game.player
assert(reopened:stopPreview() and p.closed and game.closed)
assert(reopened:document():encode()==saved and not reopened:document():isDirty())
assert(disk["project.lfs"]==saved)
for k in pairs(disk) do assert(k=="project.lfs","preview wrote into authoring storage") end
-- An invalid reopen must not replace the live document.
local old=reopened:document()
disk["project.lfs"]="broken"
assert(not reopened:open() and reopened:document()==old)
disk["project.lfs"]=saved
assert(Document.fromBytes(saved):encode()==saved)
print("Alpha end-to-end authoring, persistence, timeline, routes and preview isolation passed")
