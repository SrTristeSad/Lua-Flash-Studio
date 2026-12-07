-- Trusted Lua extensions only. Explicit installation, dependency order and cleanup.
local Extensions={}
Extensions.__index=Extensions
local function name(s)
  assert(type(s)=="string" and #s<=80 and s:match("^[A-Za-z0-9_.%-]+$"),"invalid extension ID");return s
end
local function cleanup(list)
  local first
  for i=#list,1,-1 do
    local ok,err=pcall(list[i])
    if not ok and first==nil then first=tostring(err) end
  end
  return first
end
function Extensions.new(context)
  return setmetatable({context=context or {},installed={},order={},busy=false},Extensions)
end
function Extensions:get(id)
  local e=assert(self.installed[name(id)],"extension is not installed")
  return e.api
end
function Extensions:install(def)
  assert(not self.busy,"extension lifecycle is busy")
  assert(type(def)=="table" and def.apiVersion==1 and type(def.install)=="function","invalid extension descriptor")
  local id=name(def.id)
  assert(not self.installed[id] and #self.order<128,"duplicate extension or limit reached")
  local deps={}
  local requires=def.requires or {}
  assert(type(requires)=="table" and #requires<=128,"invalid dependencies")
  for k in pairs(requires) do assert(type(k)=="number" and k%1==0 and k>=1 and k<=#requires,"invalid dependency index") end
  for i=1,#requires do
    local dep=name(requires[i])
    assert(self.installed[dep] and not deps[dep],"missing or duplicate dependency")
    deps[dep]=true
  end
  local finalizers={}
  local accepting=true
  local scope={context=self.context}
  function scope.defer(fn)
    assert(accepting and type(fn)=="function" and #finalizers<256,"invalid cleanup registration")
    finalizers[#finalizers+1]=fn
  end
  function scope.get(dep)
    assert(deps[dep],"undeclared dependency");return self:get(dep)
  end
  self.busy=true
  local ok,api=pcall(def.install,scope)
  accepting=false
  if not ok or type(api)~="table" then
    local failure=cleanup(finalizers);self.busy=false
    local message=ok and "extension must return API table" or tostring(api)
    if failure then message=message.."; cleanup: "..failure end
    error(message,0)
  end
  self.installed[id]={api=api,dependencies=deps,finalizers=finalizers}
  self.order[#self.order+1]=id;self.busy=false
  return api
end
function Extensions:remove(id)
  assert(not self.busy,"extension lifecycle is busy")
  local e=self.installed[name(id)]
  if not e then return false end
  for _,other in pairs(self.installed) do assert(not other.dependencies[id],"extension still required") end
  self.busy=true
  local err=cleanup(e.finalizers)
  self.installed[id]=nil
  for i,v in ipairs(self.order) do if v==id then table.remove(self.order,i);break end end
  self.busy=false
  if err then error(err,0) end
  return true
end
function Extensions:close()
  assert(not self.busy,"extension lifecycle is busy")
  local first
  while #self.order>0 do
    local ok,err=pcall(self.remove,self,self.order[#self.order])
    if not ok and first==nil then first=tostring(err) end
  end
  if first then error(first,0) end
end
return Extensions
