-- Numbered slots; legacy narrative formats and optional gameplay envelope.
-- Keep one validated previous copy; not a guarantee of atomic writes.
local Save=require("engine.story_save")
local Data=require("engine.game_data")
local Checkpoint=require("engine.checkpoint")
local MAGIC="LUAFGAME 1\n"
local PLAYER="LUAFPLAYER 1\n"
local Slots={}
Slots.__index=Slots
function Slots.new(fs,storyId,count)
  assert(type(count)=="number" and count%1==0 and count>=1 and count<=99)
  return setmetatable({fs=fs,storyId=storyId,count=count},Slots)
end
function Slots:_name(index)
  assert(type(index)=="number" and index%1==0 and index>=1 and index<=self.count,"invalid slot")
  return "slot_"..index
end
local function validate(bytes,storyId,story,validatePresentation)
  if not bytes then return false end
  local ok,s,game,presentation=pcall(function()
    if bytes:sub(1,#PLAYER)==PLAYER then
      local d=Data.decode(bytes:sub(#PLAYER+1))
      assert(type(d)=="table" and type(d.story)=="string" and type(d.presentation)=="table","invalid player envelope")
      for k in pairs(d) do assert(k=="story" or k=="game" or k=="presentation","unknown player field") end
      assert(type(validatePresentation)=="function" and validatePresentation(d.presentation)==true,"invalid presentation state")
      return Save.decode(d.story,storyId),d.game,d.presentation
    end
    if bytes:sub(1,#MAGIC)==MAGIC then
      local d=Data.decode(bytes:sub(#MAGIC+1))
      assert(type(d)=="table" and type(d.story)=="string" and type(d.game)=="string" and #d.game<=256*1024,"invalid gameplay envelope")
      for k in pairs(d) do assert(k=="story" or k=="game","unknown save envelope field") end
      return Save.decode(d.story,storyId),d.game
    end
    return Save.decode(bytes,storyId)
  end)
  if not ok then return false end
  local Narrative=require("engine.narrative")
  local probe=Narrative.new(story.nodes,story.current)
  local valid=pcall(probe.restore,probe,s)
  if valid and game~=nil then
    if probe:node().kind~="minigame" or not pcall(Checkpoint.decode,game,probe:node().scene) then return false end
  end
  return valid,s,game,presentation
end
function Slots:write(index,story,game,presentation,validatePresentation)
  local name=self:_name(index)
  local file="novel_"..name..".sav"
  local bytes=Save.encode(self.storyId,story:snapshot())
  if game~=nil then
    assert(story:node().kind=="minigame" and type(game)=="string" and #game<=256*1024,"invalid gameplay save")
    Checkpoint.decode(game,story:node().scene)
    bytes=MAGIC..Data.encode({story=bytes,game=game})
  end
  if presentation~=nil then
    assert(type(validatePresentation)=="function" and validatePresentation(presentation)==true,"invalid presentation state")
    bytes=PLAYER..Data.encode({story=Save.encode(self.storyId,story:snapshot()),game=game,presentation=presentation})
  end
  local old=self.fs.read(file)
  if validate(old,self.storyId,story,validatePresentation) then
    local ok,err=self.fs.write(file..".bak",old)
    if not ok then return false,err end
  end
  return self.fs.write(file,bytes)
end
function Slots:load(index,story,prepare,validatePresentation)
  local file="novel_"..self:_name(index)..".sav"
  for _,suffix in ipairs({"",".bak"}) do
    local valid,s,game,presentation=validate(self.fs.read(file..suffix),self.storyId,story,validatePresentation)
    if valid then
      local ready,candidate=true,nil
      if game~=nil then
        ready=false
        if type(prepare)=="function" then
          ready,candidate=pcall(prepare,game,story.nodes[s.current].scene)
          ready=ready and candidate~=nil and candidate~=false
        end
      end
      if ready then story:restore(s);return true,suffix~="",candidate,presentation end
    end
  end
  return false,"invalid or missing save"
end
function Slots:inspect(index,story,validatePresentation)
  local file="novel_"..self:_name(index)..".sav"
  local valid,s=validate(self.fs.read(file),self.storyId,story,validatePresentation)
  if valid then return {status="ready",current=s.current} end
  local backup,b=validate(self.fs.read(file..".bak"),self.storyId,story,validatePresentation)
  if backup then return {status="backup",current=b.current} end
  return {status="empty_or_invalid"}
end
return Slots
