local Audio=require("engine.audio")
local Locale=require("engine.localization")
local Playback=require("engine.novel_playback")
local Theme=require("engine.novel_theme")
local Slots=require("engine.save_slots")
local Narrative=require("engine.narrative")
local Dialogue=require("engine.dialogue")
local function source()
  local s={}
  function s:setVolume(v) self.volume=v end
  function s:setLooping(v) self.loop=v end
  function s:isPlaying() return self.playing end
  function s:play() self.playing=true end
  function s:stop() self.playing=false end
  return s
end
local audio=Audio.new(function() return source() end)
local music=audio:play("music","theme")
assert(music.loop and audio:play("music","theme")==music)
audio:setVolume("master",.5);audio:setVolume("music",.4)
assert(math.abs(music.volume-.2)<1e-8)
local v=audio:play("voice","a")
audio:play("voice","b");assert(not v:isPlaying() and music:isPlaying())
for i=1,20 do audio:play("effects","tap") end
assert(#audio.tracks==18)
audio:stopAll();assert(#audio.tracks==0 and not music:isPlaying())
local loc=Locale.new({pt={hello="Olá"},en={hello="Hello",bye="Bye"}},"pt","en")
assert(loc:text("hello")=="Olá" and loc:text("bye")=="Bye" and loc:text("missing","literal")=="literal")
loc:setLanguage("en");assert(loc:text("hello")=="Hello")
local nodes={a={kind="say",speaker="Sofia",text="Oi",textKey="hello",next="b"},
 b={kind="choice",options={{text="Sim",next="a"}}}}
local story=Narrative.new(nodes,"a")
local d=Dialogue.new(10);d:setText("Oi",function(t)return {t} end,100,1);d:update(1)
local p=Playback.new(.5);p:setMode("auto")
assert(not p:update(1,story,d,true));assert(not p:update(.25,story,d,false))
assert(p:update(.25,story,d,false) and story.current=="b")
assert(not p:update(100,story,d,false))
assert(p:history(story,loc)[1].text=="Hello")
story:choose(1);p:setMode("skipSeen");assert(p:update(0,story,d,false))
local theme=Theme.new({speed=20,panel={1,0,0}});assert(theme.panel[4]==1 and theme.speed==20)
assert(not pcall(Theme.new,{text={2,0,0}}))
local fs={data={}}
function fs.read(path)return fs.data[path]end
function fs.write(path,bytes)fs.data[path]=bytes;return true end
local slots=Slots.new(fs,"test",3)
assert(slots:inspect(1,story).status=="empty_or_invalid")
assert(slots:write(1,story));assert(story:choose(1));assert(slots:write(1,story))
fs.data["novel_slot_1.sav"]="bad"
assert(slots:inspect(1,story).status=="backup")
local ok,backup=slots:load(1,story);assert(ok and backup and story.current=="b")
assert(not slots:load(2,story))
assert(not pcall(slots.write,slots,4,story))
print("Novel features tests passed")
