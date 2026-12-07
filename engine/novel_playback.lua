-- Auto and skip only operate on dialogue; never choose a branch or finish a game.
local Playback={}
Playback.__index=Playback
function Playback.new(delay)
  assert(type(delay)=="number" and delay>=0 and delay<math.huge)
  return setmetatable({mode="manual",delay=delay,elapsed=0,seen={}},Playback)
end
function Playback:setMode(mode)
  assert(mode=="manual" or mode=="auto" or mode=="skipSeen" or mode=="skipAll","invalid playback mode")
  self.mode=mode;self.elapsed=0
end
function Playback:resetTimer() self.elapsed=0 end
function Playback:restoreSeen(story)
  self.seen={}
  for _,h in ipairs(story.history) do
    if story.nodes[h.id].kind=="say" then self.seen[h.id]=true end
  end
  self:resetTimer()
end
function Playback:history(story,locale)
  local entries={}
  for _,h in ipairs(story.history) do
    local n=story.nodes[h.id]
    if n.kind=="say" then
      entries[#entries+1]={speaker=locale and locale:speaker(n) or n.speaker or "",text=locale and locale:line(n) or n.text}
    elseif n.kind=="choice" and h.choice then
      local o=n.options[h.choice]
      entries[#entries+1]={speaker="",text=locale and locale:text(o.textKey,o.text) or o.text,choice=true}
    end
  end
  return entries
end
function Playback:advance(story,dialogue)
  self:resetTimer()
  if story:node().kind~="say" then return false end
  if not dialogue:advance() then return false end
  self.seen[story.current]=true
  return story:advance()
end
function Playback:update(dt,story,dialogue,voicePlaying)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  if story:node().kind~="say" or self.mode=="manual" then self:resetTimer();return false end
  if self.mode=="skipSeen" or self.mode=="skipAll" then
    if self.mode=="skipSeen" and not self.seen[story.current] then self:setMode("manual");return false end
    return self:advance(story,dialogue)
  end
  if not dialogue:complete() or voicePlaying then self:resetTimer();return false end
  self.elapsed=self.elapsed+dt
  if self.elapsed>=self.delay then return self:advance(story,dialogue) end
  return false
end
return Playback
