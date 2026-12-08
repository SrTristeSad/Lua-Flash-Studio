local D=require("editor.document")
local C=require("editor.commands")
local d=D.new("elements","Elements","story")
assert(C.addAsset(d,"hero",{kind="image",path="assets/hero.png"}))
assert(C.addAsset(d,"sheet",{kind="atlas",path="assets/sheet.png",frameWidth=16,frameHeight=16}))
assert(C.addAnimation(d,"walk","sheet","idle",{frames={1,2},fps=8}))
assert(C.useCharacterAsset(d,"start","hero"))
assert(C.appendDialogue(d,"start","Hero","Hello"))
local ending=d:definition().story.nodes.start.next
local old=d:definition().story.nodes.start.view.actors[1]
assert(C.applySceneAnimation(d,"start","hero","walk","idle"))
local m=d:definition();local actor=m.story.nodes.start.view.actors[1]
assert(actor.x==old.x and actor.height==old.height)
assert(m.catalog.characters.hero.expressions[actor.expression].animation=="walk")
assert(m.story.nodes[ending].view.actors[1].expression=="default")
assert(C.applySceneAnimation(d,"start",nil,"walk","idle"))
m=d:definition();assert(m.catalog.backgrounds[m.story.nodes.start.view.background].animation=="walk")
assert(not C.applySceneAnimation(d,"start","missing","walk","idle"))
assert(C.insertChoices(d,"start","First","Second"))
m=d:definition();local choice=m.story.nodes[m.story.nodes.start.next]
assert(choice.kind=="choice" and choice.options[1].next==ending and m.story.nodes[choice.options[2].next].kind=="end")
assert(d:undo());assert(d:definition().story.nodes.start.next==ending)
print("Scene element animation and route transactions passed")
