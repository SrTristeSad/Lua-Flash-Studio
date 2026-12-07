-- Original procedural placeholder artwork. No external assets required.
local Skeleton=require("engine.skeleton")
local Rig=require("engine.rig")
local Timeline=require("engine.rig_timeline")
local State=require("engine.animation_state")
local A={}
function A.register(resources,g,image)
  local function make(path,w,h,pixel)
    local data=image.newImageData(w,h)
    data:mapPixel(pixel)
    resources:registerImage(path,g.newImage(data))
    data:release()
  end
  make("demo/room.png",160,90,function(x,y)
    if y>67 then return .25,.19,.28,1 end
    if x>12 and x<62 and y>9 and y<53 then
      if x==36 or y==31 then return .35,.3,.4,1 end
      return .36,.58,.74,1
    end
    if x>113 and y>15 and y<67 then return .23,.19,.31,1 end
    return .42-y*.001,.34-y*.001,.49-y*.001,1
  end)
  make("demo/garden.png",160,90,function(x,y)
    if y>58+math.sin(x*.09)*5 then return .22,.42,.34,1 end
    return .28+y*.002,.45+y*.002,.58+y*.002,1
  end)
  local function sofiaPixel(x,y)
    local frame=math.floor(x/64);x=x%64
    local dx=x-32
    if y>71 and math.abs(dx)<12+(y-71)*.3 then return .48,.37,.69,1 end
    if y>61 and y<79 and math.abs(dx)<6 then return .91,.69,.57,1 end
    if dx*dx/24^2+(y-41)^2/33^2<1 then
      if dx*dx/17^2+(y-45)^2/23^2<1 and y>30 then
        if y>=42 and y<=44 and (math.abs(dx-7)<2 or math.abs(dx+7)<2) then return .15,.12,.2,1 end
        if y==58+(frame==0 and math.floor(math.abs(dx)*.25) or 0) and math.abs(dx)<5 then return .5,.24,.27,1 end
        return .96,.77,.65,1
      end
      return .25,.15,.29,1
    end
    return 0,0,0,0
  end
  make("demo/sofia.png",128,112,sofiaPixel)
  make("demo/sofia-rig.png",64,112,sofiaPixel)
  make("demo/sofia-arm.png",22,10,function(x,y)
    if x>=2 and x<19 and y>=2 and y<=7 then
      if x<12 then return .48,.37,.69,1 end
      return .96,.77,.65,1
    end
    return 0,0,0,0
  end)
  local function rigFactory(res)
    local skeleton=Skeleton.new({{id="root"},{id="arm",parent="root",x=10,y=-29,rotation=-.3,length=18}})
    local rig=Rig.new(skeleton)
    rig:addImage("root",res:image("demo/sofia-rig.png"),{originX=32,originY=112})
    rig:addImage("arm",res:image("demo/sofia-arm.png"),{originY=5})
    local timeline=Timeline.new(skeleton,{
      idle={duration=1,tracks={arm={rotation={{time=0,value=-.3},{time=1,value=-.3}}}}},
      wave={duration=1.6,loop=false,tracks={arm={rotation={{time=0,value=-.3},{time=.4,value=-1.4},{time=.8,value=-.6},{time=1.2,value=-1.4},{time=1.6,value=-.3}}}}}
    })
    return rig,State.new(timeline,{idle={clip="idle",events={greet={to="wave",fade=.15}}},
      wave={clip="wave",finished={to="idle",fade=.15}}},"wave")
  end
  return {backgrounds={room={path="demo/room.png"},garden={path="demo/garden.png"}},
    characters={sofia={expressions={
      default={path="demo/sofia.png",frameWidth=64,frameHeight=112,frame=1},
      serious={path="demo/sofia.png",frameWidth=64,frameHeight=112,frame=2},
      animated={path="demo/sofia.png",frameWidth=64,frameHeight=112,clips={idle={frames={1,2},fps=2}},clip="idle"},
      rigged={width=64,height=112,rigFactory=rigFactory}
    }}}}
end
return A
