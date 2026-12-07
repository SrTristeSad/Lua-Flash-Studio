local Resources={}
Resources.__index=Resources
local function valid(path)
  if type(path)~="string" or path=="" or path:sub(1,1)=="/" or path:find("[\\:%c]") or path:find("//",1,true) then return false end
  for part in path:gmatch("[^/]+") do if part==".." or part=="." then return false end end
  return path:sub(-1)~="/"
end
function Resources.new(graphics)
  return setmetatable({graphics=graphics,images={},atlases={}},Resources)
end
function Resources:image(path)
  assert(valid(path),"invalid resource path")
  if not self.images[path] then self.images[path]=self.graphics.newImage(path) end
  return self.images[path]
end
function Resources:atlas(path,fw,fh)
  assert(type(fw)=="number" and fw>0 and fw%1==0 and type(fh)=="number" and fh>0 and fh%1==0,"invalid frame size")
  local image=self:image(path)
  local w,h=image:getDimensions()
  assert(w%fw==0 and h%fh==0,"atlas dimensions not divisible by frame size")
  local key=path..":"..fw..":"..fh
  if self.atlases[key] then return self.atlases[key] end
  assert((w/fw)*(h/fh)<=65535,"atlas frame limit")
  local frames={}
  for y=0,h-fh,fh do for x=0,w-fw,fw do
    frames[#frames+1]=self.graphics.newQuad(x,y,fw,fh,w,h)
  end end
  local atlas={image=image,frames=frames,width=fw,height=fh}
  self.atlases[key]=atlas
  return atlas
end
function Resources:clear()
  self.images={};self.atlases={}
end
return Resources
