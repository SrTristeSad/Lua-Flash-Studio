local Core=require("engine.core")
local Narrative=require("engine.narrative")
local Camera=require("engine.camera")
local Input=require("engine.input")
local Session=require("engine.story_session")
local Save=require("engine.story_save")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Stage=require("engine.novel_stage")
local Dialogue=require("engine.dialogue")
local Assets=require("examples.novel_assets")
local engine,story,camera,input,session,stage,renderer,dialogue,font,layout
local message=""
local function view(expression,x,background)
  return {background=background or "room",actors={{id="sofia",expression=expression,x=x or .5,y=.8,height=.68}},duration=.35}
end
local function sync(immediate)
  local n=story:node()
  stage:setView(n.view or {},immediate)
  dialogue:setText(n.text or "",function(text,width)
    local _,lines=font:getWrap(text,width);return lines
  end,layout.bodyW,layout.maxLines)
end
local function resize(w,h)
  if w<=0 or h<=0 then return end
  camera=Camera.new(w,h);stage:resize(w,h)
  font=love.graphics.newFont(math.max(13,math.min(24,math.floor(math.min(w,h)*.035))))
  love.graphics.setFont(font)
  layout=Dialogue.layout(w,h,font:getHeight())
end
function love.load()
  love.window.setTitle("Lua-Flash Studio | Core 0.4")
  engine=Core.new();input=Input.new()
  engine:scene("intro");engine:scene("challenge");engine:load("intro")
  local resources=Resources.new(love.graphics)
  stage=Stage.new(resources,Assets.register(resources,love.graphics,love.image))
  renderer=Renderer.new(love.graphics,resources)
  dialogue=Dialogue.new(45)
  story=Narrative.new({
    intro={kind="say",speaker="Sofia",text="Olá! Quer criar uma história?",next="choice",view=view("default")},
    choice={kind="choice",options={{text="Conversar",next="yes",set={affinity=10}},{text="Sair",next="no"}},view=view("default")},
    yes={kind="say",speaker="Sofia",text="Vamos experimentar um desafio no jardim!",next="check",view=view("animated",.65,"garden")},
    check={kind="branch",when={var="affinity",op="ge",value=10},yes="challenge",no="no"},
    challenge={kind="minigame",scene="challenge",resultVar="won",next="result"},
    result={kind="branch",when={var="won",op="eq",value=true},yes="win",no="lose"},
    win={kind="say",speaker="Sofia",text="Você venceu!",next="finish",view=view("default",.35,"garden")},
    lose={kind="say",speaker="Sofia",text="Tente novamente outro dia.",next="finish",view=view("serious",.65,"garden")},
    no={kind="say",speaker="Sofia",text="Até logo!",next="finish",view=view("serious")},
    finish={kind="end",view={background="room",actors={}}}
  },"intro",{affinity=0})
  session=Session.new(engine,story)
  resize(love.graphics.getDimensions());sync(true)
end
function love.resize(w,h)
  if stage and w>0 and h>0 then resize(w,h);sync(true) end
