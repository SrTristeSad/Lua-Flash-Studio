local Project=require("engine.project")
local Player=require("engine.project_player")
local def={version=1,id="presentation",title="Presentation",entry={kind="story"},
 assets={part={kind="image",path="assets/part.png"},music={kind="audio",path="assets/music.ogg"},voice={kind="audio",path="assets/voice.wav"},tap={kind="audio",path="assets/tap.wav"}},
 presentation={language="pt",fallback="pt",translations={pt={hello="Ola",choice="Escolher"},en={hello="Hello",choice="Choose"}},theme={speed=30}},
 catalog={characters={hero={expressions={default={rig={width=32,height=64,bones={{id="root"},{id="arm",parent="root",length=10}},
 parts={{bone="root",asset="part"},{bone="arm",asset="part",x=4}},
 initial="idle",clips={idle={duration=1,tracks={arm={rotation={{time=0,value=0},{time=1,value=1}}}}}}}}}}}},
 story={start="a",nodes={a={kind="say",text="fallback",textKey="hello",next="b",view={actors={{id="hero"}}},
 audio={music={asset="music"},voice={asset="voice"},effect={asset="tap"}}},
 b={kind="choice",options={{text="fallback",textKey="choice",next="end"}}},
 ["end"]={kind="end",audio={music=false}}}}}
local project=Project.decode(Project.encode(def))
local created={}
local backend={newSource=function(path)
 local s={path=path}
 function s:setVolume() end
 function s:setLooping() end
 function s:play() self.playing=true end
 function s:stop() self.playing=false end
 function s:pause() self.playing=false end
 function s:isPlaying() return self.playing==true end
 created[#created+1]=s;return s
end}
local g={newImage=function() return {getDimensions=function() return 32,64 end} end}
local font={getHeight=function() return 14 end,getWrap=function(_,t) return #t,{t} end}
local p=Player.new(project,{graphics=g,font=font,audio=backend})
assert(p.dialogue.pages[1]=="Ola" and p.theme.speed==30 and #created==3)
local actor=p.stage.entries["actor:hero"].object
assert(actor.components.rig and #actor.components.rig.parts==2)
p:update(.5);assert(math.abs(actor.components.rig.skeleton:get("arm").rotation-.5)<1e-8)
p:setLanguage("en");assert(p.dialogue.pages[1]=="Hello" and #created==3)
p.playback:setMode("auto");p:update(2);assert(p.story.current=="a")
created[2]:stop();p:update(2);assert(p.story.current=="b")
assert(p:_choices()[1].text=="Choose")
assert(p:choose(1));assert(not created[1]:isPlaying());p:close()
local a=project:catalog().characters.hero.expressions.default
local r1=a.rigFactory({image=function()return {}end})
local r2=a.rigFactory({image=function()return {}end})
assert(r1.skeleton~=r2.skeleton)
def.catalog.characters.hero.expressions.default.rig.parts[1].asset="missing"
assert(not pcall(Project.new,def))
print("Declarative rigs, translations and narrative audio tests passed")
