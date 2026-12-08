local D=require("editor.document")
local C=require("editor.commands")
local Player=require("engine.project_player")
local d=D.new("film","Film","story")
assert(C.appendDialogue(d,"start","Narrator","Watch"))
local ending=d:definition().story.nodes.start.next
assert(C.addCinematic(d,"intro"))
assert(C.setCinematicDuration(d,"intro",2))
assert(C.addTypedNode(d,"intro","actor","Node2D"))
assert(C.setCinematicKey(d,"intro","actor","x",0,0))
assert(C.setCinematicKey(d,"intro","actor","x",2,100))
assert(C.insertCinematic(d,"start","intro"))
local m=d:definition();local call=m.story.nodes.start.next;local game=m.story.nodes[call].scene
assert(m.games[game].cinematic and m.story.nodes[call].discardResult and not m.story.nodes[call].resultVar)
assert(not C.removeScene(d,"intro"))
assert(C.renameScene(d,"intro","opening"))
assert(d:definition().games[game].scene=="opening")
assert(not C.patchNode(d,call,{discardResult=false,resultVar="won"}))
local g={push=function()end,pop=function()end,origin=function()end,setScissor=function()end,setColor=function()end,setFont=function()end,rectangle=function()end,printf=function()end,translate=function()end,scale=function()end,rotate=function()end}
local font={getHeight=function()return 12 end,getWrap=function(_,t)return #t,{t}end}
local opts={graphics=g,font=font,filesystem={read=function()end,write=function()return true end}}
local p=Player.fromBytes(d:encode(),opts)
p:advance();p:advance();assert(p.host.active and p.story.current==call)
local child=p.host.active.game.player
p:update(1);assert(child.cinematicTime==1 and child.scene.objects.actor.components.transform.x==50)
assert(not p:advance())
p:resize(800,450);assert(child.width==800);p:draw()
p:update(1);assert(child.closed and not p.host.active and p.story.current==ending)
assert(not next(p.story.variables))
p:close()
assert(C.setCinematicActivity(d,"start","opening","Watch again"))
assert(d:definition().story.nodes.start.activity.game==game)
p=Player.fromBytes(d:encode(),opts)
p:update(.01);local count=p.dialogue.count
assert(p:openActivity());local optional=p.host.active.game.player
p:update(2);assert(optional.closed and p.story.current=="start" and p.dialogue.count==count and not p.activity)
assert(not next(p.story.variables))
assert(p:openActivity());assert(p:cancelActivity());assert(not p.activity and p.story.current=="start")
p:close()
assert(C.clearActivity(d,"start"))
assert(C.insertCinematic(d,ending,"opening"))
assert(d:definition().story.nodes[ending].discardResult)
print("Cinematic story sequence, optional playback, reuse, cleanup and no variable pollution passed")
