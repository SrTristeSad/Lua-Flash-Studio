-- Visual asset library and a two-field dialogue form; controller owns all mutations.
local Buffer=require("editor.text_buffer")
local L={}
local function rect(x,y,w,h)return {x=x,y=y,w=w,h=h}end
local function sorted(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local kinds={image="Imagem",atlas="Atlas",audio="Áudio"}
function L.install(Shell)
  function Shell:_dialogueForm(id,append)
    local doc=self.c:document();local n=self.c:definition().story.nodes[id]
    if n.kind~="say" and n.kind~="end" then self.c.status="Selecione uma fala ou final.";return end
    local form={doc=doc,revision=doc.revision,node=id,append=append or n.kind=="end",
      speaker=Buffer.new(n.speaker or "",256),body=Buffer.new(append and "" or n.text or "",65536),field="body"}
    self.dialogueForm=form;self.storyDrag=nil
  end
  function Shell:_choiceForm(id)
    local doc=self.c:document();local n=self.c:definition().story.nodes[id]
    if n.kind~="say" and n.kind~="end" then return end
    self.dialogueForm={doc=doc,revision=doc.revision,node=id,kind="choices",
      speaker=Buffer.new("Continuar",256),body=Buffer.new("Outro caminho",256),field="speaker"}
    self.storyDrag=nil
  end
  function Shell:_commitDialogue()
    local f=self.dialogueForm
    if not f then return false end
    if self.c:document()~=f.doc or f.doc.revision~=f.revision then
      self.dialogueForm=nil;self.c.status="A cena mudou durante a edição.";return false
    end
    local n=self.c:definition().story.nodes[f.node]
    local ok
    if f.kind=="choices" then
      if not f.speaker.value:match("%S") or not f.body.value:match("%S") then
        self.c.status="Preencha as duas escolhas.";return false
      end
      ok=self.c:command(n.kind=="say" and "insertChoices" or "branchEnding",f.node,f.speaker.value,f.body.value)
    elseif f.append then ok=self.c:command("appendDialogue",f.node,f.speaker.value,f.body.value)
    else ok=self.c:command("patchNode",f.node,{speaker=f.speaker.value,text=f.body.value}) end
    if ok then
      self.dialogueForm=nil
      if (f.append or f.kind=="choices") and n.kind=="say" then self.c:select("node",self.c:definition().story.nodes[f.node].next) end
      if f.kind=="choices" then self.storyMode="stage";self.advanced=false end
    end
    return ok
  end
  function Shell:_dialogueKey(key,ctrl)
    local f=self.dialogueForm;local b=f[f.field]
    if key=="escape" then self.dialogueForm=nil
    elseif key=="tab" then f.field=f.field=="speaker" and "body" or "speaker"
    elseif key=="return" and ctrl then self:_commitDialogue()
    elseif key=="return" then
      if f.kind=="choices" then if f.field=="speaker" then f.field="body" else self:_commitDialogue() end
      elseif f.field=="body" then Buffer.insert(b,"\n") else f.field="body" end
    elseif ctrl and key=="a" then Buffer.key(b,"all")
    elseif ctrl and key=="c" and b.all and self.options.setClipboard then self.options.setClipboard(b.value)
    elseif ctrl and key=="v" and self.options.getClipboard then self:_dialogueInput(self.options.getClipboard())
    elseif key=="left" or key=="right" or key=="home" or key=="end" or key=="backspace" or key=="delete" then Buffer.key(b,key) end
  end
  function Shell:_dialogueInput(text)
    local f=self.dialogueForm
    if f.field=="speaker" or f.kind=="choices" then text=text:gsub("[\r\n]"," ") end
    local ok,err=pcall(Buffer.insert,f[f.field],text);if not ok then self.c.status=tostring(err) end
  end
  function Shell:_dialogueOverlay(stage)
    local f=self.dialogueForm;local g=self.g
    if f.doc~=self.c:document() or f.revision~=f.doc.revision then self.dialogueForm=nil;return end
    self.hits={}
    g.setColor(0,0,0,.55);g.rectangle("fill",0,0,self.width,self.height)
    local choices=f.kind=="choices"
    local w=math.min(640,self.width-32);local h=math.min(choices and 236 or 360,self.height-32)
    local r=rect((self.width-w)/2,(self.height-h)/2,w,h)
    self:_fill(r,"bar")
    self:_text(choices and "Criar escolhas" or f.append and "Nova fala" or "Editar fala",r.x+16,r.y+12,"accent")
    self:_text(choices and "Primeira escolha" or "Personagem que fala",r.x+16,r.y+37,"muted")
    self:_text(choices and "Segunda escolha" or "Diálogo",r.x+16,r.y+105,"muted")
    local sr=rect(r.x+16,r.y+57,w-32,36);local br=rect(r.x+16,r.y+125,w-32,choices and 36 or h-181)
    local function field(name,rr,multi)
      local b=f[name];local focus=f.field==name
      self:_fill(rr,focus and "selected" or "bg")
      g.setScissor(rr.x+2,rr.y+2,rr.w-4,rr.h-4)
      local before=b.value:sub(1,b.cursor)
      local value=focus and before.."|"..b.value:sub(b.cursor+1) or b.value
      if multi then
        local _,lines=self.font:getWrap(value,rr.w-16)
        local _,prev=self.font:getWrap(before.."|",rr.w-16)
        local count=math.max(1,math.floor((rr.h-10)/self.font:getHeight()))
        local first=focus and math.max(1,#prev-count+1) or 1
        for i=first,math.min(#lines,first+count-1) do self:_text(lines[i],rr.x+8,rr.y+5+(i-first)*self.font:getHeight(),b.all and "accent" or "text") end
      else
        self:_text(value,rr.x+8-(focus and math.max(0,self.font:getWidth(before)-rr.w+18) or 0),rr.y+10,b.all and "accent" or "text")
      end
      g.setScissor()
      self.hits[#self.hits+1]={r=rr,fn=function()f.field=name end}
    end
    field("speaker",sr,false);field("body",br,not choices)
    local bw=(w-40)/2
    self:_button(rect(r.x+16,r.y+h-43,bw,32),"Cancelar",function()self.dialogueForm=nil end)
    self:_button(rect(r.x+24+bw,r.y+h-43,bw,32),choices and "Criar escolhas" or "Aplicar (Ctrl+Enter)",function()self:_commitDialogue()end,true)
  end
  function Shell:_libraryView(r)
    self.view=nil;self.markers={};self.inspectorRect=nil;self.libraryRect=r
    local d=self.c:definition();if not d then return end
    local filter=self.libraryFilter or "all"
    self:_text("Biblioteca de recursos",r.x+16,r.y+8,"accent")
    self:_text("Arraste arquivos para importar. Clique para ver detalhes.",r.x+16,r.y+29,"muted")
    local tabs={{"all","Todos"},{"image","Imagens"},{"atlas","Atlas"},{"audio","Áudio"}}
    local bw=(r.w-44)/4
    for i,t in ipairs(tabs) do local key=t[1];self:_button(rect(r.x+16+(i-1)*(bw+4),r.y+52,bw,28),t[2],function()self.libraryFilter=key;self.libraryOffset=0 end,filter==key) end
    local ids={}
    for _,id in ipairs(sorted(d.assets)) do if filter=="all" or d.assets[id].kind==filter then ids[#ids+1]=id end end
    local cols=math.max(1,math.floor((r.w-20)/142));local tw=(r.w-20)/cols
    local rows=math.max(1,math.floor((r.h-94)/111));local count=cols*rows
    self.libraryOffset=math.max(0,math.min(self.libraryOffset or 0,math.max(0,math.ceil(#ids/cols)-rows)))
    if #ids==0 then self:_text("Nenhum recurso nesta categoria.",r.x+16,r.y+101,"muted");return end
    for i=self.libraryOffset*cols+1,math.min(#ids,self.libraryOffset*cols+count) do
      local name=ids[i];local a=d.assets[name];local k=i-self.libraryOffset*cols-1
      local rr=rect(r.x+10+(k%cols)*tw,r.y+88+math.floor(k/cols)*111,tw-6,105)
      self:_fill(rr,"panel")
      local thumb=rect(rr.x+5,rr.y+4,rr.w-10,65)
      self:_fill(thumb,"bg")
      if a.kind~="audio" then self:_assetThumb(d,name,thumb)
      else self.g.setColor(.7,.6,.9,1);self.g.printf("♪",thumb.x,thumb.y+22,thumb.w,"center") end
      self.g.setScissor(rr.x+4,rr.y+70,rr.w-8,34)
      self:_text(name,rr.x+6,rr.y+72);self:_text(kinds[a.kind] or a.kind,rr.x+6,rr.y+88,"muted");self.g.setScissor()
      self.hits[#self.hits+1]={r=rr,fn=function()
        self.c:select("asset",name)
        self:_choose(name,{
          {title="Renomear",sub=a.path,fn=function()
            self:_prompt("Novo ID",name,function(v)if self.c:command("renameAsset",name,v) then self.c:select("asset",v) end end)
          end},
          {title="Remover do projeto",sub="Protege recursos em uso; mantém arquivo no disco",fn=function()
            self:_prompt("Digite REMOVER para confirmar","",function(v)if v=="REMOVER" then self.c:command("removeAsset",name)end end)
          end}
        })
      end}
    end
  end
end
return L
