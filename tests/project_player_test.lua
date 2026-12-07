local Player=require("engine.project_player")
local Project=require("engine.project")
local def=require("examples.player_manifest")
local g={push=function() end,pop=function() end,origin=function() end,setScissor=function() end,
 setColor=function() end,setFont=function() end,rectangle=function() end,printf=function() end,
 translate=function() end,scale=function() end,rotate=function() end}
local font={getHeight=function() return 14 end,getWrap=function(_,t) return #t,{t} end}
local disk={}
local fs={read=function(k) return disk[k] end,write=function(k,v) disk[k]=v;return true end}
local updates,closed,draws=0,0,0
local opts={graphics=g,font=font,width=640,height=360,filesystem=fs,factories={challenge=function(c)
 return {saveVersion=1,n=0,update=function(self) self.n=self.n+1;updates=updates+1;if self.n==3 then c.finish(false) end end,
 draw=function() draws=draws+1 end,close=function() closed=closed+1 end,
 snapshot=function(self) return {n=self.n} end,restore=function(self,s) assert(type(s.n)=="number");self.n=s.n end}
end}}
local p=Player.fromBytes(Project.encode(def),opts)
p:draw();p:advance();assert(p:advance());assert(p.story.current=="choice")
assert(p:choose(1) and p.host.active)
p:update(.1);p:draw();assert(draws==1 and p.host.active.game.n==1)
assert(p:save(1));p:update(.1);assert(p.host.active.game.n==2)
assert(p:load(1));assert(p.host.active.game.n==1 and closed==1)
p:update(.1);p:update(.1);assert(not p.host.active and p.story.current=="lose" and p.story.variables.won==false)
assert(p:save(1));p:resize(360,640);p:draw();p:close()
assert(disk["project_player-demo_novel_slot_1.sav"])
local sceneDef={version=1,id="scene-demo",title="Scene",entry={kind="scene",id="main"},scenes={main={objects={{id="o"}},logic={rules={
 {event="start",actions={{op="set",var="ready",value=true}}},
 {event="input.pressed:go",actions={{op="transform",object="o",property="x",value=20}}}
}}}}}
local s=Player.new(Project.new(sceneDef),{graphics=g,font=font,scene={bindings={go={{kind="key",code="space"}}}}})
s:dispatch("keypressed","space");s:update(.1);s:draw()
assert(s.scene.logic.variables.ready and s.scene.objects.o.components.transform.x==20)
s:close()
local noFactory={graphics=g,font=font}
assert(not pcall(Player.new,Project.new(def),noFactory))
print("Project player story, independent game checkpoint and scene input tests passed")
