local Project=require("engine.project")
local Player=require("engine.project_player")
local disk={}
local reject=false
local made={}
local def={version=1,id="candidate",title="Candidate",entry={kind="story"},
 assets={music={kind="audio",path="assets/music.ogg"}},
 story={start="a",nodes={a={kind="say",text="Hi",audio={music={asset="music"}},next="b"},
 b={kind="choice",options={{text="One",next="end"},{text="A B C D E F G H I J K L",next="other"}}},
 ["end"]={kind="end"},other={kind="end"}}}}
local font={getHeight=function()return 14 end,getWrap=function(_,t)
 if t=="A B C D E F G H I J K L" then return 10,{"A B","C D","E F","G H","I J","K L"} end
 return #t,{t}
end}
local p=Player.new(Project.new(def),{graphics={},font=font,width=160,height=120,
 filesystem={read=function(k)return disk[k]end,write=function(k,v)disk[k]=v;return true end},
 audio={newSource=function()
   if reject then error("backend unavailable") end
   local s={}
   function s:setVolume(v) self.gain=v end
   function s:setLooping() end
   function s:play() self.playing=true end
   function s:stop() self.playing=false end
   function s:isPlaying()return self.playing==true end
   made[#made+1]=s;return s
 end}})
assert(p:save(1) and p:inspectSlot(1).status=="ready")
p:advance();assert(p:advance() and p.story.current=="b")
local oldStory,oldStage,oldAudio=p.story,p.stage,p.audio
reject=true
local ok,err=p:load(1)
assert(not ok and err and p.story==oldStory and p.stage==oldStage and p.audio==oldAudio and made[1].playing)
reject=false
p.audio:setVolume("master",.3)
assert(p:load(1) and p.story.current=="a" and not made[1].playing and made[2].playing and made[2].gain==.3)
p:advance();assert(p:advance())
local first,pages=p:_choices();assert(pages>=2 and first[1].index==1)
local total=0
for i=1,pages do
 p.choicePage=i
 local page=p:_choices();local used=0
 for _,o in ipairs(page) do
  assert(o.row==used);used=used+#o.lines
  if o.index==2 then total=total+#o.lines end
 end
 assert(used<=p.layout.maxLines)
end
assert(total==6)
local page=p:_choices();local o=page[#page]
assert(o.index==2 and p:dispatch("pointer","touch",1,"down",p.layout.bodyX+1,p.layout.bodyY+o.row*p.layout.line+1))
assert(p.story.current=="other");p:close()
print("Release candidate regressions: failed audio load isolation, slot inspection, wrapped choice paging passed")
