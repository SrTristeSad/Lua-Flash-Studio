local Core=require("engine.core")
local Narrative=require("engine.narrative")
local Camera=require("engine.camera")
local Input=require("engine.input")
local Session=require("engine.story_session")
local Save=require("engine.story_save")
local engine,story,camera,input,session
local message=""
function love.load()
  love.window.setTitle("Lua-Flash Studio | Core 0.3")
  engine=Core.new();camera=Camera.new(960,540);input=Input.new()
  engine:scene("intro"):add("character")
  engine:scene("challenge")
  engine:load("intro")
  story=Narrative.new({
    intro={kind="say",speaker="Sofia",text="Olá! Quer criar uma história?",next="choice"},
    choice={kind="choice",options={{text="Conversar",next="yes",set={affinity=10}},{text="Sair",next="no"}}},
    yes={kind="say",speaker="Sofia",text="Vamos experimentar um desafio!",next="check"},
    check={kind="branch",when={var="affinity",op="ge",value=10},yes="challenge",no="no"},
    challenge={kind="minigame",scene="challenge",resultVar="won",next="result"},
    result={kind="branch",when={var="won",op="eq",value=true},yes="win",no="lose"},
    win={kind="say",speaker="Sofia",text="Você venceu!",next="finish"},
    lose={kind="say",speaker="Sofia",text="Tente novamente outro dia.",next="finish"},
    no={kind="say",speaker="Sofia",text="Até logo!",next="finish"},
    finish={kind="end"}
  },"intro",{affinity=0})
  session=Session.new(engine,story)
end
local function settle()
  for i=1,100 do
    local n=story:node()
    if n.kind=="branch" or n.kind=="set" then story:advance()
    elseif n.kind=="minigame" then session:begin();return
    else return end
  end
  message="Limite de transições automáticas atingido."
end
local function selectOption(i)
  if session.active then
    if i==1 or i==2 then session:finish(i==1);settle() end
  else
    local choice=story:options()[i]
    if choice then story:choose(choice.index);settle() end
  end
end
local function nextLine()
  if not session.active then story:advance();settle() end
end
function love.update(dt) engine:update(dt) end
function love.keypressed(key)
  if not input:key(key,true) then return end
  if key=="space" or key=="return" then nextLine()
  elseif key=="1" or key=="2" then selectOption(tonumber(key))
  elseif not session.active and key=="f5" then
    local ok=Save.write(love.filesystem,"demo","demo-v1",story)
    message=ok and "Progresso salvo." or "Falha ao salvar."
  elseif not session.active and key=="f9" then
    local ok=Save.load(love.filesystem,"demo","demo-v1",story)
    message=ok and "Progresso carregado." or "Save inválido ou inexistente."
    if ok then settle() end
  end
end
function love.draw()
  local w,h=love.graphics.getDimensions()
  love.graphics.clear(0.10,0.08,0.16)
  love.graphics.setColor(0.85,0.8,1)
  love.graphics.printf("Lua-Flash Studio | Core 0.3",20,20,w-40,"center")
  love.graphics.printf(message,20,50,w-40,"center")
  local node=story:node()
  love.graphics.setColor(0.20,0.16,0.29)
  love.graphics.rectangle("fill",16,h*.55,w-32,h*.4,8,8)
  love.graphics.setColor(1,1,1)
  if session.active then
    love.graphics.printf("Minijogo demonstrativo",32,h*.56,w-64)
    love.graphics.printf("1. Vitória",32,h*.65,w-64)
    love.graphics.printf("2. Derrota",32,h*.65+30,w-64)
  elseif node.kind=="say" then
    love.graphics.printf((node.speaker or "").."\n\n"..node.text,32,h*.6,w-64)
    love.graphics.printf("Enter / Espaço",32,h*.85,w-64)
  elseif node.kind=="choice" then
    for i,v in ipairs(story:options()) do love.graphics.printf(i..". "..v.text,32,h*.65+(i-1)*30,w-64) end
  else love.graphics.printf("Fim da demonstração.",32,h*.65,w-64) end
  if not session.active then love.graphics.printf("F5 Salvar | F9 Carregar",20,h-20,w-40,"center") end
end
local function pointer(source,id,x,y)
  local w,h=love.graphics.getDimensions()
  input:pointer(source,id,"down",x,y,camera,w,h)
  if x<16 or x>w-16 or y<h*.55 or y>h*.95 then return end
  if session.active or story:node().kind=="choice" then
    local i=math.floor((y-h*.65)/30)+1
    selectOption(i)
  else nextLine() end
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
