local Core=require("engine.core")
local Narrative=require("engine.narrative")
local engine,story
function love.load()
  love.window.setTitle("Lua-Flash Studio | Core 0.1")
  engine=Core.new()
  local scene=engine:scene("intro")
  scene:add("character")
  engine:load("intro")
  story=Narrative.new({
    intro={kind="say",speaker="Sofia",text="Ola! Bem-vindo ao Lua-Flash.",next="choice"},
    choice={kind="choice",options={{text="1. Conversar",next="yes",set={affinity=10}},{text="2. Sair",next="no"}}},
    yes={kind="say",speaker="Sofia",text="Vamos criar uma historia!",next="finish"},
    no={kind="say",speaker="Sofia",text="Ate logo!",next="finish"},
    finish={kind="end"}
  },"intro")
end
function love.update(dt) engine:update(dt) end
function love.keypressed(key)
  if key=="space" or key=="return" then story:advance()
  elseif key=="1" or key=="2" then story:choose(tonumber(key)) end
end
function love.draw()
  local w,h=love.graphics.getDimensions()
  love.graphics.clear(0.10,0.08,0.16)
  love.graphics.setColor(0.85,0.8,1)
  love.graphics.printf("Lua-Flash Studio | Core experimental",20,20,w-40,"center")
  local node=story:node()
  love.graphics.setColor(0.20,0.16,0.29)
  love.graphics.rectangle("fill",16,h*.55,w-32,h*.4,8,8)
  love.graphics.setColor(1,1,1)
  if node.kind=="say" then
    love.graphics.printf((node.speaker or "").."\n\n"..node.text,32,h*.6,w-64)
    love.graphics.printf("Enter / Espaco",32,h*.85,w-64)
  elseif node.kind=="choice" then
    for i,v in ipairs(node.options) do love.graphics.printf(v.text,32,h*.6+(i-1)*30,w-64) end
  else love.graphics.printf("Fim da demonstracao.",32,h*.65,w-64) end
end
function love.mousepressed(x,y,button)
  if button~=1 then return end
  local _,h=love.graphics.getDimensions()
  if story:node().kind=="choice" then
    local i=math.floor((y-h*.6)/30)+1
    if i>=1 and i<=#story:node().options then story:choose(i) end
  else story:advance() end
end
