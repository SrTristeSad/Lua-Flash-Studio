-- Separate authoring workspaces. Existing controller owns all changes.
local Story=require("editor.story_commands")
local M={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function keys(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local function label(s,r,text,color)
  s.g.setScissor(r.x,r.y,r.w,r.h);s:_text(text,r.x+5,r.y+4,color);s.g.setScissor()
end
local function ordered(d)
  local list,seen={},{}
  if not d.story then return list end
  local queue={d.story.start};seen[d.story.start]=true
  local i=1
  while i<=#queue do
    local id=queue[i];i=i+1;list[#list+1]=id
    for _,l in ipairs(Story.storyLinks(d,id)) do if not seen[l.target] then seen[l.target]=true;queue[#queue+1]=l.target end end
  end
  for _,id in ipairs(keys(d.story.nodes)) do if not seen[id] then list[#list+1]=id end end
  return list
end
function M.install(Shell)
  function Shell:_studioHeader()
    local w=self.width;local d=self.c:definition();local doc=self.c:document()
    self:_fill(rect(0,0,w,36),"bar")
    self:_button(rect(5,4,76,28),"Projetos",function()self:goHome();self.screen="projects"end,self.screen=="projects")
    if d then
      self:_button(rect(85,4,75,28),"Projeto",function()self:goHome()end,self.screen=="home")
      label(self,rect(166,4,math.max(1,w-355),28),d.title..(doc:isDirty() and " *" or ""),"text")
      self:_button(rect(w-177,4,75,28),"Salvar",function()self.c:save()end)
      self:_button(rect(w-97,4,92,28),"Jogar  >",function()self:_preview()end,true)
    else label(self,rect(90,4,w-95,28),"Lua-Flash Studio","accent") end
  end
  function Shell:_homeNavigation(r,projects)
    local side=math.min(210,math.floor(r.w*.28))
    self:_fill(rect(r.x,r.y,side,r.h),"panel")
    self:_text(projects and "PROJETOS" or "PROJETO",r.x+10,r.y+10,"muted")
    local y=r.y+35
    local function item(title,fn,active)
      self:_button(rect(r.x+7,y,side-14,30),title,fn,active);y=y+34
    end
    if projects then
      item("+ Nova visual novel",function()self:_createProject()end,true)
      item("+ Novo jogo 2D",function()self:_new("scene")end)
      if self.c:document() then item("Voltar ao projeto",function()self:goHome()end) end
    else
      local category=self.homeCategory or "story";self.homeCategory=category
      for _,v in ipairs({{"story","História"},{"cinematic","Animações"},{"sprites","Sprites"},{"games","Jogos 2D"}}) do
        local key=v[1];item(v[2],function()self.homeCategory=key;self.homeOffset=0 end,category==key)
      end
      y=y+10
      local creates={story=function()self:_createSceneFromHome()end,cinematic=function()self:_createCinematicFromHome()end,sprites=function()self:_newAnimation()end,games=function()self:_createGameFromHome()end}
      local titles={story="+ Nova cena",cinematic="+ Nova animação",sprites="+ Nova sequência",games="+ Novo jogo 2D"}
      item(titles[category],creates[category],true)
      item("Recursos",function()self:_selectWorkspace("asset")end)
      item("Tema da história",function()self:_selectWorkspace("node");self.storyMode="theme"end)
    end
    return rect(r.x+side+3,r.y,r.w-side-3,r.h)
  end
  function Shell:_narrativeWorkspace(r)
    local d=self.c:definition();local side=math.min(200,math.floor(r.w*.25))
    self.storyNavRect=rect(r.x,r.y,side,r.h)
    self:_fill(self.storyNavRect,"panel")
    self:_text("HISTÓRIA",r.x+10,r.y+9,"accent")
    local tabs={{"stage","Cena"},{"graph","Rotas"},{"links","Conexões"},{"cast","Elenco"},{"theme","Tema"}}
    local bw=(side-16)/2
    for i,t in ipairs(tabs) do
      local mode=t[1];local col=(i-1)%2;local row=math.floor((i-1)/2)
      self:_button(rect(r.x+5+col*(bw+5),r.y+30+row*26,bw,24),t[2],function()
        self.storyMode=mode;self.storyPicker=nil
        if mode=="graph" then self.graphFocus=true elseif mode=="cast" then self.castOffset=0 end
      end,self.storyMode==mode)
    end
    self:_button(rect(r.x+10+bw,r.y+82,bw,24),"Animar",function()self.animate=not self.animate end,self.animate)
    self:_fill(rect(r.x,r.y+110,side,26),"bar")
    self:_text("Cenas",r.x+8,r.y+116,"muted")
    self:_button(rect(r.x+side-35,r.y+112,29,22),"+",function()self:_createSceneFromHome()end)
    local rows=ordered(d);local count=math.max(0,math.floor((r.h-204)/25))
    self.storyNavOffset=math.max(0,math.min(self.storyNavOffset or 0,math.max(0,#rows-count)))
    local kinds={say="Fala",choice="Escolha",["end"]="Fim",branch="Condição",minigame="Cena"}
    for i=self.storyNavOffset+1,math.min(#rows,self.storyNavOffset+count) do
      local id=rows[i];local rr=rect(r.x+4,r.y+140+(i-self.storyNavOffset-1)*25,side-8,24)
      local n=d.story.nodes[id];local selected=self.c.selection.kind=="node" and self.c.selection.id==id
      if selected then self:_fill(rr,"selected") end
      label(self,rr,(kinds[n.kind] or n.kind).."  ·  "..id,selected and "text" or "muted")
      self.hits[#self.hits+1]={r=rr,fn=function()self.c:select("node",id);self.storyMode="stage";self.storyPicker=nil end}
    end
    self:_button(rect(r.x+5,r.y+r.h-60,side-10,26),"Testar cena",function()self:_preview(true)end)
    self:_button(rect(r.x+5,r.y+r.h-30,side-10,26),"Propriedades",function()self.advanced=not self.advanced end,self.advanced)
    local ins=self.advanced and math.min(232,math.floor(r.w*.25)) or 0
    self.browser=nil;self.inspectorRect=nil
    local stage=rect(r.x+side+3,r.y,r.w-side-ins-(ins>0 and 6 or 3),r.h)
    self:_viewport(stage)
    if ins>0 then self:_inspector(rect(r.x+r.w-ins,r.y,ins,r.h)) end
    self.workspaceRect=stage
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
