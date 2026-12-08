local Core=require("engine.core")
local Narrative=require("engine.narrative")
local Camera=require("engine.camera")
local Input=require("engine.input")
local Session=require("engine.story_session")
local Slots=require("engine.save_slots")
local Audio=require("engine.audio")
local Locale=require("engine.localization")
local Playback=require("engine.novel_playback")
local Theme=require("engine.novel_theme")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Stage=require("engine.novel_stage")
local Dialogue=require("engine.dialogue")
local Assets=require("examples.novel_assets")
local Host=require("engine.game_host")
local Platform=require("examples.platform_runtime")
local host
local save,load
local engine,story,camera,input,session,stage,renderer,dialogue,font,layout
local message=""
local playback,locale,theme,audio,slots
local slot=1
local showHistory=false
local historyOffset=0
local syncedRevision
local function tr(key,literal) return locale:text(key,literal) end
local function view(expression,x,background)
  return {background=background or "room",actors={{id="sofia",expression=expression,x=x or .5,y=.8,height=.68}},duration=.35}
end
local function sync(immediate)
  local n=story:node()
  stage:setView(n.view or {},immediate)
  if syncedRevision~=story.revision then
    syncedRevision=story.revision
    audio:stop("voice")
    if n.kind=="say" then audio:play("effects","tap",{volume=.18}) end
  end
  playback:resetTimer()
  dialogue:setText(locale:line(n),function(text,width)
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
function love.load(args)
  for _,arg in ipairs(args or {}) do
    if arg=="--alpha-check" then require("examples.alpha_check").run();return end
    if arg=="--editor" then require("editor.launcher").install(args);return end
    if arg=="--project" or arg=="--project-demo" or arg=="--alpha-demo" then require("examples.project_launcher").install(args);return end
  end
  love.window.setTitle("Lua-Flash Studio | Core 0.9.20")
  engine=Core.new();input=Input.new()
  host=Host.new({physics=love.physics,save=function() return save() end,load=function() return load() end,status=function() return message end});host:register("challenge",Platform.new)
  engine:scene("intro");engine:scene("challenge");engine:load("intro")
  local resources=Resources.new(love.graphics)
  stage=Stage.new(resources,Assets.register(resources,love.graphics,love.image))
  renderer=Renderer.new(love.graphics,resources)
  theme=Theme.new()
  dialogue=Dialogue.new(theme.speed)
  locale=Locale.new({
    pt={intro="Olá! Quer criar uma história?",talk="Conversar",leave="Sair",yes="Vamos experimentar um desafio no jardim!",win="Você venceu!",lose="Tente novamente outro dia.",bye="Até logo!",save="Salvar",load="Carregar",history="Histórico",close="Fechar",choice="Escolha",challenge="Minijogo demonstrativo",victory="Vitória",defeat="Derrota",finish="Fim da demonstração.",reveal="Toque para revelar",next="Continuar >",saved="Progresso salvo.",loaded="Progresso carregado.",recovered="Backup recuperado.",failed="Falha ao salvar.",missing="Save inválido ou inexistente."},
    en={intro="Hello! Want to create a story?",talk="Talk",leave="Leave",yes="Let's try a challenge in the garden!",win="You won!",lose="Try again another day.",bye="See you!",save="Save",load="Load",history="History",close="Close",choice="Choose",challenge="Demo minigame",victory="Win",defeat="Lose",finish="End of demo.",reveal="Tap to reveal",next="Continue >",saved="Progress saved.",loaded="Progress loaded.",recovered="Backup recovered.",failed="Save failed.",missing="Invalid or missing save."}
  },"pt","pt")
  playback=Playback.new(1.2)
  -- A quiet original generated notification sound; real files use the same mixer API.
  local sound=love.sound.newSoundData(1102,22050,16,1)
  for i=0,sound:getSampleCount()-1 do
    sound:setSample(i,math.sin(2*math.pi*660*i/22050)*.2*(1-i/sound:getSampleCount()))
  end
  audio=Audio.new(function(id)
    assert(id=="tap","unknown demo audio asset")
    return love.audio.newSource(sound)
  end)
  slots=Slots.new(love.filesystem,"demo-v1",3)
  story=Narrative.new({
    intro={kind="say",speaker="Sofia",text="Olá! Quer criar uma história?",textKey="intro",next="choice",view=view("default")},
    choice={kind="choice",options={{text="Conversar",textKey="talk",next="yes",set={affinity=10}},{text="Sair",textKey="leave",next="no"}},view=view("default")},
    yes={kind="say",speaker="Sofia",text="Vamos experimentar um desafio no jardim!",textKey="yes",next="check",view=view("animated",.65,"garden")},
    check={kind="branch",when={var="affinity",op="ge",value=10},yes="challenge",no="no"},
    challenge={kind="minigame",scene="challenge",resultVar="won",next="result"},
    result={kind="branch",when={var="won",op="eq",value=true},yes="win",no="lose"},
    win={kind="say",speaker="Sofia",text="Você venceu!",textKey="win",next="finish",view=view("rigged",.35,"garden")},
    lose={kind="say",speaker="Sofia",text="Tente novamente outro dia.",textKey="lose",next="finish",view=view("serious",.65,"garden")},
    no={kind="say",speaker="Sofia",text="Até logo!",textKey="bye",next="finish",view=view("serious")},
    finish={kind="end",view={background="room",actors={}}}
  },"intro",{affinity=0})
  session=Session.new(engine,story)
  resize(love.graphics.getDimensions());sync(true)
end
function love.resize(w,h)
  if stage and w>0 and h>0 then
    if session.active then host:dispatch("resize",w,h) else resize(w,h);sync(true) end
  end
end
local function settle(immediate,resumed)
  for i=1,100 do
    local n=story:node()
    if n.kind=="branch" or n.kind=="set" or n.kind=="chapter" or n.kind=="call" or n.kind=="return" or (n.kind=="choice" and #story:options()==0 and n.fallback) then
      if not story:advance() then break end
    elseif n.kind=="minigame" then
      if session:begin() then
        input:reset();audio:stop("voice")
        local ok,err=true,nil
        if resumed then host=resumed;resumed=nil
        else ok,err=pcall(host.start,host,n.scene,{language=locale.language}) end
        if not ok then session:cancel();message=tostring(err) end
      end
      if not session.active then sync(immediate) end
      return
    else sync(immediate);return end
  end
  message="Limite de transições automáticas atingido."
end
local function selectOption(i)
  if session.active then
    return
  else
    local option=story:options()[i]
    if option then story:choose(option.index);settle() end
  end
end
local function nextLine()
  if not session.active and not showHistory and playback:advance(story,dialogue) then settle() end
end
save=function()
  local success,ok=pcall(function()
    local checkpoint=session.active and host:checkpoint() or nil
    return slots:write(slot,story,checkpoint)
  end)
  message=success and ok and tr("saved") or tr("failed")
  return success and ok
end
load=function()
  local ok,backup,resumed=slots:load(slot,story,function(raw,id)
    return host:resume(raw,id,{language=locale.language})
  end)
  message=ok and tr(backup and "recovered" or "loaded") or tr("missing")
  if ok then
    if session.active then host:close();session:cancel() end
    input:reset();showHistory=false
    playback:restoreSeen(story);playback:setMode("manual");syncedRevision=nil
    resize(love.graphics.getDimensions());settle(true,resumed)
  end
  return ok
end
local function toggleAuto() playback:setMode(playback.mode=="auto" and "manual" or "auto") end
local function toggleSkip() playback:setMode(playback.mode=="skipSeen" and "manual" or "skipSeen") end
local function toggleLanguage()
  locale:setLanguage(locale.language=="pt" and "en" or "pt");message="";sync(true)
end
local function toggleHistory()
  showHistory=not showHistory;historyOffset=0;playback:resetTimer()
end
function love.update(dt)
  if session.active then
    host:update(dt)
    local done,result=host:takeResult()
    if done then
      input:reset()
      assert(session:finish(result),"cannot return to narrative")
      resize(love.graphics.getDimensions());settle()
    end
    return
  end
  engine:update(dt)
  stage:update(dt);audio:update()
  if not showHistory and not session.active then
    dialogue:update(dt)
    if playback:update(dt,story,dialogue,audio:isPlaying("voice")) then settle() end
  end
end
function love.keypressed(key)
  if session.active then host:dispatch("keypressed",key);return end
  if not input:key(key,true) then return end
  if key=="h" then toggleHistory();return end
  if showHistory then
    if key=="up" then historyOffset=math.min(historyOffset+1,math.max(0,#playback:history(story,locale)-1))
    elseif key=="down" then historyOffset=math.max(0,historyOffset-1)
    elseif key=="escape" then toggleHistory() end
    return
  end
  if key=="space" or key=="return" then nextLine()
  elseif key=="1" or key=="2" then selectOption(tonumber(key))
  elseif key=="f5" then save()
  elseif key=="f9" then load()
  elseif key=="a" then toggleAuto()
  elseif key=="s" then toggleSkip()
  elseif key=="l" then toggleLanguage()
  elseif key=="tab" then slot=slot%3+1 end
end
local function controls()
  local w=love.graphics.getWidth()
  local labels={
    {tr("save"),save},{tr("load"),load},{"Slot "..slot,function() slot=slot%3+1 end},
    {"Auto "..(playback.mode=="auto" and "ON" or "OFF"),toggleAuto},
    {"Skip "..(playback.mode=="skipSeen" and "ON" or "OFF"),toggleSkip},
    {tr("history"),toggleHistory},{locale.language:upper(),toggleLanguage}
  }
  local cols=w<600 and 4 or 7
  local bw=(w-16-(cols-1)*4)/cols
  local out={}
  for i,v in ipairs(labels) do
    if not session.active or i>=6 then
      out[#out+1]={x=8+((i-1)%cols)*(bw+4),y=8+math.floor((i-1)/cols)*36,w=bw,h=32,text=v[1],action=v[2]}
    end
  end
  return out
end
local function inside(r,x,y)
  return x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h
end
local function drawButton(r,text)
  love.graphics.setColor(theme.button);love.graphics.rectangle("fill",r.x,r.y,r.w,r.h,6,6)
  love.graphics.setColor(theme.text);love.graphics.printf(text,r.x,r.y+(r.h-font:getHeight())/2,r.w,"center")
end
local function choices()
  if session.active then return {{text=tr("victory")},{text=tr("defeat")}} end
  local list=story:options()
  for _,o in ipairs(list) do local original=story:node().options[o.index];o.text=locale:text(original.textKey,o.text) end
  return list
end
local function choiceRect(i)
  local l=layout
  return {x=l.bodyX,y=l.bodyY+(i-1)*(l.line+8),w=l.bodyW,h=l.line+5}
end
function love.draw()
  local w,h=love.graphics.getDimensions()
  love.graphics.clear(.10,.08,.16)
  if session.active then
    love.graphics.push("all")
    local ok,err=pcall(host.draw,host,love.graphics,w,h)
    love.graphics.pop()
    if not ok then error(err,0) end
    return
  end
  renderer:draw(stage.scene,camera,w,h)
  love.graphics.setFont(font)
  for _,r in ipairs(controls()) do drawButton(r,r.text) end
  love.graphics.setColor(theme.text);love.graphics.printf(message,8,w<600 and 82 or 46,w-16,"center")
  local p=layout
  love.graphics.setColor(theme.panel);love.graphics.rectangle("fill",p.x,p.y,p.w,p.h,theme.radius,theme.radius)
  local n=story:node()
  love.graphics.setColor(theme.speaker)
  local title=session.active and tr("challenge") or (n.speaker and locale:speaker(n) or (n.kind=="choice" and tr("choice") or "Lua-Flash"))
  love.graphics.printf(title,p.bodyX,p.y+p.pad,p.bodyW)
  love.graphics.setColor(theme.text)
  if session.active or n.kind=="choice" then
    for i,v in ipairs(choices()) do drawButton(choiceRect(i),i..". "..v.text) end
  elseif n.kind=="say" then
    love.graphics.printf(dialogue:visible(),p.bodyX,p.bodyY,p.bodyW)
    love.graphics.printf(dialogue:complete() and tr("next") or tr("reveal"),p.bodyX,p.y+p.h-p.pad-p.line,p.bodyW,"right")
  else love.graphics.printf(tr("finish"),p.bodyX,p.bodyY,p.bodyW) end
  if showHistory then
    love.graphics.setColor(theme.panel);love.graphics.rectangle("fill",8,8,w-16,h-16,8,8)
    drawButton({x=16,y=16,w=w-32,h=36},tr("close"))
    local list=playback:history(story,locale)
    local y=64
    for i=#list-historyOffset,1,-1 do
      local entry=list[i]
      local text=(entry.speaker~="" and entry.speaker..": " or "")..entry.text
      local _,lines=font:getWrap(text,w-40)
      local height=#lines*(font:getHeight()+2)+10
      if y+height>h-58 then break end
      love.graphics.setColor(theme.text);love.graphics.printf(text,20,y,w-40)
      y=y+height
    end
    drawButton({x=16,y=h-48,w=(w-40)/2,h=32},"<")
    drawButton({x=24+(w-40)/2,y=h-48,w=(w-40)/2,h=32},">")
  end
end
local function pointer(source,id,x,y)
  local w,h=love.graphics.getDimensions()
  if session.active then host:dispatch("pointer",source,id,"down",x,y,w,h);return end
  input:pointer(source,id,"down",x,y,camera,w,h)
  if showHistory then
    if y>=16 and y<52 then toggleHistory()
    elseif y>=h-48 and y<h-16 then
      if x<w/2 then historyOffset=math.min(historyOffset+1,math.max(0,#playback:history(story,locale)-1))
      else historyOffset=math.max(0,historyOffset-1) end
    end
    return
  end
  for _,r in ipairs(controls()) do if inside(r,x,y) then r.action();return end end
  if session.active or story:node().kind=="choice" then
    for i in ipairs(choices()) do if inside(choiceRect(i),x,y) then selectOption(i);return end end
  elseif inside(layout,x,y) then nextLine() end
end
function love.mousepressed(x,y,button,istouch)
  if istouch then return end
  if session.active or button==1 then pointer("mouse",button,x,y) end
end
local function routePointer(source,id,phase,x,y)
  local w,h=love.graphics.getDimensions()
  if session.active then host:dispatch("pointer",source,id,phase,x,y,w,h)
  else input:pointer(source,id,phase,x,y,camera,w,h) end
end
function love.mousereleased(x,y,button,istouch)
  if not istouch then routePointer("mouse",button,"up",x,y) end
end
function love.mousemoved(x,y,dx,dy,istouch)
  if session.active and not istouch then host:dispatch("mousemoved",x,y,dx,dy) end
end
function love.touchpressed(id,x,y) pointer("touch",id,x,y) end
function love.touchreleased(id,x,y) routePointer("touch",id,"up",x,y) end
function love.touchmoved(id,x,y) routePointer("touch",id,"move",x,y) end
function love.keyreleased(key)
  if session.active then host:dispatch("keyreleased",key) else input:key(key,false) end
end
function love.gamepadpressed(joystick,button)
  if session.active then host:dispatch("gamepadpressed",joystick,button) end
end
function love.gamepadreleased(joystick,button)
  if session.active then host:dispatch("gamepadreleased",joystick,button) end
end
function love.gamepadaxis(joystick,axis,value)
  if session.active then host:dispatch("gamepadaxis",joystick,axis,value) end
end
function love.joystickremoved(joystick)
  if session.active then host:dispatch("joystickremoved",joystick) end
end
function love.wheelmoved(x,y)
  if session.active then host:dispatch("wheelmoved",x,y) end
end
function love.textinput(text)
  if session.active then host:dispatch("textinput",text) end
end
function love.focus(focused)
  if not focused then input:reset() end
  if session.active then host:dispatch("focus",focused) end
end
