local Project=require("engine.project")
local Resources=require("engine.resources")
local Data=require("engine.game_data")
local definition=require("examples.project_manifest")
local raw=Project.encode(definition)
local p=Project.decode(raw)
assert(Project.encode(p.manifest)==raw)
local kind,scene=p:openEntry()
assert(kind=="scene" and scene.objects.hero.parent=="root")
assert(scene.objects.hero.components.sprite.path=="assets/hero.png")
scene:update(.125);assert(scene.objects.hero.components.animation:frame()==2)
local fresh=p:scene("garden");assert(fresh.objects.hero.components.animation:frame()==1)
local map,atlas=p:map("garden")
assert(map:get("ground",2,4)==1 and #map:colliders("ground")==1 and atlas.frameWidth==16)
local g={newImage=function() return {getDimensions=function() return 64,16 end} end,newQuad=function(...) return {...} end}
assert(p:preflight(Resources.new(g)))
local source=p:audioFactory({newSource=function(path,mode) return {path,mode} end})("theme","stream")
assert(source[1]=="assets/theme.ogg" and source[2]=="stream")
local function bad(edit)
  local d=Data.decode(Data.encode(definition));edit(d)
  assert(not pcall(Project.new,d))
end
bad(function(d) d.version=2 end)
bad(function(d) d.assets.hero.path="assets/../hero.png" end)
bad(function(d) d.assets.hero.path="assets/C:/hero.png" end)
bad(function(d) d.assets.hero.path="assets/CON.png" end)
bad(function(d) d.assets.hero.path="assets/hero.lua" end)
bad(function(d) d.assets.hero.path="assets/.hidden.png" end)
bad(function(d) d.scenes.garden.objects[2].parent="missing" end)
bad(function(d) d.scenes.garden.objects[2].sprite.asset="theme" end)
bad(function(d) d.maps.garden.layers[1].tiles[2]={1,4,2} end)
bad(function(d) d.maps.garden.layers[1].tiles[2]={9,4,2} end)
bad(function(d) d.animations.walk.clips.walk.fps=0 end)
bad(function(d) d.entry.id="missing" end)
assert(not pcall(Project.decode,"return os.execute('anything')"))
local d=Data.decode(Data.encode(definition));d.animations.walk.clips.walk.frames[1]=5
assert(not pcall(Project.new(d).preflight,Project.new(d),Resources.new(g)))
local storyDef={version=1,id="novel",title="Novel",entry={kind="story"},games={puzzle=true},
 story={start="start",nodes={start={kind="say",text="Hello",next="puzzle"},puzzle={kind="minigame",scene="puzzle",resultVar="won",next="end"},["end"]={kind="end"}}}}
local k,story=Project.decode(Project.encode(storyDef)):openEntry()
assert(k=="story" and story:advance() and story:finishMinigame(true) and story.variables.won)
storyDef.games={};assert(not pcall(Project.new,storyDef))
local Stage=require("engine.novel_stage")
local novel={version=1,id="visual",title="Visual",entry={kind="story"},
 assets={bg={kind="image",path="assets/bg.png"},actor={kind="atlas",path="assets/actor.png",frameWidth=16,frameHeight=16}},
 animations={idle={asset="actor",initial="idle",clips={idle={fps=8,frames={1,2}}}}},
 catalog={backgrounds={room={asset="bg"}},characters={hero={expressions={default={asset="actor",animation="idle"},still={asset="actor",frame=2}}}}},
 story={start="hello",nodes={hello={kind="say",text="Hi",next="end",view={background="room",actors={{id="hero",x=.3}}}},["end"]={kind="end",view={actors={}}}}}}
local visual=Project.decode(Project.encode(novel))
assert(visual:preflight(Resources.new(g)))
local _,story2=visual:openEntry()
local stage=Stage.new(Resources.new(g),visual:catalog())
stage:setView(story2:node().view,true);stage:update(.125)
assert(stage.entries["actor:hero"].object.components.animation:frame()==2)
assert(stage.entries.background)
story2:advance();stage:setView(story2:node().view,true);assert(not next(stage.entries))
novel.story.nodes.hello.view.actors[1].expression="missing"
assert(not pcall(Project.new,novel))
print("Versioned project manifests, visual catalog, resources and map import tests passed")
