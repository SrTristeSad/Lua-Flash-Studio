-- Project-first navigation, independent of the engine.
local Nav={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function keys(t)local out={};for k in pairs(t or {}) do out[#out+1]=k end;table.sort(out);return out end
local function slug(v)return (v:gsub("[^A-Za-z0-9_%-]","_"):gsub("_+","_"):sub(1,64))end
local kinds={say="Diálogo",choice="Escolhas",["end"]="Final",branch="Condição",set="Variáveis",call="Chamar cena",["return"]="Retornar",chapter="Capítulo",minigame="Jogo 2D"}
function Nav.install(Shell)
  function Shell:goHome()
    local doc=self.c:document()
    self:_setTab("node");self.screen=doc and "home" or "projects"
    if self.historyListDoc~=doc then self.historyListDoc=doc;self.historyListOffset=0 end
    self.homeOffset=doc and (self.historyListOffset or 0) or 0
    self.advanced=false;self.view=nil;self.markers={};self.inspectorRect=nil;self.storyStage:clear()
  end
  function Shell:showProjects()
    self:goHome();self.screen="projects";self.homeOffset=0
  end
  function Shell:_openItem(kind,id)
    if self.screen=="home" then self.historyListOffset=self.homeOffset end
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
  function Shell:_studioHome(r)
    self.view=nil;self.markers={};self.inspectorRect=nil;self.homeRect=r;self.homeRows={}
    local d=self.c:definition()
    local projects=self.screen=="projects" or not d
    self:_text(projects and "Seus projetos" or "História",r.x+18,r.y+10,"accent")
    self:_text(projects and "Abra ou crie um projeto." or "Selecione uma cena para editar a história.",r.x+18,r.y+31,"muted")
    local rows={}
    local function section(label)rows[#rows+1]={header=label}end
    if projects then
      section("PROJETOS")
      for _,id in ipairs(self.c.store and self.c.store:list() or {}) do local name=id
        rows[#rows+1]={key="project:"..name,title=name,sub="Projeto salvo",open=function()if self.c:open(name) then self:goHome()end end}
      end
      if d then
        local found=false
        for _,row in ipairs(rows) do
          if row.title==d.id then row.title=d.title;row.sub="Projeto atual";row.open=function()self:goHome()end;found=true end
        end
        if not found then rows[#rows+1]={key="project:"..d.id,title=d.title,sub="Projeto atual",open=function()self:goHome()end} end
      end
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
        rows[#rows+1]={key="node:"..name,title=name,sub=label..(n.text and " · "..n.text:gsub("\n"," ") or ""),asset=bg and bg.asset,open=function()self:_openItem("node",name)end,tag="Cena"}
      end
      if #ids==0 then rows[#rows+1]={title="Nenhuma cena",sub="Crie uma cena abaixo."}end
      if self.showExtensions then
      section("CENAS DE ANIMAÇÃO")
      local cinematics=keys(d.cinematics)
      for _,id in ipairs(cinematics) do local name=id;local s=d.scenes[name]
        rows[#rows+1]={key="scene:"..name,title=name,sub=#s.objects.." nós · composição cinematográfica",tag="Anim.",open=function()self:_openItem("scene",name)end}
      end
      if #cinematics==0 then rows[#rows+1]={title="Nenhuma cena de animação",sub="Use + Nova animação."}end
      section("ANIMAÇÕES DE SPRITES")
      rows[#rows+1]={title="+ Nova animação de sprites",sub="Criar uma sequência de quadros de um atlas",open=function()self:_newAnimation()end}
      local animations=keys(d.animations)
      for _,id in ipairs(animations) do local name=id;local a=d.animations[name]
        rows[#rows+1]={key="animation:"..name,title=name,sub="Animação de sprites",asset=a.asset,tag="Anim.",open=function()self:_openItem("animation",name)end}
      end
      section("MINIGAMES")
      local scenes=keys(d.scenes)
      local games=0
      for _,id in ipairs(scenes) do local name=id;local s=d.scenes[name]
        if not (d.cinematics and d.cinematics[name]) then
          games=games+1;rows[#rows+1]={key="scene:"..name,title=name,sub=tostring(#s.objects).." nós",tag="2D",open=function()self:_openItem("scene",name)end}
        end
      end
      if games==0 then rows[#rows+1]={title="Nenhum jogo 2D",sub="Use + Novo minigame."}end
      end
    end
    local top=r.y+60;local bottom=r.y+r.h-8
    -- Compute the final page from actual row heights (section headings are shorter).
    local available=math.max(51,bottom-top)
    local function height(row)return row.header and 27 or 51 end
    local used,maxOffset=0,#rows
    for i=#rows,1,-1 do
      local h=height(rows[i])
      if used+h>available then break end
      used=used+h;maxOffset=i-1
    end
    maxOffset=math.max(0,math.min(#rows-1,maxOffset))
    self.homeMaxOffset=maxOffset
    self.homeOffset=math.max(0,math.min(self.homeOffset or 0,maxOffset))
    if not projects then self.historyListOffset=self.homeOffset end
    if maxOffset>0 then
      self:_button(rect(r.x+r.w-84,r.y+9,32,28),"",function()self.homeOffset=math.max(0,self.homeOffset-3)end,false,"quiet","up")
      self:_button(rect(r.x+r.w-45,r.y+9,32,28),"",function()self.homeOffset=math.min(maxOffset,self.homeOffset+3)end,false,"quiet","down")
    end
    local y=top
    for i=self.homeOffset+1,#rows do
      local row=rows[i];local h=row.header and 27 or 51
      if y+h>bottom then break end
      if row.header then self:_text(row.header,r.x+18,y+5,"muted")
      else
        local rr=rect(r.x+18,y,r.w-44,h-5);self:_row(rr);local x=rr.x+12
        if row.asset and d then self:_assetThumb(d,row.asset,rect(rr.x+4,rr.y+3,70,40));x=rr.x+84
        elseif row.open then
          self:_icon(projects and "folder" or "scene",rr.x+14,rr.y+12,22,"accent");x=rr.x+48
        end
        self.g.setScissor(x,rr.y,math.max(1,rr.x+rr.w-x-40),rr.h)
        self:_text(row.title,x,rr.y+4);self:_text(row.sub,x,rr.y+23,"muted");self.g.setScissor()
        if row.open then
          if row.key then self.homeRows[row.key]=rr end
          self:_icon("forward",rr.x+rr.w-28,rr.y+14,17,"muted");self.hits[#self.hits+1]={r=rr,fn=row.open}
        end
      end
      y=y+h
    end
    self:_scrollbar(rect(r.x+r.w-16,top,5,bottom-top),self.homeOffset,maxOffset)
  end
end
return Nav
