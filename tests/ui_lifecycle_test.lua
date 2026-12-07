local UI=require("engine.ui")
local Host=require("engine.game_host")
local Audio=require("engine.audio")
local ui=UI.new()
local clicks=0
ui:add("panel",{kind="panel",x=.1,y=.2,w=.8,h=.5})
ui:add("button",{kind="button",parent="panel",x=.5,w=.5,h=.5,text="OK",onClick=function() clicks=clicks+1 end})
ui:add("bar",{kind="bar",parent="panel",y=.6,h=.3,value=.5})
ui:resize(1000,600)
local x,y,w,h=ui:rect("button")
assert(x==500 and y==120 and w==400 and h==150)
assert(ui:pointer("touch",1,"down",600,200))
assert(ui:pointer("touch",1,"up",600,200) and clicks==1)
ui:pointer("touch",1,"down",600,200);ui:pointer("touch",1,"up",0,0);assert(clicks==1)
ui:pointer("touch",1,"down",600,200);ui:resize(500,300);assert(not ui:pointer("touch",1,"up",300,100))
ui.nodes.panel.visible=false;assert(not ui:pointer("touch",1,"down",300,100))
ui.nodes.panel.visible=true;ui.nodes.panel.enabled=false;assert(not ui:pointer("touch",1,"down",300,100))
ui.nodes.panel.enabled=true
ui:setValue("bar",.25);assert(not pcall(ui.setValue,ui,"bar",2))
local depth,rects=0,0
local g={push=function() depth=depth+1 end,pop=function() depth=depth-1 end,
 origin=function() end,setScissor=function() end,setColor=function() end,rectangle=function() rects=rects+1 end,
 getFont=function() return {getHeight=function() return 12 end} end,printf=function() end}
ui:draw(g);assert(depth==0 and rects==4)
local hst=Host.new()
local updates,draws,pauses,resumes=0,0,0,0
hst:register("game",function() return {update=function() updates=updates+1 end,draw=function() draws=draws+1 end,
 pause=function() pauses=pauses+1 end,resume=function() resumes=resumes+1 end} end)
hst:start("game");assert(hst:setPaused(true));assert(not hst:setPaused(true))
hst:update(1);hst:draw({},1,1);assert(updates==0 and draws==1 and pauses==1)
assert(hst:setPaused(false));hst:update(1);assert(updates==1 and resumes==1);hst:close()
local mixer=Audio.new(function()
 local s={}
 function s:setVolume() end
 function s:setLooping() end
 function s:isPlaying() return self.playing==true end
 function s:play() self.playing=true end
 function s:pause() self.playing=false end
 function s:stop() self.playing=false end
 return s
end)
local music=mixer:play("music","m")
mixer:pause("music");mixer:update();assert(#mixer.tracks==1 and not music:isPlaying())
assert(mixer:play("music","m")==music)
local voice=mixer:play("voice","v");assert(voice:isPlaying())
mixer:pause();local effect=mixer:play("effects","e");assert(not effect:isPlaying())
mixer:resume("music");assert(music:isPlaying() and not voice:isPlaying())
mixer:resume();assert(voice:isPlaying() and effect:isPlaying())
mixer:stopAll();assert(#mixer.tracks==0)
print("Responsive UI, capture, host lifecycle and audio pause tests passed")
