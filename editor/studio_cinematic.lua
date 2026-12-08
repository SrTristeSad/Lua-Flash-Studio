-- Timeline dock. Changes are validated document transactions; preview is non-mutating.
local T=require("engine.cinematic_timeline")
local M={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local props={{"x","Posição X"},{"y","Posição Y"},{"rotation","Rotação (rad)"},{"scaleX","Escala X"},{"scaleY","Escala Y"}}
function M.install(Shell)
  function Shell:_cinematicState()
    local doc=self.c:document();local d=self.c:definition();local name=self.c.sceneId
    local c=d and d.cinematics and d.cinematics[name]
    if not c then return end
    local t=self.cinematicEditor
    if not t or t.doc~=doc or t.name~=name then
      t={doc=doc,name=name,time=0,playing=false,property="x"};self.cinematicEditor=t
    end
    t.time=math.min(t.time,c.duration)
    return t,c
  end
  function Shell:_cinematicPose()
    if not self.cinematicDock then return end
    local t,c=self:_cinematicState()
    if t then return T.sample(c,t.time) end
  end
  function Shell:_cinematicUpdate(dt)
    if not self.cinematicDock or not self:_is2D() or self.screen~="editor" then return end
    local t,c=self:_cinematicState()
    if t and t.playing then
      t.time=math.min(c.duration,t.time+dt)
      if t.time>=c.duration then t.playing=false end
    end
  end
  function Shell:_cinematicKey()
    local t,c=self:_cinematicState();local o=self.c:selectedObject()
    if not t or not o then self.c.status="Selecione um nó na árvore.";return end
    t.playing=false
    local id=o.id;local property=t.property;local time=t.time
    local pose=T.sample(c,time)[id] or {}
    local value=pose[property] or (o.transform or {})[property] or T.defaults[property]
    self:_prompt("Keyframe "..property.." em "..string.format("%.2fs",time),value,function(v)
      self.c:command("setCinematicKey",t.name,id,property,time,assert(tonumber(v),"valor inválido"))
    end)
  end
  function Shell:_cinematicDockView(r)
    local t,c=self:_cinematicState();if not t then return end
    local o=self.c:selectedObject();local g=self.g
    self:_fill(r,"panel")
    local compact=r.w<550
    local buttons={
      {t.playing and "Pausar" or "Play",function()if t.time>=c.duration then t.time=0 end;t.playing=not t.playing end},
      {"Parar",function()t.playing=false;t.time=0 end},
      {(compact and "" or "Tempo: ")..string.format("%.2fs",t.time),function()t.playing=false;self:_prompt("Tempo (segundos)",t.time,function(v)t.time=math.max(0,math.min(c.duration,assert(tonumber(v))))end)end},
      {(compact and "D: " or "Duração: ")..c.duration.."s",function()t.playing=false;self:_prompt("Duração (segundos)",c.duration,function(v)self.c:command("setCinematicDuration",t.name,assert(tonumber(v)))end)end},
      {compact and "+ Chave" or "+ Keyframe",function()self:_cinematicKey()end},
      {compact and "- Chave" or "Remover key",function()if o then t.playing=false;self.c:command("removeCinematicKey",t.name,o.id,t.property,t.time)end end}
    }
    local bw=(r.w-14)/#buttons
    for i,b in ipairs(buttons) do self:_button(rect(r.x+5+(i-1)*bw,r.y+4,bw-3,24),b[1],b[2]) end
    local label=math.min(150,r.w*.28);local x=r.x+label;local width=math.max(1,r.w-label-8)
    self:_text(o and o.id or "Selecione um nó",r.x+6,r.y+33,"accent")
    local top=r.y+33
    local segments=math.max(1,math.min(100,math.floor(width/8)))
    for i=0,segments do
      local time=c.duration*i/segments
      local rr=rect(x+width*i/segments-width/segments/2,top,width/segments,18)
      self.hits[#self.hits+1]={r=rr,fn=function()t.playing=false;t.time=math.floor(time*100+.5)/100;t.time=math.min(t.time,c.duration)end}
    end
    for i=0,5 do
      local px=x+width*i/5
      g.setColor(.40,.42,.48);g.line(px,top+17,px,r.y+r.h-4)
      self:_text(string.format("%.1f",c.duration*i/5),math.min(px,r.x+r.w-26),top,"muted")
    end
    local rowH=math.max(12,math.floor((r.h-54)/5))
    for i,p in ipairs(props) do local property=p[1];local yy=top+19+(i-1)*rowH
      local rr=rect(r.x+4,yy,label-8,rowH-1)
      self:_fill(rr,t.property==property and "selected" or "bar")
      self:_text(p[2],rr.x+3,rr.y,"text")
      self.hits[#self.hits+1]={r=rr,fn=function()t.property=property end}
      local keys=o and c.tracks and c.tracks[o.id] and c.tracks[o.id][property] or {}
      for _,k in ipairs(keys) do
        local px=x+width*k.time/c.duration
        g.setColor(.83,.72,1,1);g.polygon("fill",px,yy+1,px+4,yy+rowH/2,px,yy+rowH-1,px-4,yy+rowH/2)
        local keyTime=k.time
        self.hits[#self.hits+1]={r=rect(px-5,yy,10,rowH),fn=function()t.playing=false;t.time=keyTime;t.property=property end}
      end
    end
    local px=x+width*t.time/c.duration
    g.setColor(.95,.45,.48);g.line(px,top+16,px,r.y+r.h-3)
  end
end
return M
