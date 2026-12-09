-- Reusable editor-only visual primitives. No runtime or external dependency.
local UI={}
UI.colors={
  bg={.10,.12,.15}, panel={.15,.17,.20}, bar={.12,.14,.17},
  button={.20,.23,.27}, selected={.19,.35,.52}, text={.93,.95,.97},
  muted={.65,.70,.76}, accent={.48,.74,.99}, stage={.09,.11,.14},
  border={.28,.32,.38}, hover={.25,.29,.34}, primary={.22,.42,.64},
  input={.10,.12,.15}
}
local C=UI.colors
local function inset(r,n)return {x=r.x+n,y=r.y+n,w=math.max(0,r.w-2*n),h=math.max(0,r.h-2*n)}end
function UI.fill(g,r,color,radius)
  g.setColor(C[color]);g.rectangle("fill",r.x,r.y,r.w,r.h,radius or 0,radius or 0)
end
function UI.border(g,r,color,radius)
  g.setColor(C[color or "border"]);g.rectangle("line",r.x+.5,r.y+.5,math.max(0,r.w-1),math.max(0,r.h-1),radius or 0,radius or 0)
end
function UI.text(g,t,x,y,color)
  g.setColor(C[color or "text"]);g.print(tostring(t),x,y)
end
function UI.contains(r,x,y)
  return x and y and x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h
end
function UI.button(g,font,r,label,active,mx,my,variant)
  if r.w<=0 or r.h<=0 then return end
  local hover=UI.contains(r,mx,my)
  local fill=active and "primary" or hover and "hover" or "button"
  if variant=="quiet" and not active and not hover then fill="bar" end
  UI.fill(g,r,fill,5)
  if variant~="quiet" then UI.border(g,r,active and "accent" or "border",5) end
  g.push("all");local clip=inset(r,3)
  g.intersectScissor(clip.x,clip.y,math.max(1,clip.w),math.max(1,clip.h))
  g.setColor(C.text)
  g.printf(label,clip.x,r.y+math.max(2,(r.h-font:getHeight())/2),math.max(1,clip.w),"center")
  g.pop()
end
function UI.row(g,r,mx,my)
  UI.fill(g,r,UI.contains(r,mx,my) and "hover" or "panel",5)
  UI.border(g,r,"border",5)
end
function UI.field(g,r,focused)
  UI.fill(g,r,"input",4);UI.border(g,r,focused and "accent" or "border",4)
end
function UI.modal(g,r)
  UI.fill(g,r,"panel",8);UI.border(g,r,"border",8)
end
function UI.scrollbar(g,r,offset,maxOffset)
  if maxOffset<=0 then return end
  UI.fill(g,r,"bar",3)
  local h=math.max(20,r.h/(maxOffset+1))
  local y=r.y+(r.h-h)*math.max(0,math.min(1,offset/maxOffset))
  UI.fill(g,{x=r.x,y=y,w=r.w,h=h},"muted",3)
end
return UI
