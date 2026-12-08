-- Focused 2D workspace. Uses the existing scene commands, renderer and tools.
local M={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function sorted(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local modes={scene=true,object=true,map=true,event=true}
function M.install(Shell)
  function Shell:_is2D()return modes[self.tab]==true end
  function Shell:_enter2D(mode)
    local d=self.c:definition()
    if not d or not d.scenes[self.c.sceneId] then self.c.status="Crie um jogo 2D na História.";return end
    self:_setTab(mode)
    if mode~="object" then self.c:select("scene",self.c.sceneId) end
  end
  function Shell:_choose2DScene()
    local d=self.c:definition();local items={}
    for _,id in ipairs(sorted(d.scenes)) do local key=id
      items[#items+1]={title=key,sub=#d.scenes[key].objects.." objetos",fn=function()
        self.c:select("scene",key);self:_setTab("object")
      end}
    end
    self:_choose("Escolher jogo / cena 2D",items,"Crie um jogo 2D na História.")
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
  function Shell:_objectPalette()
    local d=self.c:definition();local scene=self.c.sceneId
    if not d or not d.scenes[scene] then return end
    self:_choose("Adicionar objeto",{
      {title="Imagem / sprite",sub="Escolher na biblioteca",fn=function()
        self:_chooseAsset("Escolher imagem do objeto","visual",function(asset)self:_add2DObject(asset)end)
      end},
      {title="Sprite animado",sub="Reutilizar uma animação de sprites",fn=function()
        local items={}
        for _,id in ipairs(sorted(d.animations)) do local key=id;local a=d.animations[id]
          items[#items+1]={title=key,asset=a.asset,sub="Animação de sprites",fn=function()self:_add2DObject(a.asset,nil,key)end}
        end
        self:_choose("Escolher animação",items,"Crie uma animação na História.")
      end},
      {title="Objeto vazio",sub="Posição, hierarquia e componentes",fn=function()self:_add2DObject()end},
      {title="Instância de cena",sub="Reutilizar uma composição visual",fn=function()
        local items={}
        for _,id in ipairs(sorted(d.scenes)) do local key=id
          if key~=scene then items[#items+1]={title=key,sub="Composição visual",fn=function()self:_add2DObject(nil,key)end} end
        end
        self:_choose("Escolher composição",items,"Crie outra cena visual para reutilizar.")
      end}
    })
  end
  function Shell:_objectActions()
    local s=self.c.selection;local o=self.c:selectedObject()
    if not o then self.c.status="Selecione um objeto.";return end
    local scene,id=s.scene,s.id
    local items={
      {title="Propriedades",sub="Transformação, hierarquia, sprite, física",fn=function()self.advanced=true;self.inspectorOffset=0 end},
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
    self:_text("OBJETOS",r.x+10,r.y+9,"accent")
    self:_button(rect(r.x+7,r.y+30,r.w-14,28),"+ Objeto",function()self:_objectPalette()end,true)
    if not s then return end
    local rows=self.c:rows("object");local top=r.y+66;local count=math.max(0,math.floor((r.h-108)/32))
    self.offset=math.max(0,math.min(self.offset or 0,math.max(0,#rows-count)))
    if #rows==0 then self:_text("Nenhum objeto",r.x+10,top+3,"muted")end
    for i=self.offset+1,math.min(#rows,self.offset+count) do
      local row=rows[i];local o=s.objects[i];local id=row.id
      local rr=rect(r.x+6,top+(i-self.offset-1)*32,r.w-12,29)
      self:_fill(rr,self.c.selection.kind=="object" and self.c.selection.id==id and "selected" or "bar")
      local x=rr.x+8+math.min(3,row.depth or 0)*7
      if o.sprite then self:_assetThumb(d,o.sprite.asset,rect(x,rr.y+2,24,24));x=x+29 end
      g.setScissor(x,rr.y,math.max(1,rr.x+rr.w-x-4),rr.h)
      self:_text(id,x,rr.y+7,o.enabled==false and "muted" or "text");g.setScissor()
      self.hits[#self.hits+1]={r=rr,fn=function()self.c:select("object",id,self.c.sceneId)end}
    end
    self:_button(rect(r.x+7,r.y+r.h-35,r.w-14,28),"Opções do objeto",function()self:_objectActions()end)
  end
  function Shell:_2dWorkspace(r)
    self.objectListRect=nil
    local d=self.c:definition();local s=d and d.scenes[self.c.sceneId]
    self:_fill(r,"stage")
    local header=rect(r.x,r.y,r.w,36)
    self:_fill(header,"bar")
    self:_text("Jogo 2D  /  "..(self.c.sceneId or "Nenhuma cena"),r.x+12,r.y+10,"accent")
    self:_button(rect(r.x+r.w-132,r.y+4,124,28),"Trocar cena",function()self:_choose2DScene()end)
    local area=rect(r.x,r.y+38,r.w,r.h-38)
    local inspector=self.advanced and math.min(232,math.floor(area.w*.28)) or 0
    self.inspectorRect=nil;self.browser=nil
    local stage=rect(area.x,area.y,area.w-inspector-(inspector>0 and 4 or 0),area.h)
    if self.tab=="scene" or self.tab=="object" then
      local side=math.min(186,math.floor(area.w*.23))
      self:_2dObjects(rect(area.x,area.y,side,area.h))
      stage=rect(area.x+side+4,area.y,stage.w-side-4,area.h)
    end
    self:_viewport(stage)
    if self.advanced then self:_inspector(rect(area.x+area.w-inspector,area.y,inspector,area.h)) end
    return stage
  end
end
return M
