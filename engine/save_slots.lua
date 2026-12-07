-- Numbered slots around the existing compatible LUAFNOVEL 1 codec.
-- Keep one validated previous copy; not a guarantee of atomic writes.
local Save=require("engine.story_save")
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
local function validate(bytes,storyId,story)
  if not bytes then return false end
  local ok,s=pcall(Save.decode,bytes,storyId)
  if not ok then return false end
  local Narrative=require("engine.narrative")
  local probe=Narrative.new(story.nodes,story.current)
  local valid=pcall(probe.restore,probe,s)
  return valid,s
end
function Slots:write(index,story)
  local name=self:_name(index)
  local file="novel_"..name..".sav"
  local bytes=Save.encode(self.storyId,story:snapshot())
  local old=self.fs.read(file)
  if validate(old,self.storyId,story) then
    local ok,err=self.fs.write(file..".bak",old)
    if not ok then return false,err end
  end
  return self.fs.write(file,bytes)
end
function Slots:load(index,story)
  local file="novel_"..self:_name(index)..".sav"
  for _,suffix in ipairs({"",".bak"}) do
    local valid,s=validate(self.fs.read(file..suffix),self.storyId,story)
    if valid then story:restore(s);return true,suffix~="" end
  end
  return false,"invalid or missing save"
end
function Slots:inspect(index,story)
  local file="novel_"..self:_name(index)..".sav"
  local valid,s=validate(self.fs.read(file),self.storyId,story)
  if valid then return {status="ready",current=s.current} end
  local backup,b=validate(self.fs.read(file..".bak"),self.storyId,story)
  if backup then return {status="backup",current=b.current} end
  return {status="empty_or_invalid"}
end
return Slots
