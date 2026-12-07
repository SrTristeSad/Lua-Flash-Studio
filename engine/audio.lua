-- Small mixer with independent music, voice and effects channels.
-- Factory receives a registered asset ID and a streaming/static hint.
local Audio={}
Audio.__index=Audio
local function volume(v)
  assert(type(v)=="number" and v>=0 and v<=1,"invalid volume")
  return v
end
function Audio.new(factory)
  assert(type(factory)=="function")
  return setmetatable({factory=factory,master=1,channels={music=1,voice=1,effects=1},tracks={},maxEffects=16,paused={}},Audio)
end
function Audio:_apply(track)
  track.source:setVolume(self.master*self.channels[track.channel]*track.gain)
end
function Audio:setVolume(channel,gain)
  volume(gain)
  if channel=="master" then self.master=gain
  else assert(self.channels[channel]~=nil,"unknown channel");self.channels[channel]=gain end
  for _,track in ipairs(self.tracks) do self:_apply(track) end
end
function Audio:stop(channel)
  assert(self.channels[channel]~=nil,"unknown channel")
  local first
  for i=#self.tracks,1,-1 do
    if self.tracks[i].channel==channel then
      local t=table.remove(self.tracks,i)
      local ok,err=pcall(t.source.stop,t.source)
      if not ok and first==nil then first=tostring(err) end
    end
  end
  if first then error(first,0) end
end
function Audio:update()
  for i=#self.tracks,1,-1 do
    if not self.tracks[i].suspended and not self.tracks[i].source:isPlaying() then table.remove(self.tracks,i) end
  end
end
function Audio:play(channel,id,options)
  assert(self.channels[channel]~=nil and type(id)=="string" and id~="","invalid audio request")
  options=options or {}
  local gain=volume(options.volume or 1)
  self:update()
  if channel=="music" and not options.restart then
    for _,t in ipairs(self.tracks) do
      if t.channel==channel and t.id==id then
        t.source:setLooping(options.loop~=false)
        t.gain=gain;self:_apply(t)
        return t.source
      end
    end
  end
  local source=self.factory(id,channel=="music" and "stream" or "static")
  assert(source,"unknown audio asset")
  local track={channel=channel,id=id,source=source,gain=gain}
  -- Prepare/play the new source before stopping the old one. A failed source
  -- must not silently interrupt the currently playing music.
  local ok,err=pcall(function()
    source:setLooping(channel=="music" and options.loop~=false)
    self:_apply(track)
    if self.paused[channel] then track.suspended=true else
      local playing=source:play()
      assert(playing~=false,"audio playback rejected")
    end
    if channel~="effects" then self:stop(channel)
    else
      local count,first=0,nil
      for i,t in ipairs(self.tracks) do if t.channel==channel then count=count+1;first=first or i end end
      if count>=self.maxEffects then
        local old=table.remove(self.tracks,first);old.source:stop()
      end
    end
  end)
  if not ok then pcall(source.stop,source);error(err,0) end
  self.tracks[#self.tracks+1]=track
  return source
end
-- Pause only the selected mixer channel (or all channels); preserve playheads.
function Audio:pause(channel)
  if channel==nil then
    for c in pairs(self.channels) do self:pause(c) end
    return
  end
  assert(self.channels[channel]~=nil,"unknown channel")
  if self.paused[channel] then return end
  self:update()
  self.paused[channel]=true
  for _,t in ipairs(self.tracks) do
    if t.channel==channel and t.source:isPlaying() then t.source:pause();t.suspended=true end
  end
end
function Audio:resume(channel)
  if channel==nil then
    for c in pairs(self.channels) do self:resume(c) end
    return
  end
  assert(self.channels[channel]~=nil,"unknown channel")
  self.paused[channel]=nil
  for _,t in ipairs(self.tracks) do
    if t.channel==channel and t.suspended then
      assert(t.source:play()~=false,"audio playback rejected");t.suspended=nil
    end
  end
end
function Audio:isPlaying(channel)
  for _,t in ipairs(self.tracks) do if t.channel==channel and t.source:isPlaying() then return true end end
  return false
end
function Audio:stopAll()
  local tracks=self.tracks;self.tracks={};self.paused={}
  local first
  for _,t in ipairs(tracks) do
    local ok,err=pcall(t.source.stop,t.source)
    if not ok and first==nil then first=tostring(err) end
  end
  if first then error(first,0) end
end
return Audio
