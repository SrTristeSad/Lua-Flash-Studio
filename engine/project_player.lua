-- Reusable runtime for validated project manifests. Host owns platform callbacks.
local Project=require("engine.project")
local Resources=require("engine.resources")
local Renderer=require("engine.renderer")
local Camera=require("engine.camera")
local Stage=require("engine.novel_stage")
local Dialogue=require("engine.dialogue")
local Playback=require("engine.novel_playback")
local Theme=require("engine.novel_theme")
local Host=require("engine.game_host")
local Slots=require("engine.save_slots")
local Actions=require("engine.action_input")
local Bridge=require("engine.logic_bridge")
local Config=require("engine.scene_config")
local Controls=require("engine.virtual_controls")
local Audio=require("engine.audio")
local Locale=require("engine.localization")
local HUD=require("engine.project_ui")
local Bus=require("engine.events")
local Region=require("engine.activity_region")
local Cinematic=require("engine.cinematic_timeline")
local Player={}
Player.__index=Player
local automatic={branch=true,set=true,chapter=true,call=true,["return"]=true}
local function dim(v) assert(type(v)=="number" and v>=1 and v<=16384,"invalid viewport");return v end
local function cloneMap(t)
  local out={};for k,v in pairs(t or {}) do out[k]=v end;return out
end
local function newHost(self)
  local h=Host.new(self.services)
  for id,definition in pairs(self.project.manifest.games) do
    if definition==true then
      h:register(id,assert(self.factories[id],"missing trusted game factory: "..id))
    else
      local spec=definition
      h:register(id,function(context)
        local child=Player.new(self.project,{graphics=self.g,font=self.font,width=self.width,height=self.height,
          resources=self.resources,physics=self.physics,entryScene=spec.scene,
          factories=self.factories,storyCallDepth=self.storyCallDepth})
        local game={player=child}
        function game:update(dt)
          child:update(dt)
          if child.storyCall or (child.scene.logic and child.scene.logic.storyRequest) then return end
          if spec.cinematic then
            if child.cinematicTime>=child.cinematic.duration then context.finish(true) end
          else
            local value=child.scene.logic.variables[spec.result]
            if value~=nil then context.finish(value) end
          end
        end
        function game:draw() child:draw() end
        function game:resize(w,h) child:resize(w,h) end
        function game:close() child:close() end
        for _,event in ipairs({"keypressed","keyreleased","gamepadpressed","gamepadreleased","gamepadaxis","joystickremoved","focus","pointer","textinput","wheelmoved"}) do
          local name=event;game[name]=function(_,...)return child:dispatch(name,...) end
        end
        -- No implicit checkpoint for declarative scenes.
        return game
      end)
    end
  end
  return h
end
local function scoped(fs,id)
  local prefix="project_"..id.."_"
  return {read=function(p) return fs.read(prefix..p) end,
    write=function(p,b) return fs.write(prefix..p,b) end}
end
function Player:_wrap(text,width)
  local _,lines=self.font:getWrap(text,width);return lines
end
function Player:_audioSync(restoring)
  local n=self.story:node()
  local a=n.audio or {}
  if a.music~=nil then self.musicDirective=a.music end
  if not self.audio then return end
  if self.audioRevision==self.story.revision then return end
  self.audioRevision=self.story.revision
  self.audio:stop("voice")
  local music=a.music
  if restoring then music=self.musicDirective end
  if music==false then self.audio:stop("music")
  elseif music then self.audio:play("music",music.asset,{volume=music.volume,loop=music.loop}) end
  if a.voice then self.audio:play("voice",a.voice.asset,{volume=a.voice.volume}) end
  if a.effect and not restoring then self.audio:play("effects",a.effect.asset,{volume=a.effect.volume}) end
end
function Player:_line(n)
  return self.locale and self.locale:line(n) or n.text or ""
end
function Player:setLanguage(language)
  assert(self.locale and not self.closed,"localization unavailable")
  self.locale:setLanguage(language)
  if self.kind=="story" and not self.host.active and not self.mainMenu then self:_sync(true) elseif self.activity then self.activity.resized=true end
end
function Player:_sync(immediate)
  local n=self.story:node()
  self.stage:setView(n.view or {},immediate)
  self.dialogue:setText(n.kind=="say" and self:_line(n) or "",function(t,w) return self:_wrap(t,w) end,self.layout.bodyW,self.layout.maxLines)
  self.playback:resetTimer();self.choicePage=1
  self:_audioSync(false)
