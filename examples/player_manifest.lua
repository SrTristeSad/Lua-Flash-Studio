-- Self-contained project, no external assets needed.
return {version=1,id="player-demo",title="Project Player",entry={kind="story"},games={challenge=true},
  story={start="intro",nodes={
    intro={kind="say",speaker="Lua-Flash",text="Este projeto foi carregado de um manifesto. Vamos jogar?",next="choice"},
    choice={kind="choice",options={{text="Jogar",next="game"},{text="Terminar",next="end"}}},
    game={kind="minigame",scene="challenge",resultVar="won",next="result"},
    result={kind="branch",when={var="won",op="eq",value=true},yes="win",no="lose"},
    win={kind="say",text="Vitoria! O jogo retornou seu resultado.",next="end"},
    lose={kind="say",text="Fim do desafio. A historia continua.",next="end"},
    ["end"]={kind="end"}
  }}}
