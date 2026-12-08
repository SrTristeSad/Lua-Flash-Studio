-- Declarative, data-only story graph. Lua 5.1/5.4 compatible.
local Text=require("engine.text")
local Narrative={}
Narrative.__index=Narrative
local MAX_HISTORY=200
local MAX_CALLS=32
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
local function validateScope(scope)
  assert(scope==nil or scope=="global" or scope=="local","invalid variable scope")
end
local function validateCondition(c)
  assert(type(c)=="table" and type(c.var)=="string" and c.var~="" and operators[c.op] and scalar(c.value),"invalid condition")
  validateScope(c.scope)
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
      Text.validate(n.text);if n.speaker then Text.validate(n.speaker) end
      target(nodes,n.next)
    elseif n.kind=="choice" then
      assert(type(n.options)=="table" and #n.options>0)
      for _,o in ipairs(n.options) do
        Text.validate(o.text)
        target(nodes,o.next)
        if o.when then validateCondition(o.when) end
        if o.set then copyVars(o.set) end
        validateScope(o.scope)
      end
      if n.fallback then target(nodes,n.fallback) end
    elseif n.kind=="branch" then
      validateCondition(n.when);target(nodes,n.yes);target(nodes,n.no)
    elseif n.kind=="set" then
      copyVars(n.values);validateScope(n.scope);target(nodes,n.next)
    elseif n.kind=="chapter" then
      copyVars(n.locals or {});target(nodes,n.next)
    elseif n.kind=="call" then
      copyVars(n.locals or {});target(nodes,n.target);target(nodes,n.next)
    elseif n.kind=="return" then
      -- The return destination is determined by the active call frame.
    elseif n.kind=="minigame" then
      assert(type(n.scene)=="string" and n.scene~="")
      assert(n.discardResult==nil or type(n.discardResult)=="boolean","invalid discard result flag")
      if n.discardResult then assert(n.resultVar==nil and n.resultScope==nil,"discarded result has no destination")
      else assert(type(n.resultVar)=="string" and n.resultVar~="") end
      validateScope(n.resultScope);target(nodes,n.next)
    elseif n.kind~="end" then error("unsupported narrative node: "..tostring(n.kind)) end
  end
  return setmetatable({nodes=nodes,current=start,variables=copyVars(variables or {}),history={},revision=0,locals={},chapter=nil,calls={}},Narrative)
end
function Narrative:node() return self.nodes[self.current] end
-- Legacy variable access remains global unless an explicit scope is requested.
function Narrative:_scope(scope)
  validateScope(scope)
  return scope=="local" and self.locals or self.variables
end
function Narrative:getVariable(name,scope)
  return self:_scope(scope)[name]
end
function Narrative:options()
  local n=self:node()
  local out={}
  if n.kind=="choice" then
    for i,o in ipairs(n.options) do
      if evaluate(o.when,self:_scope(o.when and o.when.scope)) then out[#out+1]={index=i,text=o.text} end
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
  elseif n.kind=="branch" then self:_move(evaluate(n.when,self:_scope(n.when.scope)) and n.yes or n.no)
  elseif n.kind=="set" then apply(self:_scope(n.scope),n.values);self:_move(n.next)
  elseif n.kind=="chapter" then
    self.chapter=self.current;self.locals=copyVars(n.locals or {});self:_move(n.next)
  elseif n.kind=="call" then
    if #self.calls>=MAX_CALLS then return false,"call depth limit" end
    self.calls[#self.calls+1]={call=self.current,chapter=self.chapter,locals=self.locals}
    self.locals=copyVars(n.locals or {});self:_move(n.target)
  elseif n.kind=="return" then
    local frame=self.calls[#self.calls]
    if not frame then return false,"return without call" end
    self.calls[#self.calls]=nil
    self.chapter=frame.chapter;self.locals=frame.locals
    self:_move(self.nodes[frame.call].next)
  elseif n.kind=="choice" and #self:options()==0 and n.fallback then self:_move(n.fallback)
  else return false end
  return true
end
function Narrative:choose(index)
  local n=self:node()
  if n.kind~="choice" then return false end
  local o=n.options[index]
  if not o or not evaluate(o.when,self:_scope(o.when and o.when.scope)) then return false end
  apply(self:_scope(o.scope),o.set)
  self:_move(o.next,index)
  return true
end
function Narrative:finishMinigame(result)
  local n=self:node()
  if n.kind~="minigame" or not scalar(result) then return false end
  if not n.discardResult then self:_scope(n.resultScope)[n.resultVar]=result end
  self:_move(n.next)
  return true
end
function Narrative:snapshot()
  local h={}
  for i,v in ipairs(self.history) do h[i]={id=v.id,choice=v.choice} end
  local out={current=self.current,variables=copyVars(self.variables),history=h}
  if self.chapter or next(self.locals) or #self.calls>0 then
    out.chapter=self.chapter;out.locals=copyVars(self.locals);out.calls={}
    for i,f in ipairs(self.calls) do
      out.calls[i]={call=f.call,chapter=f.chapter,locals=copyVars(f.locals)}
    end
  end
  return out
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
  local function checkedChapter(id)
    if id~=nil then target(self.nodes,id);assert(self.nodes[id].kind=="chapter","invalid saved chapter") end
    return id
  end
  local chapter=checkedChapter(snapshot.chapter)
  local locals=copyVars(snapshot.locals or {})
  local calls={}
  local frames=snapshot.calls or {}
  assert(type(frames)=="table" and #frames<=MAX_CALLS,"invalid call stack")
  for k in pairs(frames) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#frames,"invalid call index") end
  for i=1,#frames do
    local f=frames[i];assert(type(f)=="table","invalid call frame")
    target(self.nodes,f.call);assert(self.nodes[f.call].kind=="call","invalid saved call")
    calls[i]={call=f.call,chapter=checkedChapter(f.chapter),locals=copyVars(f.locals)}
  end
  self.current=snapshot.current;self.variables=vars;self.history=h
  self.chapter=chapter;self.locals=locals;self.calls=calls
  self.revision=self.revision+1
  return true
end
return Narrative
