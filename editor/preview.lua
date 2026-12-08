-- Preview uses a validated snapshot and never receives the mutable document.
-- Caller supplies trusted factories/backends. Filesystem and services are
-- intentionally not copied from the editor workspace.
local Player=require("engine.project_player")
local Preview={}
Preview.__index=Preview
function Preview.new()
  return setmetatable({player=nil,revision=nil,document=nil},Preview)
end
function Preview:start(document,options)
  assert(type(options)=="table","preview options required")
  if self.player then return false,"preview already active" end
  local opts={}
  for _,k in ipairs({"graphics","font","width","height","theme","language","physics","audio","factories","resourceBudget","scene","gameOptions","entryScene","storyStart"}) do opts[k]=options[k] end
  -- Separate storage for each preview session, never project saves on disk.
  local saves={}
  opts.filesystem={read=function(k)return saves[k]end,write=function(k,v)saves[k]=v;return true end}
  opts.services={physics=opts.physics,audio=opts.audio}
  local player
  opts.services.save=function() if player then return player:save(1) end return false end
  opts.services.load=function() if player then return player:load(1) end return false end
  local revision=document.revision
  local ok,result=pcall(Player.fromBytes,document:encode(),opts)
  if not ok then return false,tostring(result) end
  player=result;self.player=player;self.revision=revision;self.document=document
  return true,player
end
function Preview:isStale()
  return self.player~=nil and self.document.revision~=self.revision
end
function Preview:stop()
  local p=self.player
  self.player=nil;self.document=nil;self.revision=nil
  if not p then return true end
  local ok,err=pcall(p.close,p)
  if not ok then return false,tostring(err) end
  return true
end
return Preview
