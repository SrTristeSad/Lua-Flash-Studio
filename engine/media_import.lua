-- Trusted authoring adapter. Input bytes come from an explicitly selected file.
-- Destination adapter must implement exclusive creation, not overwrite.
local Project=require("engine.project")
local Data=require("engine.game_data")
local Import={}
local kinds={png="image",jpg="image",jpeg="image",ogg="audio",wav="audio",mp3="audio"}
local function magic(ext,b)
  if ext=="png" then return b:sub(1,8)==string.char(137,80,78,71,13,10,26,10)
  elseif ext=="jpg" or ext=="jpeg" then return b:sub(1,3)==string.char(255,216,255)
  elseif ext=="ogg" then return b:sub(1,4)=="OggS"
  elseif ext=="wav" then return b:sub(1,4)=="RIFF" and b:sub(9,12)=="WAVE"
  elseif ext=="mp3" then return b:sub(1,3)=="ID3" or (b:byte(1)==255 and (b:byte(2) or 0)>=224) end
end
function Import.add(project,id,extension,bytes,adapter,options)
  assert(getmetatable(project)==Project,"validated project required")
  assert(type(id)=="string" and #id<=64 and id:match("^[A-Za-z0-9_%-]+$"),"invalid resource ID")
  assert(type(extension)=="string","invalid extension");extension=extension:lower()
  local kind=assert(kinds[extension],"unsupported media format")
  assert(type(bytes)=="string" and #bytes>0 and #bytes<=32*1024*1024,"media size limit")
  assert(magic(extension,bytes),"media signature mismatch")
  assert(type(adapter)=="table" and type(adapter.validate)=="function" and type(adapter.createExclusive)=="function","trusted media adapter required")
  assert(not project.manifest.assets[id],"resource ID already exists")
  local d=Data.decode(Data.encode(project.manifest))
  local asset={kind=kind,path="assets/"..id.."."..extension}
  if options and options.frameWidth then
    assert(kind=="image","atlas needs image");asset.kind="atlas";asset.frameWidth=options.frameWidth;asset.frameHeight=options.frameHeight
  end
  for _,a in pairs(d.assets) do assert(a.path:lower()~=asset.path:lower(),"resource destination already registered") end
  d.assets[id]=asset
  local candidate=Project.new(d)
  -- Adapter must decode/check image dimensions or audio format with a trusted decoder.
  assert(adapter.validate(bytes,asset)==true,"media validation failed")
  local ok,err=adapter.createExclusive(asset.path,bytes)
  if ok~=true then return nil,err or "could not create resource" end
  return candidate,asset.path
end
return Import
