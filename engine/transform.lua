-- Affine 2D matrices: x'=a*x+c*y+tx, y'=b*x+d*y+ty.
local T={}
function T.localMatrix(p)
  local r=p.rotation or 0
  local c,s=math.cos(r),math.sin(r)
  local sx,sy=p.scaleX or 1,p.scaleY or 1
  return {a=c*sx,b=s*sx,c=-s*sy,d=c*sy,tx=p.x or 0,ty=p.y or 0}
end
function T.compose(p,q)
  return {a=p.a*q.a+p.c*q.b,b=p.b*q.a+p.d*q.b,
    c=p.a*q.c+p.c*q.d,d=p.b*q.c+p.d*q.d,
    tx=p.a*q.tx+p.c*q.ty+p.tx,ty=p.b*q.tx+p.d*q.ty+p.ty}
end
function T.chain(scene,object)
  local chain,seen={},{}
  while object do
    assert(not seen[object],"cyclic hierarchy")
    seen[object]=true
    chain[#chain+1]=object.components.transform
    object=object.parent and assert(scene.objects[object.parent],"missing parent") or nil
  end
  return chain
end
function T.world(scene,object)
  local chain=T.chain(scene,object)
  local m=T.localMatrix({})
  for i=#chain,1,-1 do m=T.compose(m,T.localMatrix(chain[i])) end
  return m
end
function T.point(m,x,y) return m.a*x+m.c*y+m.tx,m.b*x+m.d*y+m.ty end
function T.inverse(m,x,y)
  local det=m.a*m.d-m.b*m.c
  if math.abs(det)<1e-12 then return nil end
  x,y=x-m.tx,y-m.ty
  return (m.d*x-m.c*y)/det,(-m.b*x+m.a*y)/det
end
return T
