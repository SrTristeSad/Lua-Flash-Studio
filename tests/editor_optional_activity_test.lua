local D=require("editor.document")
local C=require("editor.commands")
local Player=require("engine.project_player")
local Preview=require("editor.preview")
local d=D.new("activity","Optional","story")
assert(C.appendDialogue(d,"start","Hero","Hello"))
local ending=d:definition().story.nodes.start.next
assert(C.addScene(d,"bonus"))
assert(C.addKeyBinding(d,"bonus","go","space"))
assert(C.setLogicRule(d,"bonus",1,{event="input.pressed:go",actions={{op="set",var="done",value=false}}}))
assert(C.setSceneActivity(d,"start","bonus","Play arcade","done",nil))
local g={push=function()end,pop=function()end,origin=function()end,setScissor=function()end,setColor=function()end,setFont=function()end,rectangle=function()end,printf=function()end,translate=function()end,scale=function()end,rotate=function()end}
local font={getHeight=function()return 12 end,getWrap=function(_,t)return #t,{t}end}
local opts={graphics=g,font=font,filesystem={read=function()end,write=function()return true end}}
local p=Player.fromBytes(d:encode(),opts)
local completed,cancelled=0,0
p.events:on("activity.finished",function(_,value)assert(value==false);completed=completed+1 end)
p.events:on("activity.cancelled",function()cancelled=cancelled+1 end)
p:update(.01);local before=p.dialogue.count
assert(p:dispatch("keypressed","f2"));assert(p.activity and not p:advance())
local child=p.host.active.game.player
p:draw();p:update(.1);assert(p.dialogue.count==before and p.story.current=="start")
assert(not p:save(1) and not p:load(1))
p:dispatch("keypressed","space");p:update(.01)
assert(child.closed and completed==1 and not p.activity and p.story.variables.done==nil and p.dialogue.count==before)
assert(p:openActivity());assert(p:dispatch("keypressed","escape"));assert(cancelled==1)
assert(p.story.current=="start")
p:close()
assert(C.setSceneActivity(d,"start","bonus","Play arcade","done","won"))
p=Player.fromBytes(d:encode(),opts);assert(p:openActivity())
p:dispatch("keypressed","space");p:update(.01);assert(p.story.variables.won==false)
p:close()
local preview=Preview.new()
local rev=d.revision
assert(preview:start(d,{graphics=g,font=font,storyStart=ending}))
assert(preview.player.story.current==ending and d.revision==rev)
assert(preview:stop())
assert(preview:start(d,{graphics=g,font=font,entryScene="bonus"}))
assert(preview.player.kind=="scene" and preview.player.scene.id=="bonus")
assert(preview:stop())
assert(C.clearActivity(d,"start"))
print("Optional activities and isolated selected previews passed")
