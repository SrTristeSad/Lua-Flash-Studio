-- Focused 2D workspace. Uses the existing scene commands, renderer and tools.
local M={}
local Tree=require("editor.node_tree")
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function sorted(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local modes={scene=true,object=true,map=true,event=true}
function M.install(Shell)
  function Shell:_is2D()return modes[self.tab]==true end
  function Shell:_isCinematic()
    local d=self.c:definition();return d and d.cinematics and d.cinematics[self.c.sceneId]~=nil or false
  end
  function Shell:_enter2D(mode)
    local d=self.c:definition()
    if not d or not d.scenes[self.c.sceneId] then self.c.status="Crie um jogo 2D na História.";return end
    if self:_isCinematic() and (mode=="map" or mode=="event") then self.c.status="Use uma cena de jogo 2D para mapas e eventos.";return end
    self:_setTab(mode)
    if mode~="object" then self.c:select("scene",self.c.sceneId) end
  end
  function Shell:_choose2DScene()
    local d=self.c:definition();local items={}
    local cinematic=self:_isCinematic()
    for _,id in ipairs(sorted(d.scenes)) do local key=id
      if (d.cinematics and d.cinematics[key]~=nil or false)==cinematic then
        items[#items+1]={title=key,sub=#d.scenes[key].objects.." nós",fn=function()
          self.c:select("scene",key);self:_setTab("object")
        end}
      end
    end
    self:_choose(cinematic and "Escolher cena de animação" or "Escolher jogo 2D",items,"Crie uma cena na História.")
  end
  function Shell:_add2DObject(asset,source,animation)
    local scene=self.c.sceneId;local d=self.c:definition();local s=d and d.scenes[scene]
    if not s then return false end
    local used={};for _,o in ipairs(s.objects) do used[o.id]=true end
    local prefix=asset or source or "objeto"
    prefix=prefix:sub(1,48);local id=prefix;local i=2
    while used[id] do id=prefix.."_"..i;i=i+1 end
    local cfg=s.config or {}
    local o={id=id,transform={x=(cfg.width or 640)/2,y=(cfg.height or 360)/2}}
    if source then o.instance=source elseif asset then o.sprite={asset=asset,animation=animation} end
    if self.c:command("addObject",scene,o) then
      self:_setTab("object");self.c:select("object",id,scene);return true
    end
    return false
  end
  function Shell:_createTypedNode(kind,resource,parent)
    local scene=self.c.sceneId;local d=self.c:definition();local s=d and d.scenes[scene]
    if not s then return false end
    local used={};for _,o in ipairs(s.objects) do used[o.id]=true end
    local name=kind;local i=2
    while used[name] do name=kind.."_"..i;i=i+1 end
    if self.c:command("addTypedNode",scene,name,kind,parent,resource) then
      self:_setTab("object");self.c:select("object",name,scene);self.advanced=true;self.inspectorOffset=0
      if self.treeCollapsed then self.treeCollapsed[parent or false]=nil end
      return true
    end
    return false
  end
  function Shell:_objectPalette()
    local d=self.c:definition();local scene=self.c.sceneId
    if not d or not d.scenes[scene] then return end
    local parent=self.c.selection.kind=="object" and self.c.selection.scene==scene and self.c.selection.id or nil
    local function make(kind,resource,rootOnly)
      self:_createTypedNode(kind,resource,not rootOnly and parent or nil)
    end
    local items={
      {title="Node2D",sub="Transformação e agrupamento",fn=function()make("Node2D")end},
      {title="Sprite2D",sub="Imagem / atlas",fn=function()
        self:_chooseAsset("Escolher textura","visual",function(asset)make("Sprite2D",asset)end)
      end},
      {title="AnimatedSprite2D",sub="Animação de sprites",fn=function()
        local choices={}
        for _,id in ipairs(sorted(d.animations)) do local key=id;local a=d.animations[id]
          choices[#choices+1]={title=key,asset=a.asset,sub="Animação de sprites",fn=function()make("AnimatedSprite2D",key)end}
        end
        self:_choose("Escolher animação",choices,"Crie uma animação de sprites na História.")
      end},
      {title="SceneInstance",sub="Instância de composição visual",fn=function()
        local choices={}
        for _,id in ipairs(sorted(d.scenes)) do local key=id
          if key~=scene and not (d.scenes[key].logic or (function() for k in pairs(d.scenes[key].config or {}) do if k~="width" and k~="height" then return true end end return false end)()) then choices[#choices+1]={title=key,sub="Composição visual",fn=function()make("SceneInstance",key)end} end
        end
        self:_choose("Escolher composição",choices,"Crie outra cena visual.")
      end}
    }
    if not self:_isCinematic() then for _,v in ipairs({{"StaticBody2D","Corpo estático"},{"RigidBody2D","Corpo dinâmico"},{"KinematicBody2D","Corpo cinemático"},{"Area2D","Sensor de colisão"}}) do
      local k=v[1]
      items[#items+1]={title=k,sub=v[2].." · raiz da cena",fn=function()make(k,nil,true)end}
    end end
    self:_choose(parent and ("Adicionar nó em "..parent) or "Adicionar nó na cena",items)
  end
  function Shell:_chooseNodeParent()
    local selection=self.c.selection;local o=self.c:selectedObject()
    if not o then return end
    local scene,id=selection.scene,selection.id
    local d=self.c:definition();local s=d.scenes[scene];local _,byId=Tree.build(s)
    local body=s.config and s.config.bodies and s.config.bodies[id]
    if body then self.c.status="Corpos físicos precisam ficar na raiz.";return end
    local items={{title="Raiz da cena",sub="Sem pai; mantém transformação local",fn=function()self.c:command("setParent",scene,id,nil)end}}
    for _,candidate in ipairs(s.objects) do local key=candidate.id
      if Tree.canParent(byId,id,key) then
        items[#items+1]={title=key,sub=Tree.kind(s,candidate).." · mantém transformação local",fn=function()self.c:command("setParent",scene,id,key)end}
      end
    end
    self:_choose("Alterar nó pai",items)
  end
  function Shell:_objectActions()
    local s=self.c.selection;local o=self.c:selectedObject()
    if not o then self.c.status="Selecione um objeto.";return end
    local scene,id=s.scene,s.id
    local items={
      {title="Propriedades",sub="Transformação, hierarquia, sprite, física",fn=function()self.advanced=true;self.inspectorOffset=0 end},
      {title="Alterar pai",sub="Mover na árvore (mantém posição local)",fn=function()self:_chooseNodeParent()end},
      {title="Renomear",sub=id,fn=function()
        self:_prompt("Novo nome do objeto",id,function(v)if self.c:command("renameObject",scene,id,v) then self.c:select("object",v,scene)end end)
      end},
      {title=o.enabled==false and "Ativar" or "Desativar",sub="Visibilidade e execução",fn=function()self.c:command("setEnabled",scene,id,o.enabled==false)end},
      {title="Remover",sub="Não remove arquivos da biblioteca",fn=function()
        self:_prompt("Digite REMOVER para confirmar","",function(v)if v=="REMOVER" then self.c:command("removeObject",scene,id)end end)
      end}
    }
    if not o.instance then table.insert(items,2,{title="Trocar imagem",sub="Escolher na biblioteca",fn=function()
      self:_chooseAsset("Escolher imagem","visual",function(asset)self.c:command("setSprite",scene,id,{asset=asset})end)
    end}) end
    self:_choose("Objeto: "..id,items)
  end
  function Shell:_2dObjects(r)
    local d=self.c:definition();local s=d and d.scenes[self.c.sceneId];local g=self.g
    self:_fill(r,"panel");self.objectListRect=r
    self:_text("ÁRVORE DA CENA",r.x+10,r.y+9,"accent")
    self:_button(rect(r.x+7,r.y+30,r.w-14,28),"+ Adicionar nó",function()self:_objectPalette()end,true)
    if not s then return end
    local sceneId=self.c.sceneId
    if self.treeDoc~=self.c:document() or self.treeScene~=sceneId then self.treeDoc=self.c:document();self.treeScene=sceneId;self.treeCollapsed={} end
    local root=rect(r.x+6,r.y+65,r.w-12,27)
    self:_button(root,"Cena: "..sceneId,function()self.c:select("scene",sceneId)end,self.c.selection.kind=="scene")
    local rows=Tree.build(s,self.treeCollapsed);local top=r.y+96
    local count=math.max(0,math.floor((r.h-137)/32))
    self.offset=math.max(0,math.min(self.offset or 0,math.max(0,#rows-count)))
    if #rows==0 then self:_text("Cena vazia",r.x+10,top+3,"muted") end
    for i=self.offset+1,math.min(#rows,self.offset+count) do
      local row=rows[i];local o=row.object;local id=row.id
      local rr=rect(r.x+6,top+(i-self.offset-1)*32,r.w-12,29)
      self:_fill(rr,self.c.selection.kind=="object" and self.c.selection.id==id and "selected" or "bar")
      local x=rr.x+5+math.min(5,row.depth)*10
      if row.hasChildren then
        local expand=rect(x,rr.y+3,18,23)
        self:_text(row.collapsed and "+" or "-",x+5,rr.y+7,"accent")
        self.hits[#self.hits+1]={r=expand,fn=function()self.treeCollapsed[id]=not self.treeCollapsed[id]end}
      end
      local tint=({Node2D={.50,.72,.94},Sprite2D={.51,.82,.62},AnimatedSprite2D={.73,.62,.94},SceneInstance={.50,.72,.94},Area2D={.89,.59,.63}})[row.kind] or {.88,.72,.47}
      g.setColor(tint);g.rectangle("line",x+18,rr.y+9,10,10,2,2)
      local label=rect(x+32,rr.y,math.max(1,rr.x+rr.w-x-32),rr.h)
      g.setScissor(label.x,label.y,label.w,label.h)
      self:_text(id,label.x+3,rr.y+1,o.enabled==false and "muted" or "text")
      self:_text(row.kind,label.x+3,rr.y+15,"muted");g.setScissor()
      self.hits[#self.hits+1]={r=label,fn=function()self.c:select("object",id,sceneId);self.advanced=true;self.inspectorOffset=0 end}
    end
    self:_button(rect(r.x+7,r.y+r.h-35,r.w-14,28),"Opções do nó",function()self:_objectActions()end)
  end
  function Shell:_2dWorkspace(r)
    self.objectListRect=nil
    local d=self.c:definition();local s=d and d.scenes[self.c.sceneId]
    self:_fill(r,"stage")
    local header=rect(r.x,r.y,r.w,36)
    self:_fill(header,"bar")
    self:_text((self:_isCinematic() and "Animação  /  " or "Jogo 2D  /  ")..(self.c.sceneId or "Nenhuma cena"),r.x+12,r.y+10,"accent")
    self:_button(rect(r.x+r.w-132,r.y+4,124,28),"Trocar cena",function()self:_choose2DScene()end)
    local area=rect(r.x,r.y+38,r.w,r.h-38)
    local inspector=self.advanced and math.min(232,math.floor(area.w*.28)) or 0
    self.inspectorRect=nil;self.browser=nil
    local stage=rect(area.x,area.y,area.w-inspector-(inspector>0 and 4 or 0),area.h)
    if self.tab=="scene" or self.tab=="object" then
      local side=math.min(220,math.floor(area.w*.25))
      self:_2dObjects(rect(area.x,area.y,side,area.h))
      stage=rect(area.x+side+4,area.y,stage.w-side-4,area.h)
    end
    if self:_isCinematic() and self.cinematicDock then
      local dockH=math.min(150,math.floor(area.h*.53))
      if dockH>=118 then
        local dock=rect(stage.x,area.y+area.h-dockH,stage.w,dockH)
        stage.h=stage.h-dockH-4
        self:_viewport(stage);self:_cinematicDockView(dock)
      else self:_viewport(stage) end
    else self:_viewport(stage) end
    if self.advanced then self:_inspector(rect(area.x+area.w-inspector,area.y,inspector,area.h)) end
    return stage
  end
end
return M
