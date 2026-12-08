-- Original, genre-neutral Alpha sample. Pure project data; no custom game factory.
local function token(id,x,y,color,scale)
  return {id=id,transform={x=x,y=y,scaleX=scale or 1,scaleY=scale or 1},
    sprite={asset="signal",color=color}}
end
local blue={.34,.76,1,1}
local gold={1,.78,.32,1}
local muted={.3,.4,.52,1}
local function action(op,var,value)return {op=op,var=var,value=value} end
return {
  version=1,id="alpha-signal",title="Alpha 1 - Estacao de sinal",entry={kind="story"},
  assets={signal={kind="image",path="assets/alpha_signal.png"}},
  games={opening={scene="opening",cinematic=true},signal_game={scene="puzzle",result="won"}},
  cinematics={opening={duration=2.5,tracks={
    signal={x={{time=0,value=100},{time=2.5,value=540}},
      rotation={{time=0,value=0},{time=2.5,value=6.283185307}}}
  }}},
  scenes={
    opening={objects={token("signal",100,180,blue,2.5),token("destination",540,180,muted,3.5)}},
    prop={objects={token("light",0,0,muted,1.5)}},
    puzzle={objects={
      {id="left",instance="prop",transform={x=160,y=170}},
      {id="middle",instance="prop",transform={x=320,y=170}},
      {id="right",instance="prop",transform={x=480,y=170}},
      token("target",480,170,gold,2.4),token("cursor",160,170,blue,1.3)
    },config={width=640,height=360,bindings={move={{kind="key",code="right"}},confirm={{kind="key",code="return"}}},
      ui={widgets={
        {id="title",kind="label",text="Alinhe o sinal azul ao alvo dourado",x=.05,y=.05,w=.9,h=.12},
        {id="position",kind="label",var="position",text="Posição: ",x=.05,y=.18,w=.9,h=.1},
        {id="progress",kind="bar",var="position",min=1,max=3,x=.2,y=.72,w=.6,h=.05},
        {id="move",kind="button",event="move",text="Mover / →",x=.08,y=.82,w=.4,h=.13},
        {id="confirm",kind="button",event="confirm",text="Confirmar / Enter",x=.52,y=.82,w=.4,h=.13}
      }}},
      logic={variables={position=1},rules={
        {event="input.pressed:move",actions={{op="emit",event="move"}}},
        {event="input.pressed:confirm",actions={{op="emit",event="confirm"}}},
        {event="move",actions={action("add","position",1)}},
        {event="move",when={{var="position",op="gt",value=3}},actions={action("set","position",1)}},
        {event="move",when={{var="position",op="eq",value=1}},actions={{op="transform",object="cursor",property="x",value=160}}},
        {event="move",when={{var="position",op="eq",value=2}},actions={{op="transform",object="cursor",property="x",value=320}}},
        {event="move",when={{var="position",op="eq",value=3}},actions={{op="transform",object="cursor",property="x",value=480}}},
        {event="confirm",when={{var="position",op="eq",value=3}},actions={action("set","won",true)}},
        {event="confirm",when={{var="position",op="ne",value=3}},actions={action("set","won",false)}}
      }}}
  },
  story={start="intro",nodes={
    intro={kind="say",speaker="Estação",text="Um sinal precisa atravessar a estação. Observe a transmissão.",next="cut"},
    cut={kind="minigame",scene="opening",discardResult=true,next="choice"},
    choice={kind="choice",options={{text="Calibrar o sinal",next="challenge"},{text="Encerrar a visita",next="skip"}}},
    challenge={kind="say",speaker="Estação",text="Mova o sinal azul até o alvo dourado. Depois confirme.",next="game"},
    game={kind="minigame",scene="signal_game",resultVar="won",next="result"},
    result={kind="branch",when={var="won",op="eq",value=true},yes="win",no="lose"},
    win={kind="say",speaker="Estação",text="Sinal recebido. A transmissão foi concluída!",next="finish"},
    lose={kind="say",speaker="Estação",text="O sinal não estava alinhado. A transmissão falhou.",next="finish"},
    skip={kind="say",speaker="Estação",text="Visita encerrada sem iniciar a calibração.",next="finish"},
    finish={kind="end"}
  }}
}
