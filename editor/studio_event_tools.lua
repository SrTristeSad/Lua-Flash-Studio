-- Contextual choices for the existing visual event system.
local Story=require("editor.story_commands")
local M={}
local function sorted(t)local a={};for k in pairs(t or {}) do a[#a+1]=k end;table.sort(a);return a end
local labels={set="Definir variável",add="Somar à variável",emit="Disparar evento",enable="Ativar / desativar nó",transform="Alterar transformação",play="Reproduzir sprite",call_story="Chamar cena narrativa"}
local properties={{"x","Posição X"},{"y","Posição Y"},{"rotation","Rotação (rad)"},{"scaleX","Escala X"},{"scaleY","Escala Y"}}
function M.install(Shell)
  function Shell:_chooseOptions(title,options,apply)
    local items={}
    for _,v in ipairs(options) do local key=v[1];items[#items+1]={title=v[2],sub=v[3],fn=function()apply(key)end} end
    self:_choose(title,items)
  end
  function Shell:_chooseEvent(apply,old)
    local d=self.c:definition();local s=d.scenes[self.c.sceneId];local cfg=s.config or {}
    local options={{"start","Ao iniciar cena"},{"update","A cada atualização"},{"story.returned","Ao retornar da narrativa"},{"story.cancelled","Ao cancelar narrativa"},{"story.failed","Se chamada falhar"}}
    for _,key in ipairs(sorted(cfg.bindings)) do
      options[#options+1]={"input.pressed:"..key,"Pressionar: "..key}
      options[#options+1]={"input.released:"..key,"Soltar: "..key}
    end
    local seen={}
    for _,v in ipairs(cfg.collisions or {}) do
      if not seen[v.event] then options[#options+1]={v.event,"Colisão: "..v.event};seen[v.event]=true end
    end
    local items={}
    for _,v in ipairs(options) do local key=v[1];items[#items+1]={title=v[2],sub=key,fn=function()apply(key)end} end
    items[#items+1]={title="Evento personalizado",sub="Nome definido pelo criador",fn=function()self:_prompt("Nome do evento",old or "custom",apply)end}
    self:_choose("Quando executar?",items)
  end
  function Shell:_chooseLogicNode(op,apply)
    local d=self.c:definition();local s=d.scenes[self.c.sceneId];local items={}
    for _,o in ipairs(s.objects) do
      local id=o.id
      local body=s.config and s.config.bodies and s.config.bodies[id]
      if (op~="play" or o.sprite and o.sprite.animation) and (op~="transform" or not body) then
        items[#items+1]={title=id,sub=o.sprite and o.sprite.asset or "Node2D",asset=o.sprite and o.sprite.asset,fn=function()apply(id)end}
      end
    end
    self:_choose("Escolher nó",items,"Nenhum nó compatível com esta ação.")
  end
  function Shell:_chooseVariable(apply,old)
    local d=self.c:definition();local s=d.scenes[self.c.sceneId];local items={}
    for _,key in ipairs(sorted(s.logic and s.logic.variables)) do local id=key
      items[#items+1]={title=id,sub=tostring(s.logic.variables[id]),fn=function()apply(id)end}
    end
    items[#items+1]={title="+ Outra variável",sub="Nome novo ou definido por evento",fn=function()self:_prompt("Nome da variável",old or "score",apply)end}
    self:_choose("Escolher variável",items)
  end
  function Shell:_chooseScalar(apply,old,numeric)
    if numeric then self:_prompt("Número",old or 1,function(v)apply(assert(tonumber(v),"número inválido"))end);return end
    self:_chooseOptions("Tipo de valor",{{"number","Número"},{"true","Verdadeiro"},{"false","Falso"},{"text","Texto"}},function(kind)
      if kind=="true" or kind=="false" then apply(kind=="true")
      elseif kind=="number" then self:_prompt("Número",type(old)=="number" and old or 0,function(v)apply(assert(tonumber(v),"número inválido"))end)
      else self:_prompt("Texto",type(old)=="string" and old or "",apply) end
    end)
  end
  function Shell:_actionPrompt(apply,old)
    local items={}
    for _,op in ipairs({"set","add","emit","enable","transform","play","call_story"}) do local key=op
      items[#items+1]={title=labels[key],sub=key,fn=function()self:_editAction(key,apply,old and old.op==key and old or nil)end}
    end
    self:_choose("Adicionar / editar ação",items)
  end
  function Shell:_editAction(op,apply,old)
    if op=="set" or op=="add" then
      self:_chooseVariable(function(var)
        self:_chooseScalar(function(value)apply({op=op,var=var,value=value})end,old and old.value,op=="add")
      end,old and old.var)
    elseif op=="emit" then
      self:_prompt("Nome do evento",old and old.event or "custom",function(event)apply({op=op,event=event})end)
    elseif op=="call_story" then self:_chooseStoryCall(apply,old)
    else self:_chooseLogicNode(op,function(id)
      if op=="enable" then
        self:_chooseOptions("Estado do nó",{{"on","Ativado"},{"off","Desativado"}},function(v)apply({op=op,object=id,value=v=="on"})end)
      elseif op=="transform" then
        self:_chooseOptions("Propriedade",properties,function(property)
          self:_prompt("Valor",old and old.value or 0,function(v)apply({op=op,object=id,property=property,value=assert(tonumber(v))})end)
        end)
      else
        local d=self.c:definition();local s=d.scenes[self.c.sceneId];local anim
        for _,o in ipairs(s.objects) do if o.id==id then anim=d.animations[o.sprite.animation];break end end
        local options={};for _,clip in ipairs(sorted(anim.clips)) do options[#options+1]={clip,clip} end
        self:_chooseOptions("Sequência do sprite",options,function(clip)apply({op=op,object=id,clip=clip})end)
      end
    end) end
  end
  function Shell:_actionLabel(a)
    return (labels[a.op] or a.op).." · "..(a.var or a.object or a.target or a.event or "")
  end
  function Shell:_conditionPrompt(apply)
    self:_chooseVariable(function(var)
      self:_chooseOptions("Comparação",{{"eq","Igual"},{"ne","Diferente"},{"lt","Menor"},{"le","Menor ou igual"},{"gt","Maior"},{"ge","Maior ou igual"}},function(op)
        self:_chooseScalar(function(v)apply({var=var,op=op,value=v})end,nil,op~="eq" and op~="ne")
      end)
    end)
  end
end
return M
