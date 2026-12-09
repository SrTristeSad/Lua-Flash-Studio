-- Contextual lists for authoring. No additional runtime features.
local E={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function sorted(t)local out={};for k in pairs(t or {}) do out[#out+1]=k end;table.sort(out);return out end
function E.install(Shell)
  function Shell:_choose(title,items,empty)
    self.elementPicker={title=title,items=items,empty=empty,offset=0,doc=self.c:document(),revision=self.c:document() and self.c:document().revision}
    self.storyDrag=nil;self.drag=nil;self.storyPicker=nil
  end
  function Shell:_chooseView(r)
    local p=self.elementPicker
    self.view=nil;self.markers={};self.inspectorRect=nil
    if p.doc~=self.c:document() or (p.doc and p.revision~=p.doc.revision) then self.elementPicker=nil;return end
    self:_fill(r,"stage");self:_text(p.title,r.x+16,r.y+12,"accent")
    self:_button(rect(r.x+r.w-104,r.y+6,92,30),"Voltar",function()self.elementPicker=nil end)
    if #p.items==0 then self:_text(p.empty or "Nenhum item disponível.",r.x+16,r.y+52,"muted");return end
    local count=math.max(1,math.floor((r.h-82)/56))
    p.offset=math.max(0,math.min(p.offset,math.max(0,#p.items-count)))
    local d=self.c:definition()
    for i=p.offset+1,math.min(#p.items,p.offset+count) do
      local item=p.items[i];local rr=rect(r.x+12,r.y+43+(i-p.offset-1)*56,r.w-24,51)
      self:_fill(rr,"panel");local x=rr.x+12
      if item.asset and d then self:_assetThumb(d,item.asset,rect(rr.x+5,rr.y+4,66,43));x=rr.x+82 end
      self.g.setScissor(x,rr.y,math.max(1,rr.x+rr.w-x-32),rr.h)
      self:_text(item.title,x,rr.y+5);self:_text(item.sub or "",x,rr.y+25,"muted");self.g.setScissor()
      self:_text(">",rr.x+rr.w-22,rr.y+15,"accent")
      self.hits[#self.hits+1]={r=rr,fn=function()
        if p.doc~=self.c:document() or (p.doc and p.revision~=p.doc.revision) then self.elementPicker=nil;return end
        self.elementPicker=nil;item.fn()
      end}
    end
    local b=(r.w-36)/2
    self:_button(rect(r.x+12,r.y+r.h-32,b,26),"Anterior",function()p.offset=math.max(0,p.offset-count)end)
    self:_button(rect(r.x+24+b,r.y+r.h-32,b,26),"Próxima",function()p.offset=math.min(math.max(0,#p.items-count),p.offset+count)end)
  end
  function Shell:_chooseAsset(title,kind,apply)
    local d=self.c:definition();if not d then return end
    local items={}
    for _,id in ipairs(sorted(d.assets)) do local a=d.assets[id];local key=id
      if kind=="atlas" and a.kind=="atlas" or kind=="visual" and (a.kind=="image" or a.kind=="atlas") or kind=="audio" and a.kind=="audio" then
        items[#items+1]={title=key,sub=a.kind,asset=a.kind~="audio" and key or nil,fn=function()apply(key)end}
      end
    end
    self:_choose(title,items,"Importe um recurso compatível arrastando o arquivo para a janela.")
  end
  function Shell:_chooseStoryCall(apply,old)
    local d=self.c:definition();local items={}
    for _,id in ipairs(sorted(d.story and d.story.nodes)) do local key=id;local n=d.story.nodes[key]
      if n.kind=="say" or n.kind=="choice" or n.kind=="end" then
        items[#items+1]={title=key,sub=n.text or n.kind,fn=function()
          self:_choose("Retorno da narrativa",{
            {title="Apenas continuar o jogo",sub="Retorna ao chegar ao final",fn=function()apply({op="call_story",target=key})end},
            {title="Receber variável",sub="Copia um resultado global para o jogo",fn=function()
              self:_prompt("Variável da história",old and old.storyVar or "resposta",function(source)
                self:_prompt("Variável do jogo",old and old.resultVar or "resposta",function(dest)
                  apply({op="call_story",target=key,storyVar=source,resultVar=dest})
                end)
              end)
            end}
          })
        end}
      end
    end
    self:_choose("Chamar cena narrativa",items,"Crie uma cena de diálogo na História.")
  end
  function Shell:_pickSceneAnimation(id)
    local d=self.c:definition();local n=d.story.nodes[id];local items={}
    for _,name in ipairs(sorted(d.cinematics)) do local key=name;local c=d.cinematics[key]
      items[#items+1]={title=key,sub=string.format("Cena cinematográfica · %.2fs",c.duration),fn=function()
        local modes={}
        if n.kind=="say" or n.kind=="end" then
          modes[#modes+1]={title="Executar na sequência",sub="Reproduzir e continuar automaticamente",fn=function()
            if self.c:command("insertCinematic",id,key) then
              if n.kind=="say" then self.c:select("node",self.c:definition().story.nodes[id].next) end
              self.storyMode="links"
            end
          end}
        end
        modes[#modes+1]={title="Atividade opcional",sub="Abre por botão e retorna à mesma cena",fn=function()
          self:_prompt("Nome do botão","Ver animação",function(label)self.c:command("setCinematicActivity",id,key,label)end)
        end}
        self:_choose("Como usar a animação?",modes)
      end}
    end
    for _,name in ipairs(sorted(d.animations)) do local a=d.animations[name];local key=name
      items[#items+1]={title=key,sub="Animação de sprites",asset=a.asset,fn=function()
        local clips={}
        for _,clip in ipairs(sorted(a.clips)) do local k=clip
          clips[#clips+1]={title=k,sub=#a.clips[k].frames.." quadros",fn=function()
            local targets={{title="Cenário",sub="Usar como fundo animado",fn=function()
              self.c:command("applySceneAnimation",id,nil,key,k);self.animate=true
            end}}
            for _,actor in ipairs(n.view and n.view.actors or {}) do local actorId=actor.id
              targets[#targets+1]={title=actorId,sub="Animar personagem existente",fn=function()
                self.c:command("applySceneAnimation",id,actorId,key,k);self.animate=true
              end}
            end
            self:_choose("Onde usar a animação?",targets)
          end}
        end
        self:_choose("Escolher sequência",clips)
      end}
    end
    self:_choose("Escolher animação",items,"Crie uma animação na tela História.")
  end
  function Shell:_pickSceneGame(id)
    local d=self.c:definition();local n=d.story.nodes[id];local items={}
    for _,name in ipairs(sorted(d.scenes)) do local key=name;local scene=d.scenes[key]
      if not (d.cinematics and d.cinematics[key]) then items[#items+1]={title=key,sub=#scene.objects.." objetos",fn=function()
        if not scene.logic then self.c.status="Configure os eventos de conclusão no jogo 2D primeiro.";return end
        local modes={{title="Atividade opcional",sub="Botão / hotspot; retorna à mesma cena",fn=function()
          self:_prompt("Nome do botão","Jogar",function(label)
            self:_prompt("Variável de conclusão do jogo","done",function(finish)
              self:_prompt("Variável na história (vazio = ignorar)","",function(result)
                self.c:command("setSceneActivity",id,key,label,finish,result~="" and result or nil)
              end)
            end)
          end)
        end}}
        if n.kind=="say" or n.kind=="end" then
          modes[#modes+1]={title="Inserir na sequência",sub="Executar e continuar a história",fn=function()
            self:_prompt("Variável de conclusão e resultado","done",function(v)
              if self.c:command("insertSceneGame",id,key,v) then self.storyMode="links" end
            end)
          end}
        end
        self:_choose("Como abrir o jogo 2D?",modes)
      end} end
    end
    self:_choose("Escolher jogo 2D",items,"Crie um jogo 2D na tela História.")
  end
  function Shell:_editSceneChoices(id)
    local d=self.c:definition();local n=d.story.nodes[id];local items={}
    if n.kind~="choice" then return end
    for i,option in ipairs(n.options) do
      local index=i
      items[#items+1]={title=option.text,sub="Destino: "..option.next,fn=function()
        local function update(key,value)
          local current=self.c:definition().story.nodes[id].options[index]
          local copy={};for k,v in pairs(current) do copy[k]=v end
          copy[key]=value
          if self.c:command("setChoice",id,index,copy) then self:_editSceneChoices(id) end
        end
        self:_choose("Editar escolha",{
          {title="Texto",sub=option.text,fn=function()
            self:_prompt("Texto da escolha",option.text,function(v)
              if v:match("%S") then update("text",v) else self.c.status="Informe um texto para a escolha." end
            end)
          end},
          {title="Destino",sub=option.next,fn=function()
            local targets={}
            for _,name in ipairs(sorted(d.story.nodes)) do
              local target=name;local node=d.story.nodes[target]
              targets[#targets+1]={title=target,sub=node.text or node.kind,fn=function()update("next",target)end}
            end
            self:_choose("Escolher cena de destino",targets)
          end}
        })
      end}
    end
    self:_choose("Escolhas da cena",items)
  end
  function Shell:_addSceneChoices(id,n)
    if n.kind=="choice" then self:_editSceneChoices(id);return end
    if n.kind~="say" and n.kind~="end" then self.c.status="Selecione uma fala ou um final.";return end
    self:_choiceForm(id)
  end
  function Shell:_sceneElements(id,n)
    local items={
      {title="Cenário",sub="Escolher imagem de fundo",fn=function()self.storyPicker={id=id,doc=self.c:document(),mode="background",offset=0}end},
      {title="Personagem",sub="Adicionar uma imagem ou expressão",fn=function()self.storyMode="cast";self.castOffset=0 end},
      {title="Diálogo",sub="Adicionar fala na sequência",fn=function()
        if n.kind=="choice" then self.c.status="Escolha o destino da rota primeiro.";return end
        self:_dialogueForm(id,true)
      end},
      {title="Escolhas",sub="Criar duas rotas ou editar opções",fn=function()self:_addSceneChoices(id,n)end},
      {title="Animação",sub="Executar cena cinematográfica ou animar sprite",fn=function()self:_pickSceneAnimation(id)end},
      {title="Jogo 2D",sub="Inserir ou abrir como atividade opcional",fn=function()self:_pickSceneGame(id)end},
      {title="Áudio",sub="Música, voz ou efeito sonoro",fn=function()
        local channels={}
        for _,v in ipairs({{"music","Música"},{"voice","Voz"},{"effect","Efeito"}}) do local channel=v[1]
          channels[#channels+1]={title=v[2],fn=function()
            self:_chooseAsset("Escolher arquivo de áudio","audio",function(asset)
              self.c:command("setNodeAudio",id,channel,{asset=asset})
            end)
          end}
        end
        self:_choose("Tipo de áudio",channels)
      end},
      {title="Ir para outra cena",sub="Editar conexão da história",fn=function()self.storyMode="graph";self.graphFocus=true end}
    }
    self:_choose("Adicionar elemento à cena",items)
  end
end
return E
