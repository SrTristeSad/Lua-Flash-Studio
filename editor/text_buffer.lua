-- UTF-8 scalar cursor positions, independent of the GUI.
local Text=require("engine.text")
local B={}
function B.new(value,limit)
  Text.validate(value)
  return {value=value,cursor=#value,limit=limit,all=false}
end
local function bounds(b)
  local before,after=0,#b.value
  for _,p in ipairs(Text.ends(b.value)) do
    if p<b.cursor then before=p elseif p>b.cursor then after=p;break end
  end
  return before,after
end
function B.insert(b,text)
  Text.validate(text)
  local cursor=b.all and 0 or b.cursor
  local value=b.all and "" or b.value
  if #value+#text>b.limit then return false end
  b.value=value:sub(1,cursor)..text..value:sub(cursor+1)
  b.cursor=cursor+#text;b.all=false;return true
end
function B.key(b,key)
  if key=="all" then b.all=true;return end
  local prev,next=bounds(b)
  if key=="left" then b.cursor=b.all and 0 or prev
  elseif key=="right" then b.cursor=b.all and #b.value or next
  elseif key=="home" then b.cursor=0
  elseif key=="end" then b.cursor=#b.value
  elseif key=="backspace" or key=="delete" then
    if b.all then b.value="";b.cursor=0
    elseif key=="backspace" and b.cursor>0 then
      b.value=b.value:sub(1,prev)..b.value:sub(b.cursor+1);b.cursor=prev
    elseif key=="delete" and b.cursor<#b.value then
      b.value=b.value:sub(1,b.cursor)..b.value:sub(next+1)
    end
  end
  b.all=false
end
return B
