local F={}
function F.parse(text,count)
  assert(type(text)=="string" and #text>0 and #text<=16384,"invalid sequence")
  assert(type(count)=="number" and count%1==0 and count>=1 and count<=65535,"invalid atlas count")
  local out={}
  for token in (text..","):gmatch("(.-),") do
    token=token:match("^%s*(.-)%s*$")
    local a,b=token:match("^(%d+)%s*%-%s*(%d+)$")
    if not a then a=token:match("^(%d+)$");b=a end
    a,b=tonumber(a),tonumber(b)
    assert(a and b and a>=1 and b>=1 and a<=count and b<=count,"frame outside atlas")
    for i=a,b,a<=b and 1 or -1 do assert(#out<4096,"frame sequence limit");out[#out+1]=i end
  end
  assert(#out>0,"empty sequence");return out
end
return F
