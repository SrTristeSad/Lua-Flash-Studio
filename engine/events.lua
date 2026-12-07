local Bus = {}
Bus.__index = Bus
function Bus.new()
  return setmetatable({listeners = {}, nextId = 0}, Bus)
end
function Bus:on(name, fn)
  assert(type(name) == "string" and type(fn) == "function")
  self.nextId = self.nextId + 1
  local entry = {id = self.nextId, fn = fn, active = true}
  local list = self.listeners[name] or {}
  self.listeners[name] = list
  list[#list+1] = entry
  return function()
    if not entry.active then return end
    entry.active = false
    for i,v in ipairs(list) do
      if v == entry then table.remove(list,i); break end
    end
  end
end
function Bus:emit(name, ...)
  local snapshot = {}
  for i,v in ipairs(self.listeners[name] or {}) do snapshot[i] = v end
  for _,v in ipairs(snapshot) do if v.active then v.fn(...) end end
end
return Bus
