-- Project-first navigation, independent of the engine.
local Nav={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function keys(t)local out={};for k in pairs(t or {}) do out[#out+1]=k end;table.sort(out);return out end
local function slug(v)return (v:gsub("[^A-Za-z0-9_%-]","_"):gsub("_+","_"):sub(1,64))end
local kinds={say="Diálogo",choice="Escolhas",["end"]="Final",branch="Condição",set="Variáveis",call="Chamar cena",["return"]="Retornar",chapter="Capítulo",minigame="Jogo 2D"}
function Nav.install(Shell)
  function Shell:goHome()
    self:_setTab("node");self.screen=self.c:document() and "home" or "projects"
    self.homeOffset=0;self.homeCategory=(self.c:definition() and not self.c:definition().story) and "games" or "story";self.view=nil;self.markers={};self.inspectorRect=nil;self.storyStage:clear()
  end
  function Shell:_openItem(kind,id)
    self:_setTab(kind);self.advanced=kind=="scene"
    if kind=="node" then self.storyMode="stage" end
    self.c:select(kind,id,self.c.sceneId)
    self.cinematicDock=kind=="scene" and self:_isCinematic() or false
    self.cinematicEditor=nil
  end
  function Shell:_createProject()
    self:_prompt("Nome do projeto","Minha história",function(title)
      if self.c:create(slug(title),title,"story") then self:goHome() end
    end)
  end
  function Shell:_createSceneFromHome()
    local d=self.c:definition();if not d then return end
    if not d.story then if self.c:command("createStory") then self:goHome() end;return end
    self:_prompt("Nome / ID da cena","cena_"..(#self.c:rows("node")+1),function(v)
      local id=slug(v)
      if self.c:command("addNode",id) then self:_openItem("node",id);self.c.status="Cena criada. Conecte em Rotas." end
    end)
  end
  function Shell:_createCinematicFromHome()
    self:_prompt("Nome da cena de animação","animacao_"..(#self.c:rows("scene")+1),function(v)
      local id=slug(v)
      if self.c:command("addCinematic",id) then self:_openItem("scene",id) end
    end)
  end
  function Shell:_createGameFromHome()
    self:_prompt("Nome / ID do jogo 2D","jogo_"..(#self.c:rows("scene")+1),function(v)
      local id=slug(v)
      if self.c:command("addScene",id) then self:_openItem("scene",id) end
    end)
  end
  function Shell:_selectWorkspace(kind)
    self:_setTab(kind)
    if kind=="node" then self.storyMode="stage" end
    local rows=self.c:rows(kind)
    if #rows>0 then self.c:select(kind,rows[1].id,self.c.sceneId) end
  end
  function Shell:_studioHeader()
    local w=self.width;local d=self.c:definition();local doc=self.c:document()
    self:_fill(rect(0,0,w,52),"bar")
    self:_button(rect(10,9,94,34),"Projetos",function()self:goHome();self.screen="projects"end)
    self.g.setScissor(114,0,math.max(1,w-349),52)
    self:_text("Lua-Flash Studio",114,5,"accent")
    self:_text((d and d.title or "Seus projetos")..(doc and doc:isDirty() and " *" or ""),114,25)
    self.g.setScissor()
    if d then
      self:_button(rect(w-224,9,76,34),"Salvar",function()self.c:save()end)
      self:_button(rect(w-140,9,130,34),"Testar jogo",function()self:_preview()end,true)
    end
  end
  function Shell:_studioFooter()
    local w,h=self.width,self.height
    self:_fill(rect(0,h-68,w,44),"bar")
    local items
    if self.screen=="projects" then
      items={{"+ Novo projeto",function()self:_createProject()end},{"+ Projeto 2D",function()self:_new("scene")end}}
      if self.c:document() then items[#items+1]={"Voltar ao projeto",function()self:goHome()end} end
    elseif self.screen=="home" then
      items={{"+ Nova cena",function()self:_createSceneFromHome()end},{"+ Nova animação",function()self:_createCinematicFromHome()end},{"+ Novo jogo 2D",function()self:_createGameFromHome()end},{"Recursos",function()self:_selectWorkspace("asset")end},{"Tema",function()self:_selectWorkspace("node");self.storyMode="theme"end}}
    elseif self.tab=="node" then
      items={{"História",function()self:goHome()end},{"Testar cena",function()self:_preview(true)end},{"Rotas",function()self.storyMode="graph";self.storyPicker=nil;self.graphFocus=true end},{"Propriedades",function()self.advanced=not self.advanced end,self.advanced}}
    elseif self.tab=="animation" then
      items={{"História",function()self:goHome()end},{"+ Animação",function()self:_newAnimation()end},{"Recursos",function()self:_selectWorkspace("asset")end},{"Propriedades",function()self.advanced=not self.advanced end,self.advanced}}
    elseif self.tab=="asset" then
      items={{"História",function()self:goHome()end},{"Importar",function()self.c.status="Arraste PNG, JPG, OGG, WAV ou MP3 para a janela."end}}
    elseif self:_isCinematic() then
      items={{"História",function()self:goHome()end},{"Nós",function()self:_enter2D("object")end,true},{"Propriedades",function()self.advanced=not self.advanced end,self.advanced},{"Testar animação",function()self:_preview(true)end},{"Timeline",function()self.cinematicDock=not self.cinematicDock;if self.cinematicEditor then self.cinematicEditor.playing=false end end,self.cinematicDock}}
    else
      items={{"História",function()self:goHome()end},{"Nós",function()self:_enter2D("object")end,self.tab=="object" or self.tab=="scene"},{"Mapas",function()self:_enter2D("map")end,self.tab=="map"},{"Eventos",function()self:_enter2D("event")end,self.tab=="event"},{"Propriedades",function()self.advanced=not self.advanced;if self.tab~="object" and self.c.sceneId then self.c:select("scene",self.c.sceneId)end end,self.advanced},{"Testar",function()self:_preview(true)end}}
    end
    local bw=(w-20-(#items-1)*6)/#items
    for i,t in ipairs(items) do self:_button(rect(10+(i-1)*(bw+6),h-63,bw,34),t[1],t[2],t[3]) end
  end
  function Shell:_studioHome(r)
    self.view=nil;self.markers={};self.inspectorRect=nil;self.homeRect=r
    local d=self.c:definition()
    local projects=self.screen=="projects" or not d
    r=self:_homeNavigation(r,projects)
    self:_text(projects and "Seus projetos" or ({story="História",cinematic="Animações",sprites="Sprites",games="Jogos 2D"})[self.homeCategory] or "História",r.x+18,r.y+12,"accent")
    self:_text(projects and "Abra um projeto ou crie uma visual novel." or "Selecione um item para editar.",r.x+18,r.y+33,"muted")
    local rows={}
    local function section(label)rows[#rows+1]={header=label}end
    if projects then
      section("PROJETOS")
      for _,id in ipairs(self.c.store and self.c.store:list() or {}) do local name=id
        rows[#rows+1]={title=name,sub="Projeto salvo",open=function()if self.c:open(name) then self:goHome()end end}
      end
      if d then rows[#rows+1]={title=d.title,sub="Projeto atual",open=function()self:goHome()end} end
      if #rows==1 then rows[#rows+1]={title="Nenhum projeto",sub="Use + Novo projeto."}end
    else
      section("CENAS NARRATIVAS")
      local ids=keys(d.story and d.story.nodes)
      if d.story then
        local ordered,seen={},{};local queue={d.story.start};local i=1;seen[d.story.start]=true
        local Story=require("editor.story_commands")
        while i<=#queue do
          local id=queue[i];i=i+1;ordered[#ordered+1]=id
          for _,link in ipairs(Story.storyLinks(d,id)) do if not seen[link.target] then seen[link.target]=true;queue[#queue+1]=link.target end end
        end
        for _,id in ipairs(ids) do if not seen[id] then ordered[#ordered+1]=id end end
        ids=ordered
      end
      for _,id in ipairs(ids) do local name=id;local n=d.story.nodes[name]
        local bg=n.view and n.view.background and d.catalog and d.catalog.backgrounds and d.catalog.backgrounds[n.view.background]
        local game=n.kind=="minigame" and d.games[n.scene]
        local label=type(game)=="table" and game.cinematic and ("Animação · "..game.scene) or kinds[n.kind] or n.kind
        rows[#rows+1]={title=name,sub=label..(n.text and " · "..n.text:gsub("\n"," ") or ""),asset=bg and bg.asset,open=function()self:_openItem("node",name)end,tag="Cena"}
      end
      if #ids==0 then rows[#rows+1]={title="Nenhuma cena",sub="Crie uma cena abaixo."}end
      section("CENAS DE ANIMAÇÃO")
      local cinematics=keys(d.cinematics)
      for _,id in ipairs(cinematics) do local name=id;local s=d.scenes[name]
        rows[#rows+1]={title=name,sub=#s.objects.." nós · composição cinematográfica",tag="Anim.",open=function()self:_openItem("scene",name)end}
      end
      if #cinematics==0 then rows[#rows+1]={title="Nenhuma cena de animação",sub="Use + Nova animação."}end
      section("ANIMAÇÕES DE SPRITES")
      rows[#rows+1]={title="+ Nova animação de sprites",sub="Criar uma sequência de quadros de um atlas",open=function()self:_newAnimation()end}
      local animations=keys(d.animations)
      for _,id in ipairs(animations) do local name=id;local a=d.animations[name]
        rows[#rows+1]={title=name,sub="Animação de sprites",asset=a.asset,tag="Anim.",open=function()self:_openItem("animation",name)end}
      end
      section("JOGOS 2D")
      local scenes=keys(d.scenes)
      local games=0
      for _,id in ipairs(scenes) do local name=id;local s=d.scenes[name]
        if not (d.cinematics and d.cinematics[name]) then
          games=games+1;rows[#rows+1]={title=name,sub=tostring(#s.objects).." nós",tag="2D",open=function()self:_openItem("scene",name)end}
        end
      end
      if games==0 then rows[#rows+1]={title="Nenhum jogo 2D",sub="Use + Novo jogo 2D."}end
    end
    if not projects then
      local filter={story="CENAS NARRATIVAS",cinematic="CENAS DE ANIMAÇÃO",sprites="ANIMAÇÕES DE SPRITES",games="JOGOS 2D"}
      local chosen=filter[self.homeCategory or "story"];local filtered={};local show=false
      for _,row in ipairs(rows) do
        if row.header then show=row.header==chosen
        elseif show then filtered[#filtered+1]=row end
      end
      rows=filtered
    end
    local top=r.y+60;local bottom=r.y+r.h-8
    local count=math.max(1,math.floor((bottom-top)/51))
    self.homeOffset=math.max(0,math.min(self.homeOffset or 0,math.max(0,#rows-count)))
    local y=top
    for i=self.homeOffset+1,#rows do
      local row=rows[i];local h=row.header and 27 or 51
      if y+h>bottom then break end
      if row.header then self:_text(row.header,r.x+18,y+5,"muted")
      else
        local rr=rect(r.x+18,y,r.w-36,h-5);self:_fill(rr,"panel");local x=rr.x+12
        if row.asset and d then self:_assetThumb(d,row.asset,rect(rr.x+4,rr.y+3,70,40));x=rr.x+84
        elseif row.tag then self:_fill(rect(rr.x+4,rr.y+5,56,36),"bar");self:_text(row.tag,rr.x+12,rr.y+15,"accent");x=rr.x+70 end
        self.g.setScissor(x,rr.y,math.max(1,rr.x+rr.w-x-40),rr.h)
        self:_text(row.title,x,rr.y+4);self:_text(row.sub,x,rr.y+23,"muted");self.g.setScissor()
        if row.open then self:_text(">",rr.x+rr.w-22,rr.y+14,"accent");self.hits[#self.hits+1]={r=rr,fn=row.open}end
      end
      y=y+h
    end
  end
end
return Nav
