-- UTF-8 codepoint reveal, pagination and layout independent of graphics.
local Dialogue={}
Dialogue.__index=Dialogue
local function ends(text)
  local out={}
  local i=1
  while i<=#text do
    local b=text:byte(i)
    local n=b<128 and 1 or (b>=194 and b<=223 and 2) or (b>=224 and b<=239 and 3) or (b>=240 and b<=244 and 4)
    assert(n and i+n-1<=#text,"invalid UTF-8")
    for j=i+1,i+n-1 do local c=text:byte(j);assert(c>=128 and c<=191,"invalid UTF-8") end
    if n>2 then
      local c=text:byte(i+1)
      assert(not (b==224 and c<160 or b==237 and c>=160 or b==240 and c<144 or b==244 and c>=144),"invalid UTF-8 scalar")
    end
    i=i+n;out[#out+1]=i-1
  end
  return out
end
function Dialogue.new(speed)
  assert(type(speed)=="number" and speed>0 and speed<math.huge)
  return setmetatable({speed=speed,pages={""},page=1,count=0,boundaries={}},Dialogue)
end
function Dialogue:_page(i)
  self.page=i;self.count=0;self.boundaries=ends(self.pages[i])
end
function Dialogue:setText(text,wrap,width,maxLines)
  assert(type(text)=="string" and width>0 and maxLines>=1 and maxLines%1==0)
  ends(text)
  local lines=wrap(text,width)
  local pages={}
  for i=1,#lines,maxLines do
    local batch={}
    for j=i,math.min(i+maxLines-1,#lines) do batch[#batch+1]=lines[j] end
    pages[#pages+1]=table.concat(batch,"\n")
  end
  self.pages=#pages>0 and pages or {""}
  self:_page(1)
end
function Dialogue:update(dt)
  assert(type(dt)=="number" and dt>=0 and dt<math.huge)
  self.count=math.min(#self.boundaries,self.count+dt*self.speed)
end
function Dialogue:visible()
  return self.pages[self.page]:sub(1,self.boundaries[math.floor(self.count)] or 0)
end
function Dialogue:complete() return self.count>=#self.boundaries end
-- true only when the caller may advance the story.
function Dialogue:advance()
  if not self:complete() then self.count=#self.boundaries;return false end
  if self.page<#self.pages then self:_page(self.page+1);return false end
  return true
end
function Dialogue.layout(w,h,fontHeight)
  local margin=math.max(8,math.min(24,w*.035))
  local pad=math.max(8,math.min(20,w*.025))
  local height=math.min(h-margin*2,math.max(fontHeight*6+pad*2,h*(w<h and .36 or .32)))
  local x,y=margin,h-margin-height
  local line=math.ceil(fontHeight*1.3)
  local bodyHeight=height-pad*2-line*2
  return {x=x,y=y,w=w-margin*2,h=height,pad=pad,line=line,
    bodyX=x+pad,bodyY=y+pad+line,bodyW=math.max(1,w-margin*2-pad*2),
    maxLines=math.max(1,math.floor(bodyHeight/line))}
end
return Dialogue
