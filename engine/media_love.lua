-- LÖVE decoder adapter for MediaImport. Storage remains an explicit exclusive writer.
local M={}
function M.adapter(love,createExclusive)
  assert(type(createExclusive)=="function","exclusive writer required")
  return {createExclusive=createExclusive,validate=function(bytes,asset)
    local file,data,decoder,chunk
    local ok,result=pcall(function()
      file=love.filesystem.newFileData(bytes,asset.path)
      if asset.kind=="image" or asset.kind=="atlas" then
        data=love.image.newImageData(file)
        local w,h=data:getDimensions()
        assert(w>=1 and h>=1 and w<=8192 and h<=8192 and w*h<=16777216,"image dimensions exceed budget")
        if asset.kind=="atlas" then
          assert(w%asset.frameWidth==0 and h%asset.frameHeight==0 and w/asset.frameWidth*h/asset.frameHeight<=65535,"invalid atlas dimensions")
        end
      else
        decoder=love.sound.newDecoder(file,4096)
        local duration=decoder:getDuration()
        assert(duration>0 and duration<=7200,"audio duration out of range")
        chunk=decoder:decode();assert(chunk and chunk:getSampleCount()>0,"empty audio")
      end
      return true
    end)
    for _,v in pairs({file=file,data=data,decoder=decoder,chunk=chunk}) do if v.release then pcall(v.release,v) end end
    return ok and result==true
  end}
end
return M
