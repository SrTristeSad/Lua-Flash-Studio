# Guia de integração do Core — 0.9.19

Lua 5.1/5.4 para testes de dados; LÖVE 11.x para execução gráfica e física. Alvo de desenvolvimento: 11.5. O editor visual não faz parte deste núcleo.

## Entrada principal
```lua
local Project=require("engine.project")
local Player=require("engine.project_player")
local project=Project.new(definition) -- tabela de dados, version=1
local p=Player.new(project,{
  graphics=love.graphics,font=love.graphics.getFont(),
  width=960,height=540,physics=love.physics,audio=love.audio,
  filesystem=love.filesystem,factories={} -- fábricas Lua confiáveis
})
-- Host encaminha update(dt), draw(), resize(w,h,font), dispatch(event,...)
-- No encerramento: p:close()
```

Project.encode(definition) / Project.decode(bytes) usam LUAFPROJECT 1, sem eval. ProjectPlayer.fromBytes(bytes,options) é o atalho. options.resources permite cache externo (host é dono); resourceBudget limita cache próprio. options.scene pode sobrescrever config declarativa por código confiável. Ver exemplos em examples/project_manifest.lua e examples/player_manifest.lua.

## Mapa de APIs
| Área | Módulos principais | Responsabilidades |
|---|---|---|
| Fundação | core, scene, events, transform | Core:scene/load/request/update; Scene:add/attach/remove; Bus:on/emit |
| Gráficos | renderer, camera, resources, sprite_animation, tilemap | sprites, atlas, câmera, camadas, mapas |
| Animação | skeleton, rig, skin_mesh, rig_timeline, animation_state | FK/IK, peças, pesos, timeline, estados |
| Narrativa | narrative, novel_stage, dialogue, novel_playback, localization, novel_theme | fluxo, escolhas, apresentação, idiomas |
| Gameplay | game_host, physics, character2d, action_input, virtual_controls | jogos independentes, Box2D, ações e toque |
| Efeitos | particles, lighting, shaders, camera_fx, navigation | efeitos e A* |
| Interface | ui, project_ui, visual_events, logic_bridge | HUD, variáveis, regras, eventos |
| Persistência | game_data, story_save, checkpoint, save_slots | formatos data-only, backup, checkpoints |
| Projetos | project, project_player, scene_config, project_presentation | validação e execução declarativa |
| Autoria | media_import, media_love | importação por bytes, adaptador de validação/escrita |
| Extensões | extensions, diagnostics | plugins Lua confiáveis, log limitado |
| Rede opcional | net_protocol, net_loopback, net_tcp, net_sync | mensagens, TCP local e snapshots autoritativos |

Contratos detalhados, limites e histórico: [ARCHITECTURE.md](ARCHITECTURE.md).

## Ciclo de vida
Player:advance(), choose(index real), save(slot), load(slot), inspectSlot(slot), setLanguage(lang), close(). load retorna ok, backup (booleano) ou mensagem de erro; terceiro retorno opcional é aviso de cleanup após commit. Carregamento prepara candidato separado, inclusive mixer, antes de substituir o ativo. Serviços e fábricas confiáveis podem produzir efeitos externos não reversíveis; não os trate como transações. O mixer novo mantém ganhos do antigo; pode tocar brevemente durante preparação síncrona. Música reinicia, não há playhead persistido. Não guardar referência a p.audio após load; obter mixer atual.

GameHost:register(id,factory), start, dispatch, update, draw, checkpoint, resume, takeResult, close. Fábrica recebe core próprio, services, options, finish(scalar); snapshot/restore/saveVersion são opt-in. Gameplay não usa UI obrigatória de visual novel. Não alterar story durante minigame.

## Testar e executar
- `love .`: demo original.
- `love . --project-demo`: launcher declarativo.
- `love . --project`: project.lfs no filesystem montado.
- Testes: `for f in tests/*_test.lua; do lua5.1 "$f" || exit 1; done` (repita com lua5.4; LuaSocket necessário para teste TCP).
- Suites reais de LÖVE em tests/love_physics e tests/love_graphics; copiar engine/examples para diretório de teste conforme workflow. Benchmarks: tests/benchmark_core.lua.
- Nenhuma dependência de rede obrigatória no offline. Não expor TCP experimental à internet sem autenticação/TLS e proteção de aplicação.
