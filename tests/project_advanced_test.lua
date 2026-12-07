local Project=require("engine.project")
local Player=require("engine.project_player")
local def={version=1,id="advanced",title="Advanced",entry={kind="scene",id="main"},scenes={main={
 objects={{id="actor"}},logic={variables={hp=100},rules={{event="damage",actions={{op="add",var="hp",value=-25}}}}},
 config={ui={widgets={{id="bar",kind="bar",var="hp",max=100,w=.5,h=.1},
 {id="hit",kind="button",text="Hit",event="damage",x=.5,w=.5,h=.2},
 {id="label",kind="label",var="hp",text="HP: ",y=.2,h=.1}}}}
}}}
local project=Project.decode(Project.encode(def))
local p=Player.new(project,{graphics={},font={getHeight=function() return 14 end},width=100,height=100})
assert(p.hud.ui.nodes.bar.value==1)
assert(p:dispatch("pointer","touch",1,"down",75,10))
assert(p:dispatch("pointer","touch",1,"up",75,10))
p:update(.01);assert(p.hud.ui.nodes.bar.value==.75 and p.hud.ui.nodes.label.text=="HP: 75")
p:close()
def.scenes.main.config.ui.widgets[2].event="../bad";assert(not pcall(Project.new,def))
local novel={version=1,id="mesh",title="Mesh",entry={kind="story"},
 assets={skin={kind="image",path="assets/skin.png"}},
 catalog={characters={actor={expressions={default={rig={width=20,height=20,bones={{id="root"}},meshes={{
 asset="skin",vertices={{x=0,y=0,u=0,v=0,weights={{bone="root",weight=1}}},
 {x=10,y=0,u=1,v=0,weights={{bone="root",weight=1}}},
 {x=0,y=10,u=0,v=1,weights={{bone="root",weight=1}}}},triangles={1,2,3}
 }}}}}}}},
 story={start="a",nodes={a={kind="say",text="Hi",view={actors={{id="actor"}}},next="end"},["end"]={kind="end"}}}}
local count=0
local g={newImage=function() return {getDimensions=function() return 20,20 end} end,newMesh=function()
  return {setVertexMap=function() end,setTexture=function() end,release=function() count=count+1 end}
end}
local q=Player.new(Project.new(novel),{graphics=g,font={getHeight=function()return 14 end,getWrap=function(_,t)return #t,{t}end}})
assert(q.stage.entries["actor:actor"].object.components.rig.parts[1].skin.mesh)
q:close();assert(count==1)
novel.catalog.characters.actor.expressions.default.rig.meshes[1].triangles[3]=9
assert(not pcall(Project.new,novel))
print("Declarative HUD and weighted mesh lifecycle tests passed")