end
local function settle(immediate)
  for i=1,100 do
    local n=story:node()
    if n.kind=="branch" or n.kind=="set" or (n.kind=="choice" and #story:options()==0 and n.fallback) then story:advance()
    elseif n.kind=="minigame" then session:begin();sync(immediate);return
    else sync(immediate);return end
  end
  message="Limite de transições automáticas atingido."
end
local function selectOption(i)
  if session.active then
    if i==1 or i==2 then session:finish(i==1);settle() end
  else
    local option=story:options()[i]
    if option then story:choose(option.index);settle() end
  end
end
local function nextLine()
  if not session.active and story:node().kind=="say" and dialogue:advance() then
    story:advance();settle()
  end
end
local function save()
  if session.active then return end
  local ok=Save.write(love.filesystem,"demo","demo-v1",story)
  message=ok and "Progresso salvo." or "Falha ao salvar."
end
local function load()
  if session.active then return end
  local ok=Save.load(love.filesystem,"demo","demo-v1",story)
  message=ok and "Progresso carregado." or "Save inválido ou inexistente."
  if ok then settle(true) end
end
function love.update(dt) engine:update(dt);stage:update(dt);dialogue:update(dt) end
function love.keypressed(key)
  if not input:key(key,true) then return end
  if key=="space" or key=="return" then nextLine()
  elseif key=="1" or key=="2" then selectOption(tonumber(key))
  elseif key=="f5" then save()
  elseif key=="f9" then load() end
end
local function buttonRects()
  local w=love.graphics.getWidth()
  local bw=math.min(130,(w-24)/2)
  return {x=8,y=8,w=bw,h=36},{x=16+bw,y=8,w=bw,h=36}
end
local function inside(r,x,y)
  return x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h
end
local function drawButton(r,text)
  love.graphics.setColor(.11,.09,.18,.94);love.graphics.rectangle("fill",r.x,r.y,r.w,r.h,6,6)
  love.graphics.setColor(1,1,1);love.graphics.printf(text,r.x,r.y+(r.h-font:getHeight())/2,r.w,"center")
end
local function choices()
  if session.active then return {{text="Vitória"},{text="Derrota"}} end
  return story:options()
end
local function choiceRect(i)
  local l=layout
  return {x=l.bodyX,y=l.bodyY+(i-1)*(l.line+8),w=l.bodyW,h=l.line+5}
end
function love.draw()
  local w,h=love.graphics.getDimensions()
  love.graphics.clear(.10,.08,.16)
  renderer:draw(stage.scene,camera,w,h)
  love.graphics.setFont(font)
  local s,l=buttonRects()
  if not session.active then drawButton(s,"Salvar");drawButton(l,"Carregar") end
  love.graphics.setColor(1,1,1);love.graphics.printf(message,8,50,w-16,"center")
  local p=layout
  love.graphics.setColor(.10,.08,.17,.94);love.graphics.rectangle("fill",p.x,p.y,p.w,p.h,12,12)
  local n=story:node()
  love.graphics.setColor(.85,.75,1)
  local title=session.active and "Minijogo demonstrativo" or (n.speaker or (n.kind=="choice" and "Escolha" or "Lua-Flash"))
  love.graphics.printf(title,p.bodyX,p.y+p.pad,p.bodyW)
  love.graphics.setColor(1,1,1)
  if session.active or n.kind=="choice" then
    for i,v in ipairs(choices()) do drawButton(choiceRect(i),i..". "..v.text) end
  elseif n.kind=="say" then
    love.graphics.printf(dialogue:visible(),p.bodyX,p.bodyY,p.bodyW)
    love.graphics.printf(dialogue:complete() and "Continuar  >" or "Toque para revelar",p.bodyX,p.y+p.h-p.pad-p.line,p.bodyW,"right")
  else love.graphics.printf("Fim da demonstração.",p.bodyX,p.bodyY,p.bodyW) end
end
local function pointer(source,id,x,y)
  local w,h=love.graphics.getDimensions()
  input:pointer(source,id,"down",x,y,camera,w,h)
  local s,l=buttonRects()
  if not session.active and inside(s,x,y) then save();return end
  if not session.active and inside(l,x,y) then load();return end
  if session.active or story:node().kind=="choice" then
    for i in ipairs(choices()) do if inside(choiceRect(i),x,y) then selectOption(i);return end end
  elseif inside(layout,x,y) then nextLine() end
end
function love.mousepressed(x,y,button,istouch)
  if button==1 and not istouch then pointer("mouse",button,x,y) end
end
function love.mousereleased(x,y,button,istouch)
  if not istouch then local w,h=love.graphics.getDimensions();input:pointer("mouse",button,"up",x,y,camera,w,h) end
end
function love.touchpressed(id,x,y) pointer("touch",id,x,y) end
function love.touchreleased(id,x,y)
  local w,h=love.graphics.getDimensions();input:pointer("touch",id,"up",x,y,camera,w,h)
end
function love.keyreleased(key) input:key(key,false) end
function love.focus(focused) if not focused then input:reset() end end
