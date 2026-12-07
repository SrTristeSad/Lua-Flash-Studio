-- Independent game runtime. No dialogue, narrative UI or fixed game genre.
local Core=require("engine.core")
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
function Host:dispatch(name,...)
  local run=self.active
  if not run or run.done then return end
  local method=run.game[name]
  if method then return method(run.game,...) end
end
function Host:update(dt)
  self:dispatch("update",dt)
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
