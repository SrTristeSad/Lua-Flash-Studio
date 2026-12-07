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
-- Scoped chapters and nested calls preserve caller locals across save/load.
local scopedNodes={
  start={kind="chapter",locals={score=1,flag=false},next="enter"},
  enter={kind="call",target="inner",next="check",locals={score=2}},
  inner={kind="set",scope="local",values={score=3},next="nested"},
  nested={kind="call",target="game",next="back",locals={score=4}},
  game={kind="minigame",scene="game",resultVar="won",resultScope="local",next="verify"},
  verify={kind="branch",when={scope="local",var="won",op="eq",value=true},yes="ret",no="bad"},
  ret={kind="return"},
  back={kind="choice",options={{text="Return",when={scope="local",var="score",op="eq",value=3},scope="local",set={flag=true},next="ret"}}},
  check={kind="branch",when={scope="local",var="score",op="eq",value=1},yes="nextChapter",no="bad"},
  nextChapter={kind="chapter",next="done"},
  done={kind="end"},bad={kind="end"}
}
local scoped=Narrative.new(scopedNodes,"start",{score=99})
for i=1,4 do assert(scoped:advance()) end
assert(scoped.current=="game" and #scoped.calls==2 and scoped:getVariable("score","local")==4)
assert(scoped:finishMinigame(true))
local scopedBytes=Save.encode("scoped",scoped:snapshot())
assert(scopedBytes:match("^LUAFNOVEL 2"))
local loaded=Narrative.new(scopedNodes,"start")
assert(loaded:restore(Save.decode(scopedBytes,"scoped")))
assert(Save.encode("scoped",loaded:snapshot())==scopedBytes)
assert(loaded:getVariable("score")==99 and loaded:getVariable("won","local")==true)
assert(loaded:advance() and loaded:advance() and loaded.current=="back")
assert(loaded:getVariable("score","local")==3 and loaded:choose(1))
assert(loaded:advance() and loaded.current=="check" and loaded:getVariable("flag","local")==false)
assert(loaded:advance() and loaded:advance() and loaded.current=="done")
assert(loaded.chapter=="nextChapter" and loaded:getVariable("score","local")==nil and loaded:getVariable("score")==99)
local invalid=loaded:snapshot();invalid.calls={{call="done",locals={}}}
assert(not pcall(loaded.restore,loaded,invalid) and loaded.current=="done")
assert(not pcall(Save.decode,scopedBytes:gsub("C:[^\n]*\n","",1),"scoped"))
local loop=Narrative.new({a={kind="call",target="a",next="a"}},"a")
for i=1,32 do assert(loop:advance()) end
assert(not loop:advance() and #loop.calls==32)
local orphan=Narrative.new({a={kind="return"}},"a")
assert(not orphan:advance() and orphan.current=="a")
assert(bytes:match("^LUAFNOVEL 1"))
print("Narrative tests passed")
