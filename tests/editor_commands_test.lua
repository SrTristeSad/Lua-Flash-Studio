local Document=require("editor.document")
local C=require("editor.commands")
local Selection=require("editor.selection")
local d=Document.new("edit","Edit","scene")
assert(C.addScene(d,"other"))
assert(C.renameScene(d,"main","level") and d:definition().entry.id=="level")
assert(not C.removeScene(d,"level"))
assert(C.addAsset(d,"hero",{kind="image",path="assets/hero.png"}))
assert(C.addObject(d,"level",{id="root",transform={x=10}}))
assert(C.addObject(d,"level",{id="child",parent="root",sprite={asset="hero"}}))
assert(C.addObject(d,"level",{id="later"}))
assert(C.setParent(d,"level","root","later"))
local s=d:definition().scenes.level
assert(s.objects[1].id=="later" and s.objects[2].id=="root" and s.objects[3].id=="child")
assert(not C.setParent(d,"level","later","child"))
assert(not C.removeObject(d,"level","root"))
assert(C.setTransform(d,"level","root",{y=20}))
assert(C.setEnabled(d,"level","child",false))
assert(C.duplicateObject(d,"level","child","clone"))
assert(C.renameObject(d,"level","root","actor"))
assert(C.assetReferences(d,"hero")==2)
assert(not C.removeAsset(d,"hero"))
assert(C.renameAsset(d,"hero","character"))
s=d:definition().scenes.level
assert(s.objects[3].parent=="actor" and s.objects[3].sprite.asset=="character" and s.objects[3].enabled==false)
assert(s.objects[4].sprite.asset=="character")
assert(C.duplicateScene(d,"level","copy"))
assert(C.assetReferences(d,"character")==4)
assert(C.removeScene(d,"copy"))
assert(C.removeObject(d,"level","actor",true))
assert(C.removeAsset(d,"character"))
assert(d:undo() and d:definition().assets.character)
assert(d:undo() and C.assetReferences(d,"character")==2)
local selection=Selection.new()
assert(selection:set(d,"object","actor","level"))
assert(C.renameObject(d,"level","actor","renamed") and not selection:reconcile(d) and not selection.kind)
assert(d:undo())
assert(selection:set(d,"object","actor","level") and selection:reconcile(d))
-- Dependencies in physics and logic must be rewritten, never silently deleted.
assert(d:edit("Physics setup",function(m)
 local l=m.scenes.level
 l.objects={{id="a"},{id="b"}}
 l.config={physics={},bodies={a={},b={}},joints={{id="joint",a="a",b="b",kind="distance"}},
 collisions={{a="a",b="b",phase="begin",event="hit"}}}
 l.logic={rules={{event="hit",actions={{op="enable",object="a",value=false}}}}}
end))
assert(C.renameObject(d,"level","a","body"))
s=d:definition().scenes.level
assert(s.config.bodies.body and not s.config.bodies.a and s.config.joints[1].a=="body")
assert(s.config.collisions[1].a=="body" and s.logic.rules[1].actions[1].object=="body")
assert(not C.removeObject(d,"level","body"))
assert(C.duplicateObject(d,"level","body","body2") and d:definition().scenes.level.config.bodies.body2)
-- All asset references in scene, animation, maps, visual catalogs and audio.
local sample=require("examples.project_manifest")
local n=Document.fromDefinition(sample)
assert(C.assetReferences(n,"hero")==2)
assert(C.renameAsset(n,"hero","newhero"))
local m=n:definition()
assert(m.animations.walk.asset=="newhero" and m.scenes.garden.objects[2].sprite.asset=="newhero")
assert(C.renameAsset(n,"tiles","newtiles") and n:definition().maps.garden.atlas=="newtiles")
assert(not C.replaceAsset(n,"newhero",{kind="audio",path="assets/x.ogg"}))
local story=Document.new("story","Story","story")
assert(story:edit("Media",function(m)
 m.assets={image={kind="image",path="assets/a.png"},song={kind="audio",path="assets/a.ogg"}}
 m.catalog={backgrounds={room={asset="image"}},characters={actor={expressions={default={rig={width=10,height=10,bones={{id="root"}},parts={{bone="root",asset="image"}}}}}}}}
 m.story.nodes.start={kind="say",text="Hello",next="end",view={background="room",actors={{id="actor"}}},audio={music={asset="song"}}}
 m.story.nodes["end"]={kind="end"}
end))
assert(C.assetReferences(story,"image")==2)
assert(C.renameAsset(story,"image","art") and C.assetReferences(story,"art")==2)
assert(C.renameAsset(story,"song","theme") and story:definition().story.nodes.start.audio.music.asset=="theme")
assert(not C.removeAsset(story,"theme"))
print("Editor commands, reference rewrites, hierarchy, undo and selection tests passed")
