-- Deterministic layered graph; cycles and disconnected nodes are legal.
local Story=require("editor.story_commands")
local G={}
function G.build(d)
  local s=assert(d.story);local nodes,edges,byId,depth,rows={},{},{},{},{}
  local queue={s.start};depth[s.start]=0
  local head=1;local maxDepth=0
  while head<=#queue do
    local id=queue[head];head=head+1
    for _,link in ipairs(Story.storyLinks(d,id)) do
      if not depth[link.target] then
        depth[link.target]=depth[id]+1
        maxDepth=math.max(maxDepth,depth[link.target]);queue[#queue+1]=link.target
      end
    end
  end
  local missing={}
  for id in pairs(s.nodes) do if depth[id]==nil then missing[#missing+1]=id end end
  table.sort(missing)
  for _,id in ipairs(missing) do depth[id]=maxDepth+1;queue[#queue+1]=id end
  local width,height=0,0
  for _,id in ipairs(queue) do
    local col=depth[id];local row=rows[col] or 0;rows[col]=row+1
    local n={id=id,kind=s.nodes[id].kind,x=12+col*188,y=12+row*92,w=152,h=65,unreachable=col>maxDepth}
    byId[id]=n;nodes[#nodes+1]=n
    width=math.max(width,n.x+n.w+12);height=math.max(height,n.y+n.h+12)
    for _,link in ipairs(Story.storyLinks(d,id)) do edges[#edges+1]={source=id,target=link.target,label=link.label} end
  end
  return {nodes=nodes,edges=edges,byId=byId,width=width,height=height}
end
function G.pan(g,r,x,y)
  return math.max(0,math.min(math.max(0,g.width-r.w),x)),math.max(0,math.min(math.max(0,g.height-r.h),y))
end
function G.focus(g,r,id)
  local n=assert(g.byId[id])
  return G.pan(g,r,n.x+n.w/2-r.w/2,n.y+n.h/2-r.h/2)
end
return G
