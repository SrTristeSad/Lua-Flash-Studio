-- Data-only presentation settings, independent of the future editor.
local Theme={}
local defaults={panel={.10,.08,.17,.94},text={1,1,1,1},speaker={.85,.75,1,1},button={.11,.09,.18,.94},radius=12,speed=45}
function Theme.new(options)
  options=options or {}
  local out={}
  for _,key in ipairs({"panel","text","speaker","button"}) do
    local c=options[key] or defaults[key]
    assert(type(c)=="table")
    out[key]={}
    for i=1,4 do
      local v=c[i]
      if i==4 and v==nil then v=1 end
      assert(type(v)=="number" and v>=0 and v<=1,"invalid theme color")
      out[key][i]=v
    end
  end
  out.radius=options.radius or defaults.radius
  out.speed=options.speed or defaults.speed
  assert(type(out.radius)=="number" and out.radius>=0 and out.radius<=40)
  assert(type(out.speed)=="number" and out.speed>0 and out.speed<=1000)
  return out
end
return Theme
