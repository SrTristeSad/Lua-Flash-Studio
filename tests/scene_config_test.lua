local Project=require("engine.project")
local Player=require("engine.project_player")
local Import=require("engine.media_import")
local def={version=1,id="configured",title="Configured",entry={kind="scene",id="main"},scenes={main={
 objects={{id="hero"}},logic={rules={{event="input.pressed:jump",actions={{op="add",var="jumps",value=1}}}}},
 config={width=320,height=180,bindings={jump={{kind="virtual",code="jump"},{kind="key",code="space"}}},
 controls={{action="jump",x=.7,y=.7,w=.3,h=.3}}}
}}}
local p=Project.decode(Project.encode(def))
local g={}
local font={getHeight=function() return 14 end}
local player=Player.new(p,{graphics=g,font=font,width=320,height=180})
assert(player.camera.width==320)
player:dispatch("pointer","touch",1,"down",280,150);player:update(.01)
assert(player.scene.logic.variables.jumps==1 and player.actions:down("jump"))
player:dispatch("pointer","touch",1,"up",280,150);assert(not player.actions:down("jump"))
player:dispatch("keypressed","space");player:update(.01);assert(player.scene.logic.variables.jumps==2)
player:resize(640,360);assert(not player.actions:down("jump"));player:close()
def.scenes.main.config.bodies={hero={kind="dynamic"}}
assert(not pcall(Project.new,def))
def.scenes.main.config.physics={gravityY=0}
local physicsProject=Project.new(def)
assert(not pcall(Player.new,physicsProject,{graphics=g,font=font}))
def.scenes.main.config.bodies.hero.shape="unknown"
assert(not pcall(Project.new,def))
local bytes=string.char(137,80,78,71,13,10,26,10).."test"
local disk={}
local adapter={validate=function(b,a) return b==bytes and a.kind=="image" end,
 createExclusive=function(path,b) if disk[path] then return false,"exists" end;disk[path]=b;return true end}
local imported,path=Import.add(p,"hero","png",bytes,adapter)
assert(path=="assets/hero.png" and disk[path]==bytes and imported:asset("hero").path==path)
assert(not p.manifest.assets.hero)
assert(not pcall(Import.add,imported,"hero","png",bytes,adapter))
assert(not pcall(Import.add,p,"../hero","png",bytes,adapter))
assert(not pcall(Import.add,p,"bad","png","not media",adapter))
assert(not Import.add(p,"hero","png",bytes,adapter))
print("Declarative scene configuration and media import tests passed")
