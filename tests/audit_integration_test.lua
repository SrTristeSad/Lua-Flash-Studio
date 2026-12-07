local Project=require("engine.project")
local Player=require("engine.project_player")
local Dialogue=require("engine.dialogue")
local Sync=require("engine.net_sync")
local Loop=require("engine.net_loopback")
local function layout(w,h)
 local l=Dialogue.layout(w,h,18)
 assert(l.x>=0 and l.y>=0 and l.w>0 and l.h>0 and l.bodyW>0 and l.maxLines>=1)
end
layout(320,180);layout(180,320);layout(16,12);layout(1,1)
local def={version=1,id="audit",title="Audit",entry={kind="story"},games={mini=true},
 assets={song={kind="audio",path="assets/song.ogg"}},
 story={start="a",nodes={a={kind="say",text="Olá",audio={music={asset="song",volume=.4}},next="b"},
 b={kind="say",text="Next",next="mini"},mini={kind="minigame",scene="mini",resultVar="won",next="end"},["end"]={kind="end"}}}}
local disk,created={},{}
local p=Player.new(Project.new(def),{graphics={},font={getHeight=function()return 14 end,getWrap=function(_,t)return #t,{t}end},
 filesystem={read=function(k)return disk[k]end,write=function(k,v)disk[k]=v;return true end},
 audio={newSource=function(path)
  local s={path=path}
  function s:setVolume(v) self.gain=v end
  function s:setLooping() end
  function s:play() self.playing=true end
  function s:stop() self.playing=false end
  function s:pause() self.playing=false end
  function s:isPlaying() return self.playing==true end
  created[#created+1]=s;return s
 end},factories={mini=function(c)
  return {saveVersion=1,snapshot=function()return {}end,restore=function()end,update=function() c.finish(false) end}
 end}})
p:advance();assert(p:advance() and p.story.current=="b")
assert(p:save(1));assert(p:load(1) and p.story.current=="b" and created[#created].playing and created[#created].gain==.4)
p:advance();assert(p:advance() and p.host.active and not created[#created].playing)
assert(p:save(1));assert(p:load(1) and p.host.active and not created[#created].playing)
p:update(.01);assert(p.story.current=="end" and created[#created].playing and p.story.variables.won==false)
p:close()
def.story.nodes.a.text=string.char(255);assert(not pcall(Project.new,def))
local pos=0
local server=Sync.server({snapshot=function()return {x=pos}end,validateInput=function(_,c)return c.dx==1 end,input=function()pos=pos+1 end})
local clients,ids={},{}
for i=1,32 do
 local a,b=Loop.pair(64)
 ids[i]=assert(server:attach(b));local c=Sync.client(function(s)return type(s.x)=="number"end);c:connect(a);assert(c:poll()==1);clients[i]=c
end
for i=1,32 do for _=1,20 do assert(clients[i]:input({dx=1})) end end
server:poll();assert(pos==512);server:poll();assert(pos==640)
server:publish()
for _,c in ipairs(clients) do assert(c:poll()==1 and c:snapshot().x==640) end
-- Stop consuming one client; a full queue must not disconnect healthy peers.
for i=1,65 do
 server:publish()
 for j=2,32 do assert(clients[j]:poll()==1) end
end
assert(not server.peers[ids[1]] and #server.order==31)
for _,c in ipairs(clients) do c:close() end
server:poll();assert(#server.order==0);server:close()
print("Audit: inherited music, game resume, UTF-8, small viewport and 32-peer load passed")
