-- Optional bounded in-memory logger and read-only scene inspection.
local D={}
D.__index=D
local levels={debug=true,info=true,warn=true,error=true}
local function text(s,max)
  assert(type(s)=="string","diagnostic text required")
  return s:sub(1,max)
end
function D.new(capacity,clock)
  capacity=capacity or 256
  assert(type(capacity)=="number" and capacity%1==0 and capacity>=1 and capacity<=4096,"invalid log capacity")
  assert(clock==nil or type(clock)=="function","invalid clock")
  return setmetatable({capacity=capacity,clock=clock or os.clock,ring={},next=1,count=0,sequence=0},D)
end
function D:log(level,category,message)
  assert(levels[level],"invalid log level")
  category=text(category,80);message=text(message,2048)
  self.sequence=self.sequence+1
  self.ring[self.next]={sequence=self.sequence,time=self.clock(),level=level,category=category,message=message}
  self.next=self.next%self.capacity+1
  self.count=math.min(self.capacity,self.count+1)
end
function D:entries(level)
  assert(level==nil or levels[level],"invalid filter")
  local result={}
  for i=0,self.count-1 do
    local r=self.ring[(self.next-self.count+i-1)%self.capacity+1]
    if not level or r.level==level then
      result[#result+1]={sequence=r.sequence,time=r.time,level=r.level,category=r.category,message=r.message}
    end
  end
  return result
end
function D:clear() self.ring={};self.next=1;self.count=0 end
function D.inspect(core)
  local out={scenes=0,objects=0,components=0,active=core.active and core.active.id or nil,updating=core.updating}
  for _,s in pairs(core.scenes) do
    out.scenes=out.scenes+1
    for _,o in pairs(s.objects) do
      out.objects=out.objects+1;out.components=out.components+#o.componentOrder
    end
  end
  return out
end
function D.object(scene,id)
  local o=assert(scene.objects[id],"unknown object")
  local t=o.components.transform
  local out={id=o.id,parent=o.parent,enabled=o.enabled,transform={},components={}}
  for _,k in ipairs({"x","y","rotation","scaleX","scaleY"}) do out.transform[k]=t[k] end
  for i,k in ipairs(o.componentOrder) do out.components[i]=k end
  return out
end
return D
