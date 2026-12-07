-- Data-driven narrative: no evaluation of arbitrary Lua from project files.
local Narrative={}
Narrative.__index=Narrative
local function validTarget(nodes,id)
  assert(type(id)=="string" and nodes[id],"unknown narrative target")
end
function Narrative.new(nodes,start,variables)
  assert(type(nodes)=="table")
  validTarget(nodes,start)
  for id,node in pairs(nodes) do
    assert(type(id)=="string" and type(node)=="table")
    if node.kind=="say" then
      assert(type(node.text)=="string")
      validTarget(nodes,node.next)
    elseif node.kind=="choice" then
      assert(type(node.options)=="table" and #node.options>0)
      for _,option in ipairs(node.options) do
        assert(type(option.text)=="string")
        validTarget(nodes,option.next)
        if option.set then
          for k,v in pairs(option.set) do
            assert(type(k)=="string" and (type(v)=="string" or type(v)=="boolean" or (type(v)=="number" and v==v and math.abs(v)<math.huge)))
          end
        end
      end
    elseif node.kind~="end" then error("unsupported narrative node: "..tostring(node.kind)) end
  end
  local vars={}
  for k,v in pairs(variables or {}) do vars[k]=v end
  return setmetatable({nodes=nodes,current=start,variables=vars},Narrative)
end
function Narrative:node() return self.nodes[self.current] end
function Narrative:advance()
  local node=self:node()
  if node.kind~="say" then return false end
  self.current=node.next
  return true
end
function Narrative:choose(index)
  local node=self:node()
  if node.kind~="choice" then return false end
  local option=node.options[index]
  if not option then return false end
  for k,v in pairs(option.set or {}) do self.variables[k]=v end
  self.current=option.next
  return true
end
function Narrative:snapshot()
  local vars={}
  for k,v in pairs(self.variables) do vars[k]=v end
  return {current=self.current,variables=vars}
end
return Narrative
