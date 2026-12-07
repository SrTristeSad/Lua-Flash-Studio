-- Shared structural validation for gameplay save envelopes.
local Data=require("engine.game_data")
local Checkpoint={}
function Checkpoint.decode(raw,expectedId)
  assert(type(raw)=="string" and #raw<=256*1024,"invalid checkpoint size")
  local d=Data.decode(raw)
  assert(type(d)=="table" and type(d.id)=="string" and d.id~="" and d.id==expectedId and type(d.state)=="table","wrong game checkpoint")
  for k in pairs(d) do assert(k=="id" or k=="version" or k=="state","unknown checkpoint field") end
  assert(type(d.version)=="number" and d.version>=1 and d.version<=1000000 and d.version%1==0,"invalid checkpoint version")
  return d
end
return Checkpoint
