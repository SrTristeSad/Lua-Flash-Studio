-- Deterministic bounded A* on a finite orthogonal grid, four directions.
local Nav={}
function Nav.find(w,h,blocked,sx,sy,gx,gy,maxVisits,options)
  assert(type(w)=="number" and type(h)=="number" and w%1==0 and h%1==0 and w>=1 and h>=1 and w*h<=262144)
  local function valid(x,y) return type(x)=="number" and type(y)=="number" and x%1==0 and y%1==0 and x>=1 and x<=w and y>=1 and y<=h end
  assert(type(blocked)=="function" and valid(sx,sy) and valid(gx,gy))
  if blocked(sx,sy) or blocked(gx,gy) then return nil,"blocked" end
  options=options or {}
  assert(options.cost==nil or type(options.cost)=="function","invalid cost callback")
  maxVisits=maxVisits or w*h
  assert(type(maxVisits)=="number" and maxVisits>=1 and maxVisits<=262144 and maxVisits%1==0)
  local function id(x,y) return (y-1)*w+x end
  local function xy(i) return (i-1)%w+1,math.floor((i-1)/w)+1 end
  local diagonal=options.diagonal==true
  local root2=math.sqrt(2)
  local function heuristic(x,y)
    local dx,dy=math.abs(x-gx),math.abs(y-gy)
    return diagonal and math.max(dx,dy)+(root2-1)*math.min(dx,dy) or dx+dy
  end
  local start,goal=id(sx,sy),id(gx,gy)
  local heap={}
  local function less(a,b) return a.f<b.f or (a.f==b.f and (a.h<b.h or (a.h==b.h and a.id<b.id))) end
  local function push(v)
    local i=#heap+1
    while i>1 do local p=math.floor(i/2);if not less(v,heap[p]) then break end;heap[i]=heap[p];i=p end
    heap[i]=v
  end
  local function pop()
    local root=heap[1];local v=table.remove(heap)
    if #heap>0 then
      local i=1
      while i*2<=#heap do
        local j=i*2;if j<#heap and less(heap[j+1],heap[j]) then j=j+1 end
        if not less(heap[j],v) then break end
        heap[i]=heap[j];i=j
      end
      heap[i]=v
    end
    return root
  end
  local costs,parents,closed={[start]=0},{},{}
  local hh=heuristic(sx,sy);push({id=start,f=hh,h=hh,g=0})
  local visits=0
  local dirs={{1,0},{0,1},{-1,0},{0,-1}}
  if diagonal then for _,d in ipairs({{1,1},{-1,1},{-1,-1},{1,-1}}) do dirs[#dirs+1]=d end end
  while #heap>0 do
    local node=pop()
    if not closed[node.id] and costs[node.id]==node.g then
      if visits>=maxVisits then return nil,"budget" end
      visits=visits+1;closed[node.id]=true
      if node.id==goal then
        local reverse={};local i=goal
        while i do local x,y=xy(i);reverse[#reverse+1]={x=x,y=y};i=parents[i] end
        local path={};for j=#reverse,1,-1 do path[#path+1]=reverse[j] end
        return path
      end
      local x,y=xy(node.id)
      for _,d in ipairs(dirs) do
        local nx,ny=x+d[1],y+d[2]
        local diag=d[1]~=0 and d[2]~=0
        if valid(nx,ny) and not blocked(nx,ny) and (not diag or (not blocked(nx,y) and not blocked(x,ny))) then
          local weight=1
          if options.cost then weight=options.cost(nx,ny) end
          assert(type(weight)=="number" and weight>=1 and weight<=1e6,"invalid terrain cost")
          local i=id(nx,ny);local g=node.g+weight*(diag and root2 or 1)
          if not closed[i] and (not costs[i] or g<costs[i]) then
            costs[i]=g;parents[i]=node.id
            local h=heuristic(nx,ny);push({id=i,g=g,h=h,f=g+h})
          end
        end
      end
    end
  end
  return nil,"unreachable"
end
function Nav.tilemap(map,layer,sx,sy,gx,gy,maxVisits,options)
  return Nav.find(map.width,map.height,function(x,y) return map:get(layer,x,y)~=0 end,sx,sy,gx,gy,maxVisits,options)
end
return Nav
