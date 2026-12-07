local Host=require("engine.game_host")
local Data=require("engine.game_data")
local Slots=require("engine.save_slots")
local Narrative=require("engine.narrative")
local Scene=require("engine.scene")
local Logic=require("engine.visual_events")
local Actions=require("engine.action_input")
local Player=require("engine.project_player")
local a=Actions.new({fire={{kind="key",code="/"}}})
a:key("/",true);assert(a:down("fire"));a:key("/",false);assert(not a:down("fire"))
local vars={}
for i=1,1024 do vars["v"..i]=i end
local scene=Scene.new("budget")
local logic=Logic.new(scene,{variables=vars,rules={{event="test",actions={{op="set",var="new",value=1}}}}})
logic:emit("test");assert(not pcall(logic.flush,logic) and not logic.running and #logic.queue==0 and logic.variables.new==nil)
local story=Narrative.new({game={kind="minigame",scene="game",resultVar="won",next="end"},["end"]={kind="end"}},"game")
local disk={}
local fs={read=function(k) return disk[k] end,write=function(k,v) disk[k]=v;return true end}
local slots=Slots.new(fs,"audit",1)
local save=require("engine.story_save").encode("audit",story:snapshot())
local good=Data.encode({id="game",version=1,state={}})
local bad=Data.encode({id="other",version=1,state={}})
assert(slots:write(1,story,good))
disk["novel_slot_1.sav.bak"]=disk["novel_slot_1.sav"]
disk["novel_slot_1.sav"]="LUAFGAME 1\n"..Data.encode({story=save,game=bad})
assert(slots:inspect(1,story).status=="backup")
local ok,backup=slots:load(1,story,function(raw,id) assert(raw==good and id=="game");return {} end)
assert(ok and backup)
assert(not pcall(slots.write,slots,1,story,Data.encode({id="game",version=0,state={}})))
local closed=0
local host=Host.new()
host:register("game",function(c)
  local first=c.core:scene("first")
  first.physics={close=function() closed=closed+1;error("cleanup failed") end}
  local second=c.core:scene("second")
  second.physics={close=function() closed=closed+1 end}
  return {close=function() error("game failed") end}
end)
host:start("game")
assert(not pcall(host.close,host) and closed==2 and not host.active)
local freed=false
local player=setmetatable({audio={stopAll=function()error("audio failed")end},stage={setView=function()freed=true end}},Player)
assert(not pcall(player.close,player) and freed and player.closed)
player:close()
print("Audit regressions: input, variable limits, checkpoint validation and cleanup passed")
