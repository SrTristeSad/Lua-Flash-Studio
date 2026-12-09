-- Separate authoring workspaces. Existing controller owns all changes.
local M={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function keys(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local function label(s,r,text,color)
  s.g.setScissor(r.x,r.y,r.w,r.h);s:_text(text,r.x+5,r.y+4,color);s.g.setScissor()
end
function M.install(Shell)
  function Shell:_studioHeader()
    local w=self.width;local d=self.c:definition();local doc=self.c:document()
    self:_fill(rect(0,0,w,36),"bar")
    local projects=self.screen=="projects" or not d
    local home=self.screen=="home"
    if projects then
      label(self,rect(9,4,w-18,28),"Lua-Flash Studio","accent")
      return
    end
    -- A contextual picker is its own page. Never leave project actions active behind it.
    if self.elementPicker then
      self:_button(rect(5,4,86,28),"< Voltar",function()self.elementPicker=nil end)
      label(self,rect(98,4,w-104,28),"Lua-Flash Studio","accent")
      return
    end
    self:_button(rect(5,4,86,28),home and "< Projetos" or "< História",function()
      if self.elementPicker then self.elementPicker=nil
      elseif home then self:showProjects()
      else self:goHome() end
    end)
    local title=home and "História" or self.tab=="node" and "Cena narrativa" or self.tab=="asset" and "Recursos" or self.tab=="animation" and "Sprites" or self:_isCinematic() and "Animação" or "Minigame"
    label(self,rect(98,4,math.max(1,w-290),28),title.."  /  "..d.title..(doc:isDirty() and " *" or ""),"text")
    self:_button(rect(w-182,4,70,28),"Salvar",function()self.c:save()end,false,"quiet","save")
    self:_button(rect(w-108,4,70,28),"Jogar",function()self:_preview()end,true,nil,"play")
    self:_button(rect(w-34,4,29,28),"",function()
      if self.elementPicker then return end
      if self.screen=="editor" and self.tab=="node" then self:_storyOptions();return end
      self:_choose("Projeto",{
        {title="Recursos",sub="Biblioteca de imagens, atlas e áudio",fn=function()self:_selectWorkspace("asset")end},
        {title="Tema da história",sub="Aparência da narrativa",fn=function()if d.story then self:_selectWorkspace("node");self.advanced=false;self.storyMode="theme" else self.c.status="Crie uma história primeiro." end end},
        {title="Desfazer",sub="Ctrl+Z",fn=function()self.c:history(false)end},
        {title="Refazer",sub="Ctrl+Y",fn=function()self.c:history(true)end},
        {title=self.showExtensions and "Ocultar ferramentas legadas" or "Ferramentas legadas",sub="Animações e minigames: desenvolvimento suspenso",fn=function()
          self.showExtensions=not self.showExtensions;self:goHome()
        end}
      })
    end,false,"quiet","menu")
  end
  function Shell:_homeFooter(r)
    self:_fill(r,"bar")
    local items
    if self.screen=="projects" then
      items={{"new","+ Novo projeto",function()self:_createProject()end}}
      if self.showExtensions then items[#items+1]={"standalone","+ Projeto 2D",function()self:_new("scene")end} end
    else
      items={{"scene","+ Nova cena",function()self:_createSceneFromHome()end},
        {"resources","Recursos",function()self:_selectWorkspace("asset")end}}
      if self.showExtensions then
        items[#items+1]={"cinematic","+ Nova animação",function()self:_createCinematicFromHome()end}
        items[#items+1]={"game","+ Novo minigame",function()self:_createGameFromHome()end}
      end
    end
    self.homeActions={}
    local bw=(r.w-16-(#items-1)*6)/#items
    for i,item in ipairs(items) do
      local rr=rect(r.x+8+(i-1)*(bw+6),r.y+5,bw,36)
      self.homeActions[item[1]]=rr
      local icon=item[1]=="resources" and "folder" or "plus"
      self:_button(rr,item[2]:gsub("^%+ ",""),item[3],i==1,nil,icon)
    end
  end
  function Shell:_storyOptions()
    local function mode(name)
      self.advanced=false;self.storyMode=name;self.storyPicker=nil
      if name=="graph" then self.graphFocus=true elseif name=="cast" then self.castOffset=0 end
    end
    self:_choose("Opções da cena",{
      {title="Conexões",sub="Destinos e condições",fn=function()mode("links")end},
      {title="Rotas",sub="Fluxo da história",fn=function()mode("graph")end},
      {title="Elenco",sub="Personagens e expressões",fn=function()mode("cast")end},
      {title="Tema",sub="Aparência da narrativa",fn=function()mode("theme")end},
      {title="Propriedades",sub="Tela de edição avançada",fn=function()self.advanced=true;self.inspectorOffset=0 end},
      {title=self.animate and "Pausar animações" or "Animar palco",sub="Prévia dos sprites",fn=function()self.animate=not self.animate end}
    })
  end
  function Shell:_narrativeWorkspace(r)
    self.storyNavRect=nil;self.browser=nil;self.inspectorRect=nil
    local stage=rect(r.x,r.y,r.w,r.h-40)
    if self.advanced then
      self.view=nil;self.markers={};self.storyStage:clear()
      self:_inspector(stage)
    else self:_viewport(stage) end
    self.workspaceRect=stage
    local footer=rect(r.x,r.y+r.h-40,r.w,40)
    self:_fill(footer,"bar")
    local bw=(r.w-24)/3
    local actions={{"stage","Cena",function()self.advanced=false;self.storyMode="stage";self.storyPicker=nil end},
      {"test","Testar cena",function()self:_preview(true)end},
      {"options","Mais opções",function()self:_storyOptions()end}}
    self.storyActions={}
    for i,item in ipairs(actions) do
      local rr=rect(footer.x+6+(i-1)*(bw+6),footer.y+4,bw,32)
      self.storyActions[item[1]]=rr
      self:_button(rr,item[2],item[3],i==1 and self.storyMode=="stage" and not self.advanced,nil,({"scene","play","menu"})[i])
    end
    return stage
  end
  function Shell:_resourceDock(r)
    self.resourceDockRect=r;self:_fill(r,"panel")
    self:_fill(rect(r.x,r.y,r.w,27),"bar");self:_text("Recursos",r.x+8,r.y+6,"accent")
    self:_button(rect(r.x+r.w-57,r.y+3,52,21),"Abrir",function()self:_selectWorkspace("asset")end)
    local d=self.c:definition();local ids=keys(d.assets)
    local count=math.max(0,math.floor((r.h-29)/23))
    self.dockOffset=math.max(0,math.min(self.dockOffset or 0,math.max(0,#ids-count)))
    if #ids==0 then label(self,rect(r.x+4,r.y+29,r.w-8,22),"Arraste arquivos aqui","muted") end
    for i=self.dockOffset+1,math.min(#ids,self.dockOffset+count) do
      local id=ids[i];local a=d.assets[id];local rr=rect(r.x+4,r.y+28+(i-self.dockOffset-1)*23,r.w-8,22)
      label(self,rr,(a.kind=="audio" and "Áudio" or "Imagem").."  ·  "..id,"muted")
      if a.kind~="audio" then self.hits[#self.hits+1]={r=rr,fn=function()
        self:_choose(id,{{title="Adicionar à cena",sub="Criar Sprite2D",fn=function()self:_add2DObject(id)end}})
      end} end
    end
  end
  function Shell:_spriteWorkspace(r)
    local side=math.min(200,math.floor(r.w*.25))
    self:_fill(rect(r.x,r.y,side,r.h),"panel");self:_text("SPRITES",r.x+10,r.y+8,"accent")
    self:_button(rect(r.x+5,r.y+29,side-10,26),"+ Sequência",function()self:_newAnimation()end)
    local rows=self.c:rows("animation");local count=math.max(0,math.floor((r.h-91)/25))
    self.offset=math.max(0,math.min(self.offset or 0,math.max(0,#rows-count)))
    for i=self.offset+1,math.min(#rows,self.offset+count) do
      local id=rows[i].id;self:_button(rect(r.x+4,r.y+58+(i-self.offset-1)*25,side-8,24),id,function()self.c:select("animation",id)end,self.c.selection.id==id)
    end
    self:_button(rect(r.x+5,r.y+r.h-30,side-10,26),"Recursos",function()self:_selectWorkspace("asset")end)
    local ins=self.advanced and math.min(232,math.floor(r.w*.25)) or 0
    local stage=rect(r.x+side+3,r.y,r.w-side-ins-(ins>0 and 6 or 3),r.h)
    self.inspectorRect=nil;self.browser=nil;self:_viewport(stage)
    if ins>0 then self:_inspector(rect(r.x+r.w-ins,r.y,ins,r.h)) end
    return stage
  end
end
return M