end
function Player:_settle(immediate)
  for _=1,100 do
    local n=self.story:node()
    if automatic[n.kind] or (n.kind=="choice" and #self.story:options()==0 and n.fallback) then
      assert(self.story:advance(),"invalid automatic story transition")
    elseif n.kind=="minigame" then
      if not self.host.active then self.host:start(n.scene,self.gameOptions) end
      if self.audio then self.audio:stop("voice");self.audio:stop("effects");self.audio:pause("music") end
      self.gameRevision=self.story.revision;self.gameNode=self.story.current
      self.host:dispatch("resize",self.width,self.height)
      return
    else self:_sync(immediate);return end
  end
  error("automatic story transition limit")
end
local function initStory(self,story,host)
  self.story=story;self.host=host
  self.stage=Stage.new(self.resources,self.project:catalog())
  self.stage:resize(self.width,self.height)
  self.dialogue=Dialogue.new(self.theme.speed);self.playback=Playback.new(1.2)
  self.layout=Dialogue.layout(self.width,self.height,self.font:getHeight())
  self.camera=Camera.new(self.width,self.height);self.choicePage=1
end
function Player.new(project,options)
  assert(type(options)=="table" and options.graphics and options.font,"graphics and font required")
  assert(getmetatable(project)==Project,"validated project required")
  local presentation=project:presentation()
  local self=setmetatable({project=project,g=options.graphics,font=options.font,
    resources=options.resources or Resources.new(options.graphics,options.resourceBudget),ownsResources=options.resources==nil,theme=Theme.new(options.theme or presentation.theme),
    factories=cloneMap(options.factories),services=options.services or {},gameOptions=options.gameOptions or {},physics=options.physics or (options.services or {}).physics,
    width=dim(options.width or 960),height=dim(options.height or 540),closed=false,events=Bus.new(),
    storyCallDepth=options.storyCallDepth or 0},Player)
  assert(type(self.storyCallDepth)=="number" and self.storyCallDepth%1==0 and self.storyCallDepth>=0 and self.storyCallDepth<=4,"story call depth limit")
  project:preflight(self.resources)
  local kind,entry
  if options.entryScene then kind="scene";entry=project:scene(options.entryScene)
  elseif options.storyStart then
    kind="story";entry=project:story()
    local n=assert(entry.nodes[options.storyStart],"unknown preview node")
    assert(n.kind=="say" or n.kind=="choice" or n.kind=="end" or n.kind=="minigame","preview requires visible node or minigame")
    entry.current=options.storyStart
  else kind,entry=project:openEntry() end
  self.kind=kind
  if kind=="story" then
    if presentation.translations then self.locale=Locale.new(presentation.translations,options.language or presentation.language,presentation.fallback) end
    local backend=options.audio or self.services.audio
    if backend then self.audio=Audio.new(project:audioFactory(backend)) end
    initStory(self,entry,newHost(self))
    if options.filesystem then self.slots=Slots.new(scoped(options.filesystem,project.manifest.id),project.manifest.id,options.slotCount or 3) end
    self.mainMenu=presentation.menu==true and not options.storyStart and not options.skipMenu
    local ok,err=true,nil
    if not self.mainMenu then ok,err=pcall(self._settle,self,true) end
    if not ok then pcall(self.host.close,self.host);pcall(self.stage.setView,self.stage,{},true);if self.audio then self.audio:stopAll() end;error(err,0) end
  else
    self.scene=entry
    self.cinematic=project.manifest.cinematics and project.manifest.cinematics[entry.id]
    if self.cinematic then self.cinematicTime=0;Cinematic.apply(entry,Cinematic.sample(self.cinematic,0)) end
    local cfg=project:sceneConfig(entry.id)
    -- Explicit trusted host overrides retain the old API.
    for k,v in pairs(options.scene or {}) do cfg[k]=v end
    Config.validate(project,entry,cfg)
    self.camera=Camera.new(dim(cfg.width or 640),dim(cfg.height or 360))
    if cfg.map then
      local map,a=project:map(cfg.map)
      self.map=map;self.atlas=self.resources:atlas(a.path,a.frameWidth,a.frameHeight)
    end
    self.actions=Actions.new(cfg.bindings or {})
    self.controls=Controls.new(cfg.controls or {})
    if cfg.ui then self.hud=HUD.new(entry,cfg.ui);self.hud.ui:resize(self.width,self.height) end
    Config.attachPhysics(project,entry,cfg,self.physics)
    if self.scene.logic then
      self.bridge=Bridge.new(self.scene.logic,self.actions,cfg.collisions)
      self.scene.logic:emit("start")
    end
  end
  self.renderer=Renderer.new(self.g,self.resources)
  return self
end
function Player.fromBytes(bytes,options) return Player.new(Project.decode(bytes),options) end
function Player:resize(w,h,font)
  assert(not self.closed)
  self.width=dim(w);self.height=dim(h);self.font=font or self.font
  if self.kind=="scene" then
    self.controls:reset();self.actions:reset();if self.hud then self.hud.ui:resize(w,h) end
    if self.storyCall then self.storyCall.player:resize(w,h,font) end
  end
  if self.kind=="story" then
    self.camera=Camera.new(w,h);self.stage:resize(w,h)
    self.layout=Dialogue.layout(w,h,self.font:getHeight())
    if self.host.active then if self.activity then self.activity.resized=true end;self.host:dispatch("resize",w,h) elseif not self.mainMenu then self:_sync(true) end
  end
end
-- Optional activity suspends the current dialogue and does not traverse a story link.
function Player:openActivity()
  if self.mainMenu then return false,"start the story first" end
  if self.closed or self.kind~="story" or self.host.active or self.historyView then return false,"activity unavailable" end
  local a=self.story:node().activity
  if not a then return false,"no activity here" end
  local run={spec=a,node=self.story.current,revision=self.story.revision,paused={}}
  local ok,err=pcall(function()
    self.host:start(a.game,self.gameOptions);self.host:dispatch("resize",self.width,self.height)
    if self.audio then
      for _,channel in ipairs({"music","voice","effects"}) do
        if not self.audio.paused[channel] then
          run.paused[#run.paused+1]=channel;self.audio:pause(channel)
        end
      end
    end
  end)
  if not ok then
    pcall(self.host.close,self.host)
    for _,ch in ipairs(run.paused) do pcall(self.audio.resume,self.audio,ch) end
    return false,tostring(err)
  end
  self.activity=run
  self.events:emit("activity.started",a.game)
  return true
end
function Player:_finishActivity(cancelled,result)
  local run=self.activity
  if not run then return false end
  self.activity=nil
  local ok,err=pcall(self.host.close,self.host)
  local same=self.story.current==run.node and self.story.revision==run.revision
  for _,ch in ipairs(run.paused) do
    local resumed,reason=pcall(self.audio.resume,self.audio,ch)
    if not resumed and ok then ok=false;err=reason end
  end
  if not same then return false,"story changed during activity" end
  if not cancelled and run.spec.resultVar then self.story.variables[run.spec.resultVar]=result end
  if run.resized then self:_sync(true) end
  self.events:emit(cancelled and "activity.cancelled" or "activity.finished",run.spec.game,result)
  if not ok then return false,tostring(err) end
  return true
end
function Player:cancelActivity()
  if self.closed then return false end
  return self:_finishActivity(true)
end
function Player:_activityRect()
  local a=not self.activity and self.story:node().activity
  return Region.rect(a and a.region,{x=0,y=0,w=self.width,h=self.height})
end
function Player:_activityButton(label)
  local a=not self.activity and self.story:node().activity
  if a and a.region and a.region.hidden then return end
  local r=self:_activityRect();local g=self.g
  g.setScissor(r.x,r.y,r.w,r.h);g.setColor(self.theme.button)
  g.rectangle("fill",r.x,r.y,r.w,r.h,5,5)
  g.setColor(self.theme.text);g.printf(label,r.x+3,r.y+4,math.max(1,r.w-6),"center")
  g.setScissor()
end
-- History is read-only, independent of rollback and save state.
function Player:openHistory()
  if self.mainMenu then return false end
  if self.closed or self.kind~="story" or self.host.active or self.historyView or self.mainMenu then return false end
  self.historyView={entries=self.playback:history(self.story,self.locale),page=1}
  self.historyView.index=math.max(1,#self.historyView.entries)
  return true
end
function Player:closeHistory()
  if not self.historyView then return false end
  self.historyView=nil;return true
end
function Player:_historyRect()
  return {x=8,y=8,w=math.min(88,math.max(1,self.width-16)),h=math.min(32,math.max(1,self.height-8))}
end
function Player:_historyLines()
  local h=self.historyView
  local entry=h.entries[h.index]
  local lines=entry and self:_wrap((entry.choice and "> " or entry.speaker~="" and entry.speaker..": " or "")..entry.text,math.max(1,self.width-48)) or {"No previous dialogue"}
  if #lines==0 then lines={""} end
  local line=math.max(1,self.font:getHeight()*1.3)
  local per=math.max(1,math.floor((self.height-110)/line))
  local pages=math.max(1,math.ceil(#lines/per))
  h.page=math.max(1,math.min(h.page,pages))
  return lines,per,pages,line
end
function Player:_historyStep(direction)
  local h=self.historyView
  local _,_,pages=self:_historyLines()
  if direction<0 then
    if h.page>1 then h.page=h.page-1
    elseif h.index>1 then h.index=h.index-1;h.page=math.huge;self:_historyLines() end
  else
    if h.page<pages then h.page=h.page+1
    elseif h.index<#h.entries then h.index=h.index+1;h.page=1 end
  end
end
function Player:_drawHistory()
  local g=self.g;local h=self.historyView
  local lines,per,pages,line=self:_historyLines()
  g.setScissor();g.setColor(.05,.06,.09,.98);g.rectangle("fill",0,0,self.width,self.height)
  g.setColor(self.theme.speaker);g.printf("History | "..math.min(h.index,#h.entries).."/"..#h.entries,12,12,math.max(1,self.width-24))
  g.setColor(self.theme.text)
  for i=(h.page-1)*per+1,math.min(#lines,h.page*per) do
    g.printf(lines[i],24,48+(i-(h.page-1)*per-1)*line,math.max(1,self.width-48))
  end
  g.printf("< Previous       "..h.page.."/"..pages.."       Next >",8,math.max(0,self.height-52),math.max(1,self.width-16),"center")
  g.printf("Close (Esc / F3)",8,math.max(0,self.height-24),math.max(1,self.width-16),"center")
end
function Player:advance()
  if self.closed or self.kind~="story" or self.host.active or self.historyView or self.mainMenu then return false end
  if self.playback:advance(self.story,self.dialogue) then self:_settle(false);return true end
  return false
end
function Player:choose(index)
  if self.closed or self.kind~="story" or self.host.active or self.historyView or self.mainMenu then return false end
  if self.story:choose(index) then self:_settle(false);return true end
  return false
end
-- A called narrative owns an isolated story session. The suspended scene is not rebuilt.
function Player:_openStoryCall(request)
  assert(self.kind=="scene" and self.scene.logic and not self.storyCall,"story call unavailable")
  if self.storyCallDepth>=4 then
    self.scene.logic:emit("story.failed");return false,"story call depth limit"
  end
  local ok,child=pcall(Player.new,self.project,{
    graphics=self.g,font=self.font,width=self.width,height=self.height,resources=self.resources,
    physics=self.physics,factories=self.factories,storyStart=request.target,skipMenu=true,
    storyCallDepth=self.storyCallDepth+1
  })
  if not ok then
    self.scene.logic:emit("story.failed");return false,tostring(child)
  end
  self.storyCall={player=child,request=request}
  self.controls:reset();self.actions:reset();if self.hud then self.hud.ui:reset() end
  self.events:emit("story.called",request.target)
  return true
end
function Player:_finishStoryCall(cancelled)
  local run=self.storyCall;if not run then return false end
  local child=run.player;local value
  if not cancelled and run.request.storyVar then value=child.story:getVariable(run.request.storyVar) end
  self.storyCall=nil;child:close()
  if value~=nil then self.scene.logic:setResult(run.request.resultVar,value) end
  self.scene.logic:emit(cancelled and "story.cancelled" or "story.returned")
  self.events:emit(cancelled and "story.cancelled" or "story.returned",run.request.target,value)
  return true
end
function Player:cancelStoryCall()
  if self.kind=="scene" then return self:_finishStoryCall(true) end
  -- Escape can reach a suspended game even when the outer player is a VN.
  if self.host and self.host.active then
    local game=self.host.active.game
    if game and game.player and game.player.cancelStoryCall then return game.player:cancelStoryCall() end
  end
  return false
end
function Player:update(dt)
  assert(not self.closed and type(dt)=="number" and dt>=0 and dt<math.huge)
  if self.kind=="scene" then
    if self.storyCall then
      local child=self.storyCall.player;child:update(dt)
      if not child.host.active and child.story:node().kind=="end" then self:_finishStoryCall(false) end
      return
    end
    local request=self.scene.logic and self.scene.logic:takeStoryRequest()
    if request then self:_openStoryCall(request);return end
    if self.cinematic then
      local delta=math.min(dt,self.cinematic.duration-self.cinematicTime)
      self.cinematicTime=self.cinematicTime+delta
      self.scene:update(delta);Cinematic.apply(self.scene,Cinematic.sample(self.cinematic,self.cinematicTime))
    else self.scene:update(dt) end
    if self.hud then self.hud:sync() end
    request=self.scene.logic and self.scene.logic:takeStoryRequest()
    if request then self:_openStoryCall(request) end
    return
  end
  if self.historyView or self.mainMenu then return end
  if self.host.active then
    self.host:update(dt)
    if self.activity then
      local run=self.host.active
      if run and run.done then return self:_finishActivity(false,run.value) end
      return
    end
    local done,result=self.host:takeResult()
    if done then
      assert(self.story.revision==self.gameRevision and self.story.current==self.gameNode,"story changed during independent game")
      assert(self.story:finishMinigame(result),"invalid game result")
      if self.audio then self.audio:resume("music") end
      self:_settle(false)
    end
  else
    self.stage:update(dt);self.dialogue:update(dt)
    if self.audio then self.audio:update() end
    if self.playback:update(dt,self.story,self.dialogue,self.audio and self.audio:isPlaying("voice") or false) then self:_settle(false) end
  end
end
-- Page by wrapped lines, not by number of options. Very long choices
-- span pages, retaining their original story index on every fragment.
function Player:_choices()
  local list=self.story:options()
  local l=self.layout
  local rows=math.max(1,l.maxLines)
  local pages={{}}
  local used=0
  local gutter=math.min(l.bodyW*.25,l.line*2)
  for _,o in ipairs(list) do
    local source=self.story:node().options[o.index]
    local text=self.locale and self.locale:text(source.textKey,o.text) or o.text
    local lines=self:_wrap(text,math.max(1,l.bodyW-gutter))
    if #lines==0 then lines={""} end
    local offset=1
    while offset<=#lines do
      if used>=rows then pages[#pages+1]={};used=0 end
      local page=pages[#pages]
      local take=math.min(rows-used,#lines-offset+1)
      local batch={}
      for j=offset,offset+take-1 do batch[#batch+1]=lines[j] end
      page[#page+1]={index=o.index,text=text,lines=batch,row=used,continued=offset>1,
        more=offset+take<=#lines,gutter=gutter}
      used=used+take;offset=offset+take
    end
  end
  self.choicePage=math.max(1,math.min(#pages,self.choicePage))
  return pages[self.choicePage],#pages
end
function Player:startStory()
  if self.closed or not self.mainMenu then return false end
  self.mainMenu=false
  local ok,err=pcall(self._settle,self,true)
  if not ok then
    pcall(self.host.close,self.host);pcall(self.stage.setView,self.stage,{},true)
    if self.audio then pcall(self.audio.stopAll,self.audio) end
    initStory(self,self.project:story(),newHost(self))
    self.audioRevision=nil;self.musicDirective=nil
    self.mainMenu=true;self.menuStatus=tostring(err);return false,self.menuStatus
  end
  return true
end
function Player:_menuButtons()
  local w=math.min(300,math.max(1,self.width-24));local h=math.min(48,math.max(1,self.height/7))
  local x=(self.width-w)/2;local y=self.height*.48
  return {start={x=x,y=y,w=w,h=h},load={x=x,y=y+h+10,w=w,h=h}}
end
function Player:_drawMenu()
  local g=self.g;g.setColor(self.theme.panel);g.rectangle("fill",0,0,self.width,self.height)
  g.setColor(self.theme.speaker);g.printf(self.project.manifest.title,12,self.height*.22,math.max(1,self.width-24),"center")
  local buttons=self:_menuButtons()
  for _,key in ipairs({"start","load"}) do
    local r=buttons[key]
    g.setColor(self.theme.button);g.rectangle("fill",r.x,r.y,r.w,r.h,self.theme.radius,self.theme.radius)
    g.setColor(self.theme.text);g.printf(key=="start" and "New game" or "Continue",r.x+2,r.y+math.max(0,(r.h-self.font:getHeight())/2),math.max(1,r.w-4),"center")
  end
  if self.menuStatus then g.setColor(self.theme.text);g.printf(self.menuStatus,8,self.height*.84,math.max(1,self.width-16),"center") end
end
function Player:draw()
  assert(not self.closed)
  if self.storyCall then return self.storyCall.player:draw() end
  local g,w,h=self.g,self.width,self.height
  g.push("all")
  local ok,err=pcall(function()
    g.origin();g.setScissor();g.setColor(1,1,1,1);g.setFont(self.font)
    if self.kind=="scene" then
      if self.map then
        g.push("all")
        local good,reason=pcall(function()
          local x,y,s=self.camera:viewport(w,h);g.setScissor(x,y,self.camera.width*s,self.camera.height*s)
          self.camera:apply(g,w,h);self.map:drawAtlas(g,self.camera,self.atlas)
        end)
        g.pop();if not good then error(reason,0) end
      end
      self.renderer:draw(self.scene,self.camera,w,h)
      for _,r in ipairs(self.controls:rects(w,h)) do
        g.setColor(.15,.2,.3,self.actions:down(r.action) and .95 or .65);g.rectangle("fill",r.x,r.y,r.w,r.h,6,6)
        g.setColor(1,1,1,1);g.printf(r.action,r.x,r.y+math.max(0,(r.h-self.font:getHeight())/2),r.w,"center")
      end
      if self.hud then self.hud.ui:draw(g) end
      return
    end
    if self.mainMenu then self:_drawMenu();return end
    if self.host.active then self.host:draw(g,w,h);if self.activity then self:_activityButton("Back / Esc") end;return end
    if self.historyView then self:_drawHistory();return end
    self.renderer:draw(self.stage.scene,self.camera,w,h)
    local n,l=self.story:node(),self.layout
    if n.activity then self:_activityButton(n.activity.label) end
    local hr=self:_historyRect();g.setColor(self.theme.button);g.rectangle("fill",hr.x,hr.y,hr.w,hr.h,5,5)
    g.setColor(self.theme.text);g.printf("History",hr.x,hr.y+4,hr.w,"center")
    g.setColor(self.theme.panel);g.rectangle("fill",l.x,l.y,l.w,l.h,self.theme.radius,self.theme.radius)
    g.setScissor(math.max(0,l.x),math.max(0,l.y),math.max(0,l.w),math.max(0,l.h))
    g.setColor(self.theme.speaker);g.printf(self.locale and self.locale:speaker(n) or n.speaker or "",l.bodyX,l.y+l.pad,l.bodyW)
    g.setColor(self.theme.text)
    if n.kind=="say" then
      g.printf(self.dialogue:visible(),l.bodyX,l.bodyY,l.bodyW)
      g.printf(">",l.bodyX,l.y+l.h-l.pad-l.line,l.bodyW,"right")
    elseif n.kind=="choice" then
      local list,pages=self:_choices()
      for i,o in ipairs(list) do
        local y=l.bodyY+o.row*l.line
        g.printf(i..".",l.bodyX,y,math.max(1,o.gutter))
        for j,line in ipairs(o.lines) do
          g.printf(line,l.bodyX+o.gutter,y+(j-1)*l.line,math.max(1,l.bodyW-o.gutter))
        end
      end
      if pages>1 then g.printf("<  "..self.choicePage.."/"..pages.."  >",l.bodyX,l.y+l.h-l.pad-l.line,l.bodyW,"center") end
    elseif n.kind=="end" then g.printf("Fim / End",l.bodyX,l.bodyY,l.bodyW) end
  end)
  g.pop();if not ok then error(err,0) end
end
function Player:dispatch(event,...)
  assert(not self.closed)
  local a,b,c,d,e=...
  if self.storyCall then
    if event=="keypressed" and a=="escape" then return self:_finishStoryCall(true) end
    return self.storyCall.player:dispatch(event,...)
  end
  if self.mainMenu then
    local buttons=self:_menuButtons()
    if (event=="keypressed" and a=="return") or (event=="pointer" and c=="down" and Region.hit(buttons.start,d,e)) then return self:startStory() end
    if (event=="keypressed" and a=="f9") or (event=="pointer" and c=="down" and Region.hit(buttons.load,d,e)) then
      if not self.slots then self.menuStatus="No save storage";return false end
      local ok,err=self:load(1);if not ok then self.menuStatus=tostring(err or "No saved game") end;return ok,err
    end
    return true
  end
  if self.historyView then
    if event=="keypressed" then
      if a=="escape" or a=="f3" then return self:closeHistory()
      elseif a=="left" or a=="up" then self:_historyStep(-1)
      elseif a=="right" or a=="down" then self:_historyStep(1) end
    elseif event=="wheelmoved" and b~=0 then self:_historyStep(b>0 and -1 or 1)
    elseif event=="pointer" and c=="down" then
      if e>=self.height-26 then return self:closeHistory()
      elseif e>=self.height-58 then self:_historyStep(d<self.width/2 and -1 or 1) end
    end
    return true
  end
  if self.kind=="story" and not self.host.active then
    if (event=="keypressed" and a=="f3") or (event=="pointer" and c=="down" and Region.hit(self:_historyRect(),d,e)) then return self:openHistory() end
  end
  if self.kind=="story" and (self.activity or (not self.host.active and self.story:node().activity)) then
    local r=self:_activityRect()
    if (event=="pointer" and c=="down" and d>=r.x and d<r.x+r.w and e>=r.y and e<r.y+r.h)
       or (event=="keypressed" and ((self.activity and a=="escape") or (not self.activity and a=="f2"))) then
      if self.activity then return self:cancelActivity() else return self:openActivity() end
    end
  end
  if self.kind=="story" and self.host.active then return self.host:dispatch(event,...) end
  if self.kind=="scene" then
    if event=="keypressed" then self.actions:key(a,true)
    elseif event=="keyreleased" then self.actions:key(a,false)
    elseif event=="gamepadpressed" then self.actions:gamepadButton(a,b,true)
    elseif event=="gamepadreleased" then self.actions:gamepadButton(a,b,false)
    elseif event=="gamepadaxis" then self.actions:gamepadAxis(a,b,c)
    elseif event=="joystickremoved" then self.actions:disconnect(a)
    elseif event=="focus" and not a then self.controls:reset();self.actions:reset();if self.hud then self.hud.ui:reset() end
    elseif event=="pointer" then
      if self.hud and self.hud.ui:pointer(a,b,c,d,e) then return true end
      self.controls:pointer(a,b,c,d,e,self.width,self.height)
      local values={}
      for _,r in ipairs(self.controls.buttons) do values[r.action]=self.controls:down(r.action) end
      self.actions:setVirtual(values)
      if a=="mouse" and (c=="down" or c=="up" or c=="cancel") then self.actions:mouseButton(b,c=="down") end
    end
    return
  end
  if event=="keypressed" then
    if a=="return" or a=="space" then return self:advance()
    elseif a=="left" and self.story:node().kind=="choice" then self.choicePage=self.choicePage-1;self:_choices()
    elseif a=="right" and self.story:node().kind=="choice" then self.choicePage=self.choicePage+1;self:_choices()
    elseif a=="f5" and self.slots then return self:save(1)
    elseif a=="f9" and self.slots then return self:load(1)
    elseif self.story:node().kind=="choice" then
      local i=tonumber(a)
      if i and i%1==0 then local o=self:_choices()[i];if o then return self:choose(o.index) end end
    end
  elseif event=="pointer" and c=="down" then
    if self.story:node().kind=="say" then return self:advance() end
    if self.story:node().kind=="choice" then
      local l=self.layout
      if d>=l.bodyX and d<l.bodyX+l.bodyW then
        if e>=l.bodyY and e<l.bodyY+l.maxLines*l.line then
          local row=math.floor((e-l.bodyY)/l.line)
          for _,o in ipairs(self:_choices()) do
            if row>=o.row and row<o.row+#o.lines then return self:choose(o.index) end
          end
        elseif e>=l.y+l.h-l.pad-l.line and e<l.y+l.h then
          self.choicePage=self.choicePage+(d<self.width/2 and -1 or 1);self:_choices()
        end
      end
    end
  end
end
function Player:_validatePresentation(d)
  for k in pairs(d) do if k~="music" then return false end end
  local m=d.music
  if m==false then return true end
  if type(m)~="table" then return false end
  for k in pairs(m) do if k~="asset" and k~="volume" and k~="loop" then return false end end
  if m.volume~=nil and (type(m.volume)~="number" or m.volume<0 or m.volume>1) then return false end
  if m.loop~=nil and type(m.loop)~="boolean" then return false end
  return pcall(self.project.asset,self.project,m.asset,"audio")
end
function Player:_legacyMusic()
  local music=false
  for _,h in ipairs(self.story.history) do
    local a=self.story.nodes[h.id].audio
    if a and a.music~=nil then music=a.music end
  end
  return music
end
function Player:save(index)
  assert(not self.closed and self.slots,"story saves unavailable")
  if self.activity then return false,"finish or cancel optional activity before saving" end
  if self.mainMenu then return false,"start the story first" end
  local success,ok,reason=pcall(function()
    local raw=self.host.active and self.host:checkpoint() or nil
    return self.slots:write(index,self.story,raw,{music=self.musicDirective or false},function(d) return self:_validatePresentation(d) end)
  end)
  if not success then return false,tostring(ok) end
  return ok,reason
end
function Player:inspectSlot(index)
  assert(not self.closed and self.slots,"story saves unavailable")
  return self.slots:inspect(index,self.story,function(d) return self:_validatePresentation(d) end)
end
function Player:load(index)
  assert(not self.closed and self.slots,"story saves unavailable")
  if self.activity then return false,"finish or cancel optional activity before loading" end
  if self.historyView then return false,"close history before loading" end
  -- Prepare independent story/host/stage; keep current state on failure.
  local candidate=setmetatable({},Player)
  for k,v in pairs(self) do candidate[k]=v end
  candidate.audio=nil;candidate.audioRevision=nil;candidate.stage=nil
  candidate.host=newHost(self);candidate.story=self.project:story()
  local ok,backup,resumed,presentation=self.slots:load(index,candidate.story,function(raw,id)
    return candidate.host:resume(raw,id,self.gameOptions)
  end,function(d) return self:_validatePresentation(d) end)
  if not ok then return false,backup end
  if resumed then candidate.host=resumed end
  candidate.musicDirective=presentation and presentation.music or candidate:_legacyMusic()
  if presentation and presentation.music==false then candidate.musicDirective=false end
  local prepared,err=pcall(function()
    initStory(candidate,candidate.story,candidate.host)
    candidate.playback:restoreSeen(candidate.story);candidate:_settle(true)
    -- Independent mixer; never stop the active mixer during preparation.
    if self.audio then
      local mixer=Audio.new(self.audio.factory)
      candidate.audio=mixer
      mixer.master=self.audio.master
      mixer.channels=cloneMap(self.audio.channels)
      mixer.maxEffects=self.audio.maxEffects
      if candidate.host.active then
        mixer:pause("music")
        local m=candidate.musicDirective
        if m then mixer:play("music",m.asset,{volume=m.volume,loop=m.loop}) end
      else candidate:_audioSync(true) end
    end
  end)
  if not prepared then
    pcall(candidate.host.close,candidate.host)
    if candidate.stage then pcall(candidate.stage.setView,candidate.stage,{},true) end
    if candidate.audio then pcall(candidate.audio.stopAll,candidate.audio) end
    return false,tostring(err)
  end
  local oldHost,oldStage,oldAudio=self.host,self.stage,self.audio
  for _,k in ipairs({"host","story","stage","dialogue","playback","layout","camera","choicePage","gameRevision","gameNode","musicDirective","audio","audioRevision"}) do self[k]=candidate[k] end
  -- Commit first, then attempt all cleanup. A cleanup error is a warning,
  -- not a claim that the already committed load was rolled back.
  local warning
  local function attempt(fn,obj,...)
    local ok,reason=pcall(fn,obj,...)
    if not ok and warning==nil then warning=tostring(reason) end
  end
  attempt(oldHost.close,oldHost)
  attempt(oldStage.setView,oldStage,{},true)
  if oldAudio then attempt(oldAudio.stopAll,oldAudio) end
  self.mainMenu=false;self.menuStatus=nil
  return true,backup,warning
end
function Player:close()
  if self.closed then return end
  self.closed=true
  local first
  local function attempt(fn,obj,...)
    local ok,err=pcall(fn,obj,...)
    if not ok and first==nil then first=tostring(err) end
  end
  if self.storyCall then attempt(self.storyCall.player.close,self.storyCall.player);self.storyCall=nil end
  if self.audio then attempt(self.audio.stopAll,self.audio) end
  if self.bridge then attempt(self.bridge.close,self.bridge) end
  if self.host then attempt(self.host.close,self.host) end
  if self.stage then attempt(self.stage.setView,self.stage,{},true) end
  if self.scene and self.scene.physics then attempt(self.scene.physics.close,self.scene.physics) end
  if self.ownsResources then attempt(self.resources.clear,self.resources) end
  if first then error(first,0) end
end
return Player
