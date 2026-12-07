local Narrative=require("engine.narrative")
local Save=require("engine.story_save")
local Core=require("engine.core")
local Session=require("engine.story_session")
local nodes={
  start={kind="say",speaker="Sofia",text="Oi!",next="choose"},
  choose={kind="choice",options={
    {text="Locked",when={var="affinity",op="ge",value=10},next="game"},
    {text="Talk",next="change",set={affinity=10,flag=false,label="a:\nç"}}
  }},
  change={kind="set",values={ready=true},next="branch"},
  branch={kind="branch",when={var="ready",op="eq",value=true},yes="game",no="end"},
  game={kind="minigame",scene="game",resultVar="won",next="end"},
  ["end"]={kind="end"}
}
local story=Narrative.new(nodes,"start",{affinity=0})
assert(story:advance())
assert(#story:options()==1 and story:options()[1].index==2)
assert(not story:choose(1) and story:choose(2))
assert(story:advance() and story:advance() and story.current=="game")
local core=Core.new();core:scene("novel");core:scene("game");core:load("novel")
local session=Session.new(core,story)
assert(session:begin() and core.active.id=="game")
assert(not session:begin() and not session:finish({}))
assert(session:finish(true) and core.active.id=="novel" and story.variables.won==true and story.current=="end")
assert(not session:finish(false))
local bytes=Save.encode("demo",story:snapshot())
local restored=Narrative.new(nodes,"start")
restored:restore(Save.decode(bytes,"demo"))
assert(restored.current=="end" and restored.variables.flag==false and restored.variables.label=="a:\nç" and restored.variables.won)
assert(#restored.history==5 and restored.history[2].choice==2)
assert(Save.encode("demo",restored:snapshot())==bytes)
assert(not pcall(Save.decode,bytes,"other"))
assert(not pcall(Save.decode,bytes:sub(1,-2),"demo"))
assert(not pcall(restored.restore,restored,{current="missing",variables={}}))
assert(restored.current=="end")
local fs={data={}}
function fs.write(p,b) fs.data[p]=b;return true end
function fs.read(p) return fs.data[p] end
assert(Save.write(fs,"slot_1","demo",story))
assert(Save.load(fs,"slot_1","demo",restored))
fs.data["novel_slot_1.sav"]="garbage"
assert(not Save.load(fs,"slot_1","demo",restored) and restored.current=="end")
assert(not pcall(Save.write,fs,"../bad","demo",story))
local repeatStory=Narrative.new({a={kind="say",text="loop",next="a"}},"a")
for i=1,250 do repeatStory:advance() end
assert(#repeatStory.history==200)
print("Narrative tests passed")
