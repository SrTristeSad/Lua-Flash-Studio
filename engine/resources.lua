-- Cache owns references, not external users of images/quads.
local Resources={}
Resources.__index=Resources
local function valid(path)
  if type(path)~="string" or path=="" or path:sub(1,1)=="/" or path:find("[\\:%c]") or path:find("//",1,true) then return false end
  for part in path:gmatch("[^/]+") do if part==".." or part=="." then return false end end
  return path:sub(-1)~="/"
end
local function limit(v,default,max)
  if v==nil then return default end
  assert(type(v)=="number" and v%1==0 and v>=1 and v<=max,"invalid resource budget")
  return v
end
function Resources.new(graphics,options)
  options=options or {}
  return setmetatable({graphics=graphics,images={},atlases={},imageCount=0,pixels=0,quadCount=0,
    maxImages=limit(options.maxImages,512,4096),
    maxPixels=limit(options.maxPixels,64*1024*1024,256*1024*1024),
    maxQuads=limit(options.maxQuads,131072,524288)},Resources)
end
function Resources:registerImage(path,image)
  assert(valid(path) and not self.images[path],"invalid or duplicate image path")
  assert(self.imageCount<self.maxImages,"image cache limit")
  local w,h=image:getDimensions()
  assert(type(w)=="number" and type(h)=="number" and w%1==0 and h%1==0 and w>=1 and h>=1,"invalid image dimensions")
  assert(w*h<=self.maxPixels-self.pixels,"image pixel budget exceeded")
  self.images[path]=image;self.imageCount=self.imageCount+1;self.pixels=self.pixels+w*h
  return image
end
function Resources:image(path)
  assert(valid(path),"invalid resource path")
  if self.images[path] then return self.images[path] end
  assert(self.imageCount<self.maxImages,"image cache limit")
  local image=self.graphics.newImage(path)
  local ok,err=pcall(self.registerImage,self,path,image)
  if not ok then
    if image.release then pcall(image.release,image) end
    error(err,0)
  end
  return image
end
function Resources:atlas(path,fw,fh)
  assert(type(fw)=="number" and fw>0 and fw%1==0 and type(fh)=="number" and fh>0 and fh%1==0,"invalid frame size")
  local image=self:image(path)
  local w,h=image:getDimensions()
  assert(w%fw==0 and h%fh==0,"atlas dimensions not divisible by frame size")
  local key=path..":"..fw..":"..fh
  if self.atlases[key] then return self.atlases[key] end
  local count=(w/fw)*(h/fh)
  assert(count<=65535,"atlas frame limit")
  assert(count<=self.maxQuads-self.quadCount,"atlas cache budget exceeded")
  local frames={}
  local ok,err=pcall(function()
    for y=0,h-fh,fh do for x=0,w-fw,fw do
      frames[#frames+1]=self.graphics.newQuad(x,y,fw,fh,w,h)
    end end
  end)
  if not ok then
    for _,q in ipairs(frames) do if q.release then pcall(q.release,q) end end
    error(err,0)
  end
  local atlas={image=image,frames=frames,width=fw,height=fh}
  self.atlases[key]=atlas;self.quadCount=self.quadCount+count
  return atlas
end
function Resources:stats()
  return {images=self.imageCount,pixels=self.pixels,quads=self.quadCount,
    maxImages=self.maxImages,maxPixels=self.maxPixels,maxQuads=self.maxQuads}
end
-- Drop cache references; existing sprite/rig references remain valid.
-- Stats describe this cache, not total process/GPU memory.
function Resources:clear()
  self.images={};self.atlases={};self.imageCount=0;self.pixels=0;self.quadCount=0
end
return Resources
