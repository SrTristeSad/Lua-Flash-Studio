-- Pure view model for authored scene nodes. No new runtime classes.
local N={}
function N.kind(scene,o)
  if o.instance then return "SceneInstance" end
  local b=scene.config and scene.config.bodies and scene.config.bodies[o.id]
  if b then
    if b.sensor then return "Area2D" end
    if b.kind=="dynamic" then return "RigidBody2D" end
    if b.kind=="kinematic" then return "KinematicBody2D" end
    return "StaticBody2D"
  end
  if o.sprite then return o.sprite.animation and "AnimatedSprite2D" or "Sprite2D" end
  return "Node2D"
end
function N.build(scene,collapsed)
  local children,byId={},{};collapsed=collapsed or {}
  for _,o in ipairs(scene.objects) do
    byId[o.id]=o
    local p=o.parent or false;children[p]=children[p] or {};children[p][#children[p]+1]=o
  end
  local rows={}
  -- Iterative preorder avoids Lua stack overflow in deep authored hierarchies.
  local stack={}
  local function push(list,depth)
    for i=#(list or {}),1,-1 do stack[#stack+1]={o=list[i],depth=depth} end
  end
  push(children[false],0)
  while #stack>0 do
    local q=table.remove(stack);local o=q.o
    local has=children[o.id]~=nil
    rows[#rows+1]={id=o.id,depth=q.depth,kind=N.kind(scene,o),object=o,hasChildren=has,collapsed=collapsed[o.id]==true}
    if has and not collapsed[o.id] then push(children[o.id],q.depth+1) end
  end
  return rows,byId
end
function N.canParent(byId,id,parent)
  if not byId[id] then return false end
  while parent do
    if parent==id or not byId[parent] then return false end
    parent=byId[parent].parent
  end
  return true
end
return N
