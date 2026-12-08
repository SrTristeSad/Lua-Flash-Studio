-- Bounded data-driven rules for independent 2D scenes. No eval or file access.
local Data=require("engine.game_data")
local Logic={}
Logic.__index=Logic
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function scalar(v) return type(v)=="boolean" or type(v)=="string" or finite(v) end
local function name(v)
  assert(type(v)=="string" and #v<=96 and v:match("^[A-Za-z0-9_.:%-]+$"),"invalid logic name")
  return v
end
local function fields(t,allowed)
  assert(type(t)=="table","invalid logic record")
  for k in pairs(t) do assert(allowed[k],"unknown logic field: "..tostring(k)) end
end
local function array(t,max)
  assert(type(t)=="table" and #t<=max,"invalid logic array")
  for k in pairs(t) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#t,"invalid logic index") end
  for i=1,#t do assert(t[i]~=nil,"sparse logic array") end
  return t
end
local function object(self,id)
  return assert(self.scene.objects[name(id)],"unknown logic object")
end
local operators={eq=true,ne=true,lt=true,le=true,gt=true,ge=true}
local function compare(a,b,op)
  if op=="eq" then return a==b elseif op=="ne" then return a~=b end
  if not finite(a) or not finite(b) then return false end
  if op=="lt" then return a<b elseif op=="le" then return a<=b elseif op=="gt" then return a>b end
  return a>=b
end
local function validateCondition(c)
  fields(c,{var=true,op=true,value=true})
  name(c.var);assert(operators[c.op] and scalar(c.value),"invalid condition")
  if c.op~="eq" and c.op~="ne" then assert(finite(c.value),"ordered condition needs number") end
end
local function assign(self,key,value)
  if self.variables[key]==nil then
    local n=0
    for _ in pairs(self.variables) do n=n+1 end
    assert(n<1024,"too many variables")
  end
  self.variables[key]=value
end
local actions={}
local function register(key,validate,run)
  actions[key]={validate=validate,run=run}
end
register("set",function(_,a)
  fields(a,{op=true,var=true,value=true});name(a.var);assert(scalar(a.value),"invalid value")
end,function(self,a) assign(self,a.var,a.value) end)
register("add",function(_,a)
  fields(a,{op=true,var=true,value=true});name(a.var);assert(finite(a.value),"invalid increment")
end,function(self,a)
  local v=self.variables[a.var]
  if v==nil then v=0 end
  assert(finite(v) and finite(v+a.value),"invalid sum")
  assign(self,a.var,v+a.value)
end)
register("emit",function(_,a)
  fields(a,{op=true,event=true});name(a.event)
end,function(self,a) self:emit(a.event) end)
register("enable",function(self,a)
  fields(a,{op=true,object=true,value=true});object(self,a.object);assert(type(a.value)=="boolean","invalid enabled flag")
end,function(self,a) object(self,a.object).enabled=a.value end)
register("transform",function(self,a)
  fields(a,{op=true,object=true,property=true,value=true});object(self,a.object)
  assert(({x=true,y=true,rotation=true,scaleX=true,scaleY=true})[a.property],"invalid transform property")
  assert(finite(a.value) and math.abs(a.value)<=1000000,"invalid transform value")
end,function(self,a)
  local physics=self.scene.physics
  assert(not physics or not physics.bodies[a.object],"physics owns this transform")
  object(self,a.object).components.transform[a.property]=a.value
end)
register("play",function(self,a)
  fields(a,{op=true,object=true,clip=true})
  local animation=assert(object(self,a.object).components.animation,"missing sprite animation")
  assert(animation.clips[name(a.clip)],"unknown animation clip")
end,function(self,a)
  local animation=assert(object(self,a.object).components.animation,"missing sprite animation")
  animation:play(a.clip)
end)
-- Requests are consumed by Player after the logic flush, never reentrantly.
register("call_story",function(_,a)
  fields(a,{op=true,target=true,storyVar=true,resultVar=true})
  name(a.target)
  assert((a.storyVar==nil)==(a.resultVar==nil),"story result mapping requires both variables")
  if a.storyVar then name(a.storyVar);name(a.resultVar) end
end,function(self,a)
  if not self.storyRequest then self.storyRequest={target=a.target,storyVar=a.storyVar,resultVar=a.resultVar} end
end)
function Logic:takeStoryRequest()
  local request=self.storyRequest;self.storyRequest=nil;return request
end
function Logic:setResult(key,value)
  name(key);assert(scalar(value),"invalid story result");assign(self,key,value)
end
function Logic.new(scene,definition,extensions)
  local d=Data.decode(Data.encode(definition))
  fields(d,{variables=true,rules=true})
  local self=setmetatable({scene=scene,variables={},rules={},queue={},running=false,actions={}},Logic)
  for k,v in pairs(actions) do self.actions[k]=v end
  -- Extensions are explicitly supplied by trusted Lua; not read from project files.
  for k,v in pairs(extensions or {}) do
    assert(not self.actions[name(k)] and type(v)=="table" and type(v.validate)=="function" and type(v.run)=="function","invalid logic extension")
    self.actions[k]={validate=v.validate,run=v.run}
  end
  local n=0
  for k,v in pairs(d.variables or {}) do
    name(k);assert(scalar(v),"invalid logic variable")
    n=n+1;assert(n<=1024,"too many variables");self.variables[k]=v
  end
  for _,r in ipairs(array(d.rules or {},256)) do
    fields(r,{event=true,when=true,actions=true});name(r.event)
    for _,c in ipairs(array(r.when or {},32)) do validateCondition(c) end
    for _,a in ipairs(array(r.actions,64)) do
      assert(type(a)=="table","invalid action")
      local handler=assert(self.actions[name(a.op)],"unknown action")
      handler.validate(self,a)
    end
    local list=self.rules[r.event] or {};self.rules[r.event]=list;list[#list+1]=r
  end
  return self
end
function Logic:emit(event)
  name(event);assert(#self.queue<256,"logic queue full")
  self.queue[#self.queue+1]=event
end
-- Non-reentrant drain. Bounded even for self-triggering rules.
-- Earlier actions remain applied if a later action fails; clear pending events.
function Logic:flush()
  assert(not self.running,"recursive logic flush")
  self.running=true
  local ok,err=pcall(function()
    local steps=0
    local function step()
      steps=steps+1;assert(steps<=4096,"logic step budget exceeded")
    end
    while #self.queue>0 do
      step()
      local event=table.remove(self.queue,1)
      for _,r in ipairs(self.rules[event] or {}) do
        step()
        local pass=true
        for _,c in ipairs(r.when or {}) do
          step()
          if not compare(self.variables[c.var],c.value,c.op) then pass=false;break end
        end
        if pass then
          for _,a in ipairs(r.actions) do
            step();self.actions[a.op].run(self,a)
          end
        end
      end
    end
  end)
  self.running=false
  if not ok then self.queue={};self.storyRequest=nil;error(err,0) end
end
return Logic
