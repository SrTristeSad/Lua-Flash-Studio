-- Bounded, deterministic data-only codec; no Lua evaluation.
local Data={}
local LIMIT=2*1024*1024
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function key(k)
  return type(k)=="string" or (finite(k) and k%1==0 and k>=1 and k<=1000000)
end
function Data.encode(root)
  local chunks,seen,bytes,count={}, {},0,0
  local function put(s)
    bytes=bytes+#s;assert(bytes<=LIMIT,"data too large")
    chunks[#chunks+1]=s
  end
  local function write(v,depth)
    count=count+1;assert(count<=50000 and depth<=32,"data complexity limit")
    local t=type(v)
    if t=="string" or t=="number" then
      assert(t=="string" or finite(v),"invalid number")
      local s=t=="string" and v or string.format("%.17g",v)
      put((t=="string" and "s" or "n")..#s..":"..s)
    elseif t=="boolean" then put(v and "t" or "f")
    elseif t=="table" then
      assert(not seen[v] and getmetatable(v)==nil,"cyclic or non-plain data")
      seen[v]=true
      local keys={}
      for k in pairs(v) do assert(key(k),"invalid key");keys[#keys+1]=k;assert(#keys<=25000,"too many keys") end
      table.sort(keys,function(a,b)
        if type(a)~=type(b) then return type(a)<type(b) end
        return a<b
      end)
      put("m"..#keys..":")
      for _,k in ipairs(keys) do write(k,depth+1);write(v[k],depth+1) end
      seen[v]=nil
    else error("unsupported data value") end
  end
  write(root,0)
  return table.concat(chunks)
end
function Data.decode(raw)
  assert(type(raw)=="string" and #raw<=LIMIT,"invalid data size")
  local p,count=1,0
  local function length(max)
    local start=p
    while p<=#raw and raw:byte(p)>=48 and raw:byte(p)<=57 do
      p=p+1;assert(p-start<=7,"invalid length")
    end
    assert(p>start and raw:sub(p,p)==":","invalid length")
    local n=tonumber(raw:sub(start,p-1));p=p+1
    assert(n and n<=max,"length limit")
    return n
  end
  local function read(depth)
    count=count+1;assert(count<=50000 and depth<=32,"data complexity limit")
    local tag=raw:sub(p,p);p=p+1
    if tag=="t" then return true elseif tag=="f" then return false end
    if tag=="s" or tag=="n" then
      local n=length(LIMIT);assert(p+n-1<=#raw,"truncated data")
      local s=raw:sub(p,p+n-1);p=p+n
      if tag=="s" then return s end
      local v=tonumber(s);assert(finite(v),"invalid number");return v
    elseif tag=="m" then
      local n=length(25000);local t={}
      for _=1,n do
        local k=read(depth+1)
        assert(key(k) and t[k]==nil,"invalid or duplicate key")
        t[k]=read(depth+1)
      end
      return t
    end
    error("unknown data tag")
  end
  local v=read(0);assert(p==#raw+1,"trailing data")
  return v
end
return Data
