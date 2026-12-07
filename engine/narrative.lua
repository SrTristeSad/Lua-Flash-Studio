-- Declarative, data-only story graph. Lua 5.1/5.4 compatible.
local Narrative={}
Narrative.__index=Narrative
local MAX_HISTORY=200
local function scalar(v)
  return type(v)=="string" or type(v)=="boolean" or
    (type(v)=="number" and v==v and math.abs(v)<math.huge)
end
local function copyVars(vars)
  assert(type(vars)=="table","invalid variables")
  local copy={}
  for k,v in pairs(vars) do
    assert(type(k)=="string" and k~="" and scalar(v),"invalid variable")
    copy[k]=v
  end
  return copy
end
local function target(nodes,id)
  assert(type(id)=="string" and type(nodes[id])=="table","unknown narrative target")
end
local operators={eq=true,ne=true,lt=true,le=true,gt=true,ge=true}
local function validateCondition(c)
  assert(type(c)=="table" and type(c.var)=="string" and c.var~="" and operators[c.op] and scalar(c.value),"invalid condition")
  if c.op~="eq" and c.op~="ne" then assert(type(c.value)=="number","ordered comparisons require numbers") end
end
local function evaluate(c,vars)
  if not c then return true end
  local a,b=vars[c.var],c.value
  if c.op=="eq" then return a==b end
  if c.op=="ne" then return a~=b end
  if type(a)~="number" then return false end
  if c.op=="lt" then return a<b end
  if c.op=="le" then return a<=b end
  if c.op=="gt" then return a>b end
  return a>=b
end
local function apply(vars,changes)
  for k,v in pairs(changes or {}) do vars[k]=v end
end
function Narrative.new(nodes,start,variables)
  assert(type(nodes)=="table")
  target(nodes,start)
  for id,n in pairs(nodes) do
    assert(type(id)=="string" and id~="" and type(n)=="table")
    if n.kind=="say" then
      assert(type(n.text)=="string" and (n.speaker==nil or type(n.speaker)=="string"))
      target(nodes,n.next)
    elseif n.kind=="choice" then
      assert(type(n.options)=="table" and #n.options>0)
      for _,o in ipairs(n.options) do
        assert(type(o.text)=="string")
        target(nodes,o.next)
        if o.when then validateCondition(o.when) end
        if o.set then copyVars(o.set) end
      end
      if n.fallback then target(nodes,n.fallback) end
    elseif n.kind=="branch" then
      validateCondition(n.when);target(nodes,n.yes);target(nodes,n.no)
    elseif n.kind=="set" then
      copyVars(n.values);target(nodes,n.next)
    elseif n.kind=="minigame" then
      assert(type(n.scene)=="string" and n.scene~="")
      assert(type(n.resultVar)=="string" and n.resultVar~="")
      target(nodes,n.next)
    elseif n.kind~="end" then error("unsupported narrative node: "..tostring(n.kind)) end
  end
  return setmetatable({nodes=nodes,current=start,variables=copyVars(variables or {}),history={},revision=0},Narrative)
end
function Narrative:node() return self.nodes[self.current] end
function Narrative:options()
  local n=self:node()
  local out={}
  if n.kind=="choice" then
    for i,o in ipairs(n.options) do
      if evaluate(o.when,self.variables) then out[#out+1]={index=i,text=o.text} end
    end
  end
  return out
end
function Narrative:_move(nextId,choice)
  self.history[#self.history+1]={id=self.current,choice=choice}
  if #self.history>MAX_HISTORY then table.remove(self.history,1) end
  self.current=nextId
  self.revision=self.revision+1
end
function Narrative:advance()
  local n=self:node()
  if n.kind=="say" then self:_move(n.next)
  elseif n.kind=="branch" then self:_move(evaluate(n.when,self.variables) and n.yes or n.no)
  elseif n.kind=="set" then apply(self.variables,n.values);self:_move(n.next)
  elseif n.kind=="choice" and #self:options()==0 and n.fallback then self:_move(n.fallback)
  else return false end
  return true
end
function Narrative:choose(index)
  local n=self:node()
  if n.kind~="choice" then return false end
  local o=n.options[index]
  if not o or not evaluate(o.when,self.variables) then return false end
  apply(self.variables,o.set)
  self:_move(o.next,index)
  return true
end
function Narrative:finishMinigame(result)
  local n=self:node()
  if n.kind~="minigame" or not scalar(result) then return false end
  self.variables[n.resultVar]=result
  self:_move(n.next)
  return true
end
function Narrative:snapshot()
  local h={}
  for i,v in ipairs(self.history) do h[i]={id=v.id,choice=v.choice} end
  return {current=self.current,variables=copyVars(self.variables),history=h}
end
function Narrative:restore(snapshot)
  assert(type(snapshot)=="table")
  target(self.nodes,snapshot.current)
  local vars=copyVars(snapshot.variables)
  local history=snapshot.history or {}
  assert(type(history)=="table" and #history<=MAX_HISTORY,"invalid history")
  local h={}
  for i,v in ipairs(history) do
    assert(type(v)=="table")
    target(self.nodes,v.id)
    if v.choice~=nil then
      local n=self.nodes[v.id]
      assert(n.kind=="choice" and type(v.choice)=="number" and n.options[v.choice],"invalid saved choice")
    end
    h[i]={id=v.id,choice=v.choice}
  end
  self.current=snapshot.current;self.variables=vars;self.history=h
  self.revision=self.revision+1
  return true
end
return Narrative
