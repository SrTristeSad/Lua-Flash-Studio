-- Declarative scene setup, independent from platform adapters.
local Actions=require("engine.action_input")
local Controls=require("engine.virtual_controls")
local Physics=require("engine.physics")
local Data=require("engine.game_data")
local HUD=require("engine.project_ui")
local Config={}
local function fields(t,allowed)
  assert(type(t)=="table","invalid scene config")
  for k in pairs(t) do assert(allowed[k],"unknown scene config field: "..tostring(k)) end
end
local function num(v,lo,hi)
  assert(type(v)=="number" and v>=lo and v<=hi,"invalid scene number")
end
local function opt(t,k,lo,hi) if t[k]~=nil then num(t[k],lo,hi) end end
local function array(t,max)
  assert(type(t)=="table" and #t<=max,"invalid scene list")
  for k in pairs(t) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#t,"invalid list index") end
  for i=1,#t do assert(t[i]~=nil,"sparse scene list") end
end
local function bool(v) assert(v==nil or type(v)=="boolean","invalid scene flag") end
local function event(s) assert(type(s)=="string" and #s<=96 and s:match("^[A-Za-z0-9_.:%-]+$"),"invalid event name") end
function Config.validate(project,scene,cfg)
  fields(cfg,{width=true,height=true,map=true,bindings=true,controls=true,physics=true,bodies=true,collisions=true,joints=true,mapColliders=true,ui=true})
  opt(cfg,"width",1,16384);opt(cfg,"height",1,16384)
  local map
  if cfg.map then map=project:map(cfg.map) end
  local bindings=Actions.new(cfg.bindings or {})
  local controls=cfg.controls or {};array(controls,32)
  for _,c in ipairs(controls) do
    fields(c,{action=true,x=true,y=true,w=true,h=true})
    assert(bindings.bindings[c.action],"unknown virtual action")
    local found=false
    for _,b in ipairs(bindings.bindings[c.action]) do if b.kind=="virtual" and b.code==c.action then found=true end end
    assert(found,"virtual button requires corresponding binding")
  end
  Controls.new(controls)
  local bodies=cfg.bodies or {};local ids={};local count=0
  if cfg.physics then
    fields(cfg.physics,{gravityX=true,gravityY=true,step=true,maxSteps=true})
    opt(cfg.physics,"gravityX",-100000,100000);opt(cfg.physics,"gravityY",-100000,100000)
    opt(cfg.physics,"step",1/240,1/15);opt(cfg.physics,"maxSteps",1,32)
    assert(not cfg.physics.maxSteps or cfg.physics.maxSteps%1==0,"invalid substep count")
  else assert(next(bodies)==nil,"bodies require physics") end
  assert(type(bodies)=="table")
  for id,b in pairs(bodies) do
    count=count+1;assert(count<=2048,"body limit")
    local o=assert(scene.objects[id],"unknown body object")
    assert(not o.parent and o.components.transform.scaleX==1 and o.components.transform.scaleY==1,"body requires unscaled root")
    fields(b,{kind=true,shape=true,radius=true,width=true,height=true,density=true,friction=true,restitution=true,gravityScale=true,fixedRotation=true,bullet=true,sensor=true,linearDamping=true,angularDamping=true})
    assert(b.kind==nil or b.kind=="static" or b.kind=="dynamic" or b.kind=="kinematic","invalid body kind")
    assert(b.shape==nil or b.shape=="box" or b.shape=="circle","declarative body shape unsupported")
    opt(b,"radius",.1,10000);opt(b,"width",.1,10000);opt(b,"height",.1,10000)
    opt(b,"density",.001,1000);opt(b,"friction",0,10);opt(b,"restitution",0,1);opt(b,"gravityScale",-10,10)
    opt(b,"linearDamping",0,100);opt(b,"angularDamping",0,100)
    bool(b.fixedRotation);bool(b.bullet);bool(b.sensor);ids[#ids+1]=id
  end
  table.sort(ids)
  local generated={}
  local layers=cfg.mapColliders or {};array(layers,32)
  if #layers>0 then assert(map and cfg.physics,"tile colliders require map and physics") end
  local used,total={},0
  for _,layer in ipairs(layers) do
    assert(type(layer)=="string" and not used[layer],"invalid or duplicate collider layer")
    used[layer]=true
    for i,r in ipairs(map:colliders(layer)) do
      total=total+1;assert(total+count<=4096,"total collider limit")
      assert(r.w<=10000 and r.h<=10000,"tile collider exceeds physics dimensions")
      local id="tile:"..layer..":"..i
      assert(not scene.objects[id],"tile body ID conflict")
      generated[id]=true
    end
  end
  local joints=cfg.joints or {};array(joints,256)
  if #joints>0 then assert(cfg.physics,"joints require physics") end
  local jointIds={}
  for _,j in ipairs(joints) do
    fields(j,{id=true,a=true,b=true,kind=true,x=true,y=true,collide=true})
    assert(type(j.id)=="string" and #j.id<=64 and j.id:match("^[A-Za-z0-9_%-]+$") and not jointIds[j.id],"invalid joint ID")
    jointIds[j.id]=true
    assert(bodies[j.a] and bodies[j.b] and j.a~=j.b,"unknown joint bodies")
    assert(j.kind=="distance" or j.kind=="revolute","unsupported joint")
    opt(j,"x",-1e6,1e6);opt(j,"y",-1e6,1e6);bool(j.collide)
    if j.kind=="distance" then assert(j.x==nil and j.y==nil,"distance uses body centers") end
  end
  if cfg.ui then HUD.new(scene,cfg.ui) end
  local collisions=cfg.collisions or {};array(collisions,128)
  if #collisions>0 then assert(cfg.physics and scene.logic,"collision rules require physics and logic") end
  for _,c in ipairs(collisions) do
    fields(c,{a=true,b=true,phase=true,event=true})
    assert((bodies[c.a] or generated[c.a]) and (bodies[c.b] or generated[c.b]) and c.a~=c.b,"unknown collision bodies")
    assert(c.phase=="begin" or c.phase=="end","invalid collision phase");event(c.event)
  end
  return ids,map
end
function Config.copy(cfg) return Data.decode(Data.encode(cfg)) end
function Config.attachPhysics(project,scene,cfg,backend)
  local ids,map=Config.validate(project,scene,cfg)
  if not cfg.physics then return end
  assert(backend,"physics backend required")
  local p=Physics.new(scene,backend,cfg.physics)
  local made={}
  local ok,err=pcall(function()
    for _,id in ipairs(ids) do p:add(id,cfg.bodies[id]) end
    for _,layer in ipairs(cfg.mapColliders or {}) do
      for _,id in ipairs(map:buildPhysics(layer,scene,p,"tile:"..layer)) do made[#made+1]=id end
    end
    for _,j in ipairs(cfg.joints or {}) do p:joint(j.id,j.a,j.b,j) end
  end)
  if not ok then
    p:close()
    for _,id in ipairs(made) do scene:remove(id) end
    error(err,0)
  end
  return p
end
return Config
