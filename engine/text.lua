-- Shared UTF-8 scalar validation; not grapheme segmentation.
local Text={}
function Text.ends(text)
  assert(type(text)=="string","text required")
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
function Text.validate(text) Text.ends(text);return text end
return Text
