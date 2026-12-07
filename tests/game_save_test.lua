local Data=require("engine.game_data")
local Host=require("engine.game_host")
local Narrative=require("engine.narrative")
local Slots=require("engine.save_slots")
local a={list={3,false,"a\0:b\n"},score=4,nested={ok=true}}
local raw=Data.encode(a);local b=Data.decode(raw)
assert(b.list[2]==false and b.list[3]==a.list[3] and b.nested.ok and Data.encode(b)==raw)
local cycle={};cycle.self=cycle
assert(not pcall(Data.encode,cycle))
assert(not pcall(Data.encode,{bad=function() end}))
assert(not pcall(Data.decode,raw.."x"))
assert(not pcall(Data.decode,"m2:s1:at s1:af"))
assert(not pcall(Data.decode,"s100:x"))
local h=Host.new()
local closed=0
h:register("game",function(c)
  return {saveVersion=1,score=0,
    snapshot=function(self) return {score=self.score,inventory={"key"}} end,
    restore=function(self,s) assert(type(s.score)=="number");self.score=s.score end,
    close=function() closed=closed+1 end,
    update=function(self) self.score=self.score+1;if self.score==12 then c.finish(true) end end}
end)
h:register("noSave",function() return {} end)
local old=h:start("game");old.score=10
local saved=h:checkpoint()
local restored=h:resume(saved,"game")
assert(restored~=h and restored.active.game.score==10 and old.score==10)
assert(not pcall(h.resume,h,saved,"other"))
assert(not pcall(h.resume,h,Data.encode({id="game",version=2,state={score=10}}),"game"))
assert(not pcall(h.resume,h,Data.encode({id="game",version=1,state={score="bad"}}),"game"))
assert(h.active.game==old)
restored:update(.1);restored:update(.1)
local done,result=restored:takeResult();assert(done and result==true)
local nodes={intro={kind="say",text="start",next="challenge"},challenge={kind="minigame",scene="game",resultVar="won",next="end"},["end"]={kind="end"}}
local story=Narrative.new(nodes,"intro")
local disk={}
local slots=Slots.new({read=function(k) return disk[k] end,write=function(k,v) disk[k]=v;return true end},"test",3)
assert(slots:write(1,story));assert(story:advance());assert(slots:write(1,story,saved))
local other=Narrative.new(nodes,"intro")
local ok,backup=slots:load(1,other);assert(ok and backup and other.current=="intro")
local candidate
ok,backup,candidate=slots:load(1,other,function(bytes,id) return h:resume(bytes,id) end)
assert(ok and not backup and candidate.active.game.score==10 and other.current=="challenge")
candidate:update(.1);candidate:update(.1);done,result=candidate:takeResult()
assert(done and other:finishMinigame(result) and other.current=="end" and other.variables.won==true)
h:close();h:start("noSave");assert(not pcall(h.checkpoint,h));h:close()
print("Data-only gameplay checkpoint and narrative slot tests passed")
