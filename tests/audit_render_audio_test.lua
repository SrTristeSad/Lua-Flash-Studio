local Resources=require("engine.resources")
local Audio=require("engine.audio")
local Particles=require("engine.particles")
local freed,loaded=0,0
local g={newImage=function()
  loaded=loaded+1
  return {getDimensions=function() return 8,8 end,release=function() freed=freed+1 end}
end,newQuad=function() return {} end}
local cache=Resources.new(g,{maxImages=2,maxPixels=100,maxQuads=4})
local a=cache:image("a.png")
assert(cache:image("a.png")==a and cache:stats().pixels==64 and loaded==1)
assert(not pcall(cache.image,cache,"b.png") and freed==1 and cache:stats().images==1)
local atlas=cache:atlas("a.png",4,4)
assert(#atlas.frames==4 and cache:stats().quads==4)
assert(not pcall(cache.atlas,cache,"a.png",8,8))
assert(cache:stats().quads==4)
cache:clear();assert(cache:stats().pixels==0 and freed==1)
assert(a:getDimensions()==8)
local audio=Audio.new(function(id)
  local s={id=id}
  function s:setLooping(v) self.loop=v end
  function s:setVolume(v) self.gain=v end
  function s:play() if self.id=="broken" then return false end;self.playing=true end
  function s:isPlaying() return self.playing==true end
  function s:stop() self.playing=false;if self.id=="badStop" then error("stop failed") end end
  return s
end)
local music=audio:play("music","theme")
assert(audio:play("music","theme",{volume=.25,loop=false})==music and music.gain==.25 and music.loop==false)
assert(not pcall(audio.play,audio,"music","broken") and music:isPlaying())
local bad=audio:play("effects","badStop")
local good=audio:play("effects","ok")
assert(not pcall(audio.stopAll,audio) and #audio.tracks==0 and not music:isPlaying() and not good:isPlaying())
local depth=0
local particles=Particles.new({rate=0});particles:burst(2)
local gfx={push=function() depth=depth+1 end,pop=function() depth=depth-1 end,
  setColor=function() end,circle=function() error("draw failed") end}
assert(not pcall(particles.draw,particles,gfx) and depth==0)
print("Audit: resource budgets, audio replacement and graphics error recovery passed")
