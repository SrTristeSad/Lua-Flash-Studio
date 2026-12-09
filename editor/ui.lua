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
-- Original geometric line icons, rendered at any size without textures.
local icons={
  plus={{4,12,20,12},{12,4,12,20}},
  back={{14,5,7,12,14,19},{7,12,21,12}},
  forward={{9,5,16,12,9,19}},
  save={{4,3,17,3,21,7,21,21,3,21,3,3,4,3},{7,3,7,10,17,10,17,3},{7,21,7,15,17,15,17,21}},
  play={{7,4,20,12,7,20,7,4}},
  folder={{3,6,10,6,13,9,21,9,21,20,3,20,3,6}},
  scene={{5,3,16,3,20,7,20,21,5,21,5,3},{15,3,15,8,20,8},{8,12,17,12},{8,16,17,16}},
  image={{3,4,21,4,21,20,3,20,3,4},{3,17,9,10,14,15,17,12,21,17}},
  person={{8,4,16,4,18,8,16,12,8,12,6,8,8,4},{4,21,4,18,8,15,16,15,20,18,20,21}},
  chat={{3,4,21,4,21,17,11,17,6,21,6,17,3,17,3,4},{7,9,17,9},{7,13,14,13}},
  routes={{12,3,12,10,5,17,5,21},{12,10,19,17,19,21}},
  audio={{9,18,9,5,20,3,20,16},{9,18,5,18,3,20,5,22,9,20,9,18},{20,16,16,16,14,18,16,20,20,18,20,16}},
  menu={{4,6,20,6},{4,12,20,12},{4,18,20,18}},
  up={{5,15,12,8,19,15}},down={{5,9,12,16,19,9}}
}
function UI.icon(g,name,x,y,size,color)
  local paths=icons[name];if not paths then return false end
  g.push("all");g.translate(x,y);g.scale(size/24,size/24)
  g.setColor(C[color or "text"]);g.setLineWidth(1.6);g.setLineJoin("bevel")
  for _,path in ipairs(paths) do g.line(path) end
  g.pop();return true
end
function UI.button(g,font,r,label,active,mx,my,variant,icon)
  if r.w<=0 or r.h<=0 then return end
  local hover=UI.contains(r,mx,my)
  local fill=active and "primary" or hover and "hover" or "button"
  if variant=="quiet" and not active and not hover then fill="bar" end
  UI.fill(g,r,fill,5)
  if variant~="quiet" then UI.border(g,r,active and "accent" or "border",5) end
  g.push("all");local clip=inset(r,3)
  g.intersectScissor(clip.x,clip.y,math.max(1,clip.w),math.max(1,clip.h))
  local textY=r.y+math.max(2,(r.h-font:getHeight())/2)
  local iconSize=math.min(16,r.h-8)
  if icon and icons[icon] and iconSize>0 then
    local textWidth=math.min(font:getWidth(label),math.max(0,clip.w-iconSize-5))
    local total=iconSize+(label~="" and 5+textWidth or 0)
    local x=r.x+math.max(3,(r.w-total)/2)
    UI.icon(g,icon,x,r.y+(r.h-iconSize)/2,iconSize,"text")
    if label~="" then
      g.setColor(C.text);g.printf(label,x+iconSize+5,textY,math.max(1,r.x+r.w-x-iconSize-8),"left")
    end
  else
    g.setColor(C.text);g.printf(label,clip.x,textY,math.max(1,clip.w),"center")
  end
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
