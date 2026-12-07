-- Independent game runtime. No dialogue, narrative UI or fixed game genre.
local Core=require("engine.core")
local Data=require("engine.game_data")
local Host={}
Host.__index=Host
local function scalar(v)
  return type(v)=="boolean" or type(v)=="string" or (type(v)=="number" and v==v and math.abs(v)<math.huge)
end
function Host.new(services)
  return setmetatable({services=services or {},registry={},active=nil},Host)
end
function Host:register(id,factory)
  assert(type(id)=="string" and id~="" and type(factory)=="function" and not self.registry[id])
  self.registry[id]=factory
end
function Host:start(id,options)
  assert(not self.active,"game already running")
  local factory=assert(self.registry[id],"unknown game")
  local run={id=id,core=Core.new(),done=false}
  local context={core=run.core,services=self.services,options=options or {}}
  function context.finish(value)
    assert(scalar(value),"game result must be scalar")
    if run.done or self.active~=run then return false end
    run.done=true;run.value=value;return true
  end
  self.active=run
  local ok,game=pcall(factory,context)
  if not ok or type(game)~="table" then
    self.active=nil
    for _,scene in pairs(run.core.scenes) do if scene.physics then scene.physics:close() end end
    error(ok and "invalid game instance" or game,0)
  end
  run.game=game
  return game
end
-- Opt-in persistence: games own their state schema, not engine objects.
function Host:checkpoint()
  local r=assert(self.active,"no active game")
  assert(not r.done and not r.core.updating,"checkpoint outside active update required")
  local g=r.game
  assert(type(g.snapshot)=="function" and type(g.restore)=="function","game does not support checkpoints")
  local v=g.saveVersion
  assert(type(v)=="number" and v>=1 and v<=1000000 and v%1==0,"invalid game save version")
  local state=g:snapshot()
  assert(type(state)=="table","checkpoint state must be a table")
  local raw=Data.encode({id=r.id,version=v,state=state})
  assert(#raw<=256*1024,"game checkpoint too large")
  return raw
end
-- Construct a separate candidate host. Existing runtime is untouched on failure.
function Host:resume(raw,expectedId,options)
  assert(type(raw)=="string" and #raw<=256*1024,"invalid checkpoint size")
  local d=Data.decode(raw)
  assert(type(d)=="table" and type(d.id)=="string" and d.id==expectedId and type(d.state)=="table","wrong game checkpoint")
  assert(type(d.version)=="number" and d.version>=1 and d.version<=1000000 and d.version%1==0,"invalid checkpoint version")
  local candidate=Host.new(self.services)
  for id,factory in pairs(self.registry) do candidate:register(id,factory) end
  local ok,err=pcall(function()
    local game=candidate:start(d.id,options)
    assert(type(game.restore)=="function" and type(game.snapshot)=="function" and game.saveVersion==d.version,"unsupported game checkpoint version")
    game:restore(d.state)
    assert(not candidate.active.done,"restore cannot finish a game")
  end)
  if not ok then pcall(candidate.close,candidate);error(err,0) end
  return candidate
end
function Host:dispatch(name,...)
  local run=self.active
  if not run or run.done then return end
  local method=run.game[name]
  if method then return method(run.game,...) end
end
-- Explicit lifecycle suspension; drawing remains possible for pause menus.
function Host:setPaused(value)
  assert(type(value)=="boolean","invalid pause state")
  local r=self.active
  if not r or r.done or (r.paused==true)==value then return false end
  r.paused=value
  self:dispatch(value and "pause" or "resume")
  return true
end
function Host:isPaused() return self.active~=nil and self.active.paused==true end
function Host:update(dt)
  if not self:isPaused() then self:dispatch("update",dt) end
end
function Host:draw(g,w,h)
  self:dispatch("draw",g,w,h)
end
function Host:close()
  local run=self.active
  if not run then return end
  self.active=nil
  local ok,err=pcall(function() if run.game.close then run.game:close() end end)
  for _,scene in pairs(run.core.scenes) do if scene.physics then scene.physics:close() end end
  if not ok then error(err,0) end
end
-- Completion is consumed outside the game's callbacks. false is a valid result.
function Host:takeResult()
  local run=self.active
  if not run or not run.done then return false end
  local value=run.value
  self:close()
  return true,value
end
return Host
