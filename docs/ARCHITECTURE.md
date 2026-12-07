# Core 0.9.15 — arquitetura experimental

Visual novels são a prioridade. O motor Lua/LÖVE compartilha cenas, objetos, componentes e eventos com jogos 2D e animações. O editor não é requisito para executar o motor.

## Implementado neste estágio
- Registro de cenas e transição entre atualizações.
- Objetos hierárquicos, componentes, eventos síncronos e atualização ordenada.
- Narrativa declarativa: fala, escolha, fim, variáveis escalares e snapshot em memória.
- Reprodução de animações de sprites e renderização por atlas.
- Cópias isoladas dos módulos de tween e geometria de sprites do Lua-Flash original.
- Demonstração LÖVE com diálogo e escolha.

## Fundação gráfica 0.2
- Transformações afins compostas, rotação em radianos, escala e conversão local/mundo.
- Câmera 2D com zoom, rotação, letterbox e conversão tela/mundo.
- Cache de imagens e atlas de grade; sprite e animação podem compartilhar quadros.
- Renderização estável por camada, z e ordem de criação, com isolamento do estado gráfico.
- Eventos de teclado, mouse e toque; a demonstração usa entrada básica.
- Testes headless com adaptador gráfico simulado; não equivalem a teste de GPU.

## Núcleo narrativo 0.3
- Tipos de nós: say, choice, branch, set, minigame e end; advance percorre um nó por ação.
- Condições escalares declarativas (eq, ne, lt, le, gt, ge), escolhas filtradas e fallback opcional.
- Histórico dos últimos 200 nós, snapshots e restauração validada.
- Save LUAFNOVEL 1: texto com campos hexadecimais, variáveis escalares, limite de 1 MiB e identidade de história. Sem load/loadstring; sem garantia de escrita atômica ou recuperação de arquivo interrompido.
- Ponte de cenas para minijogos: begin/finish/cancel entre atualizações. Resultado escalar retorna à narrativa; saves durante a sessão ainda não são suportados pela demo.
- O estado de cenas 2D não é salvo; a persistência é somente narrativa. O grafo é considerado imutável durante execução.

## Apresentação 0.4
- Palco narrativo dedicado, usando Scene, Renderer e Resources do núcleo. Cada nó pode fornecer uma view completa, sem depender do histórico para restaurar a aparência.
- Catálogo de personagens/expressões e fundos, sprites estáticos ou atlas animados, coordenadas normalizadas e ordem de profundidade.
- Transições suaves de posição, tamanho e opacidade. Troca de expressão ou fundo usa fade-in da nova imagem, não crossfade de duas imagens.
- Diálogo com revelação por codepoint UTF-8, quebra de linha via fonte, páginas e controles de avanço. Não implementa segmentação de grafemas ou texto rico.
- Demo responsiva com toque e arte procedural provisória; escolhas da demo são duas por tela. O editor visual ainda não existe.
- Ao redimensionar a janela durante uma fala, a paginação e a revelação daquela fala reiniciam. O save mantém o nó, não a posição da digitação ou a transição em curso.

## Recursos narrativos 0.5
- Mixer com canais master, music, voice e effects, controle de volume e limite de 16 efeitos simultâneos. O adaptador fornece Sources; a demo usa um efeito gerado, sem faixas ou dublagem reais.
- Playback manual, auto, skipSeen e skipAll. Auto aguarda conclusão da página e ausência de voz; skip não seleciona escolhas. A demo expõe auto e skipSeen. Após carregar, falas lidas são reconstruídas do histórico limitado a 200 nós; não há registro permanente de leitura entre partidas.
- Histórico de falas e escolhas derivado do grafo e do histórico existente; traduções acompanham o idioma selecionado.
- Catálogo de tradução com chaves estáveis e fallback, sem avaliação de expressões; tema configurável por dados. A demo oferece PT/EN, com controles básicos e tema fixo; editor de temas e tradução ainda não existem.
- Slots numerados com cópia anterior validada e recuperação de backup. Formato LUAFNOVEL 1 preservado. Sem garantia de atomicidade. O antigo slot demo permanece no disco mas não é migrado automaticamente.
- Escopo local/global de variáveis fica para a etapa de capítulos e chamadas de sub-histórias; nesta versão as variáveis continuam no mapa único da história.

## Física 2D 0.6
- Mundo Box2D opcional por cena, criado apenas quando solicitado; passo fixo de 1/60 s, máximo de oito passos por atualização (excesso de tempo descartado).
- Corpos estáticos, dinâmicos e cinemáticos; colisores retangulares e circulares, sensores, densidade, atrito, restituição, gravidade, impulso e forças de um passo. Eventos de contato emitidos fora do passo do Box2D. Remoção de objetos limpa corpos e juntas na atualização seguinte.
- Articulações de distância e revolução; controlador de plataforma com detecção de chão em gravidade descendente (+Y).
- Corpos físicos são objetos raiz sem escala; transformações de filhos, outras juntas e controladores avançados ficam para depois. A física é autoridade sobre posição/rotação; use teleport para alterações.
- Minijogo de plataforma integrado à narrativa, com teclado e botões de toque. O resultado é vitória ao alcançar o sensor ou derrota após 30 segundos. A cena física não é salva em disco.
- CI inclui teste em LÖVE real, sem janela, com simulação Box2D. Não equivale a homologação gráfica em PC ou celular.

## Mapas e exploração 0.7
- Tilemap ortogonal finito, camadas nomeadas, atlas de grade, culling por área visível e paralaxe. Células sólidas contíguas são agrupadas em retângulos por linha; alterações exigem reconstrução explícita da colisão.
- Câmera com acompanhamento exponencial e limites de mundo; controles virtuais retangulares normalizados, multitouch e reset.
- Colisores convexos de 3 a 8 vértices, categorias e máscara de exclusão Box2D, raycast mais próximo com opção de ignorar corpo e sensores.
- Demo de plataforma ampliada para 1280 pixels com câmera de 640 pixels e terreno em tiles. Arte provisória; não inclui editor de mapas, importação TMX, mapas infinitos ou terrenos automáticos.
- Testes de mapa e controles em Lua puro e extensão dos testes reais de física, incluindo integração do objetivo da demo. A rota jogada inteira e a GPU ainda não foram homologadas.

## Jogos independentes 0.7.1
- GameHost registra fábricas de jogos por ID e cria um Core independente para cada execução. Cada jogo controla suas cenas, atualização, câmera, renderização, HUD e entrada. Não há limite de duração imposto pelo host.
- O player narrativo suspende atualização e apresentação durante o jogo, encaminha eventos e retoma após resultado escalar (booleano, número ou texto). O host também pode ser usado sem Narrative.
- A demonstração de plataforma possui seu próprio runtime e controles, com desenho em tela inteira. O tempo de 30 segundos é regra exclusiva da demonstração.
- Eventos de teclado, toque, mouse, gamepad, texto e resize são encaminhados; cada jogo define o que implementar. O exemplo suporta teclado e toque, não gamepad.
- Serviços são compartilhados por injeção; scripts Lua são código confiável do criador, não sandbox. Ainda não há save de estado do jogo, importação de módulos externos ou editor visual de controles. A ponte narrativa mantém um ID de cena de entrada registrado no Core narrativo por compatibilidade com StorySession.

## Efeitos e navegação 0.8
- Emissor CPU limitado, emissão contínua e burst, área, velocidade, gravidade, vida, cor e tamanho; presets de chuva/neve. Sem batching GPU nesta versão.
- Shake de câmera como deslocamento visual opcional, sem modificar as coordenadas do mundo.
- Registro de shaders GLSL confiáveis do criador, com uniforms e isolamento de estado gráfico.
- Light map em tela: ambiente, luzes radiais aditivas, multiplicação sobre a cena e silhuetas de sombra fornecidas pelo usuário. O método de sombra afeta o mapa inteiro; sem oclusão independente por luz, normal maps ou geração automática. Chamar sobre a janela, antes do HUD.
- Navegação A* em grade ortogonal, custo unitário, quatro direções e limite de visitas. Sem navmesh, diagonais ou desvio dinâmico de agentes.
- Testes Lua puros e smoke gráfico com LÖVE/Xvfb. O exemplo de plataforma usa neve sem depender do player narrativo.

## Rig 2D 0.9.0
- Skeleton: ossos definidos em ordem pai/filho; pose local absoluta (x, y, rotation), FK por matrizes, bind pose imutável por convenção, reset. Vários roots possíveis. Não há escala por osso, constraints gerais ou edição visual.
- IK analítico de dois elos com escolha de dobra, alvo em coordenadas do rig, alcance limitado sem esticar; filho direto no tip do pai. Outros tipos de IK ficam fora desta implementação.
- SkinMesh: malha triangular, UVs, 1-4 influências positivas normalizadas por vértice; transformação inversa de bind e skinning CPU; mesh dinâmico LÖVE opcional. Limites de 256 ossos e 16384 vértices por malha. GPU skinning não implementado.
- Rig: componente opcional em Scene, imagens rígidas e meshes em ordem de inserção. Renderer aplica câmera, transformações de objeto, cor, camada e z; rig tem prioridade se sprite também existir no objeto. A posse e liberação de Mesh pertencem ao criador.
- Testes Lua e smoke LÖVE com atualização de Mesh; ainda sem editor, timeline, mistura, estados ou integração ao catálogo do palco narrativo. Não há mudança nos sprites existentes.

## Timeline e estados 0.9.1
- `engine.rig_timeline`: clips por osso e propriedade local (x, y, rotation), duração em segundos, ângulos em radianos. Keyframes estritamente crescentes, interpolação linear ou step, menor arco para rotação; propriedades sem track usam pose de bind. Antes/depois dos extremos mantém a chave mais próxima. Loop por módulo; última chave pode coincidir com a primeira para suavizar o ciclo.
- `Timeline.new(skeleton, clips)`, `play(name, fadeSeconds)`, `seek(seconds)`, `update(dt)`, `sample(name,time)`, `isFinished()`. Fade normal avança os dois clips; interrupção captura a pose atual para evitar salto. `paused=true` congela playback.
- `engine.animation_state`: estados nomeados com clip, transições por evento e ao concluir clip não cíclico. `State.new(timeline, states, initial)`, `trigger(event)`, `enter(state,fade)`. Uma transição automática por atualização; sem avaliação arbitrária de código. Anexar State OU Timeline à Scene, não ambos.
- Sem mudança em SpriteAnimation. Integração do rig no catálogo narrativo, edição visual, marcadores de timeline e camadas aditivas permanecem pendentes. Testes Lua 5.1/5.4 no CI.

### Exemplo mínimo
```lua
local Timeline=require("engine.rig_timeline")
local State=require("engine.animation_state")
-- skeleton é a instância usada pelo componente Rig.
local t=Timeline.new(skeleton,{
  idle={duration=2,tracks={arm={rotation={{time=0,value=0},{time=1,value=.2},{time=2,value=0}}}}},
  wave={duration=1,loop=false,tracks={arm={rotation={{time=0,value=0},{time=.5,value=1},{time=1,value=0}}}}}
})
local sm=State.new(t,{
  idle={clip="idle",events={greet={to="wave",fade=.15}}},
  wave={clip="wave",finished={to="idle",fade=.15}}
},"idle")
scene:attach("actor","animationState",sm)
sm:trigger("greet")
```

## Rig no palco narrativo 0.9.2
- Expressões de personagens podem usar `{width=64,height=112,rigFactory=function(resources) ... end}` em catálogos Lua confiáveis. A fábrica retorna uma instância nova de Rig, um Timeline ou State opcional e uma função de liberação opcional, sem compartilhar pose entre atores. O rig deve ter origem no centro inferior e dimensões de referência em pixels.
- O palco aplica escala, movimento, z e fade ao rig como aos sprites; preserva instâncias enquanto a expressão não muda e libera recursos ao trocar expressão ou ao terminar a saída do ator. A função de liberação é responsabilidade da fábrica e deve ser segura e não lançar erros. Para malhas, ela deve chamar Skin:release.
- `Stage:trigger(actorId,event)` encaminha eventos ao State ativo, se houver. Não executa código proveniente de arquivos declarativos não confiáveis; a fábrica é registrada pelo criador. O estado temporal da animação não é persistido no save narrativo.
- Exemplo procedural de Sofia acenando após vitória no minijogo, sem mudar a API dos sprites. Teste de integração cobre instâncias independentes, transições, liberação e retorno a sprites. Homologação visual em dispositivo físico ainda pendente.

## Capítulos e escopos 0.9.3
- Nó `chapter`: `next` e `locals` opcionais (mapa escalar; next obrigatório). Entrar no capítulo define seu ID e reinicia os locais.
- Nó `call`: `target`, `next` (destino do retorno), `locals` opcionais. Cria escopo isolado e empilha capítulo/locais do chamador. Nó `return` restaura o chamador. Limite de 32 chamadas; retorno sem chamada e estouro não alteram estado.
- `scope="local"` em set, condições e opções (para atribuições); `resultScope="local"` em minigame. O padrão continua global. Não há fallback implícito entre escopos. `story.variables` mantém compatibilidade; `getVariable(name,scope)` lê o escopo indicado.
- Saves LUAFNOVEL 2 preservam capítulo, locais e frames; leitor aceita formato 1 anterior e o escritor mantém formato 1 quando não há estado de escopo. Dados escalares, limite de 1 MiB e sem execução de código. Restaurar valida os IDs antes de alterar o runtime. Não há migração automática de IDs renomeados.
- A demonstração reconhece os novos nós de fluxo; testes de narrativa incluem chamadas aninhadas, save/load, condições locais e limites. Persistência interna de gameplay e variáveis por personagem dedicadas ficam para etapas seguintes (personagens podem usar chaves globais convencionais).

## Checkpoints de gameplay 0.9.4
- Opt-in: jogo define saveVersion inteiro positivo, snapshot() que retorna tabela de dados e restore(state) que valida e aplica o próprio esquema. Host:checkpoint() retorna bytes limitados a 256 KiB; Host:resume(bytes,expectedId,options) cria candidato independente, com a mesma registry e serviços, sem modificar o jogo corrente. Chamar entre atualizações. O criador fecha o host anterior após sucesso. Versões desconhecidas são rejeitadas; migração não automática.
- GameData aceita números finitos, booleanos, strings binárias e tabelas simples com chaves de texto ou inteiros positivos até 1 milhão. Sem metatables, ciclos, funções ou execução de texto; profundidade 32, 50 mil valores e 2 MiB. Tabelas compartilhadas são copiadas por valor.
- Slots:write(index,story,checkpoint) usa envelope LUAFGAME 1 apenas em nó minigame com ID correspondente; mantém LUAFNOVEL 1/2 para saves narrativos. Slots:load(index,story,prepare) chama prepare(bytes,sceneId) antes de restaurar a história e retorna o candidato como terceiro resultado. Sem prepare não carrega o checkpoint (pode recuperar backup anterior). Backup mantém validação estrutural; a validação semântica é feita pelo jogo ao carregar. Sem garantia de atomicidade de disco.
- Demo: F5/F9 e botões próprios do jogo para salvar/carregar o slot escolhido no player narrativo. Guarda posição, velocidade e tempo do personagem; reconstrói cenário, reseta input e efeitos cosméticos. Não serializa contatos Box2D, partículas, câmera exata ou objetos arbitrários. Jogos sem snapshot/restore continuam funcionando, mas não oferecem checkpoint interno.
- Testes de codec, falhas de restauração, integração com resultado narrativo, backup, e restauração do jogo demonstrativo com Box2D real.

## Manifesto de projeto 0.9.5
- Project.new(definition), Project.encode(definition), Project.decode(bytes), Project:openEntry(). Cabeçalho LUAFPROJECT 1 e codec GameData limitado a 2 MiB, sem avaliação de Lua. O objeto mantém uma cópia por valor da definição; tratar manifest como imutável.
- IDs ASCII estáveis; recursos image/atlas (PNG/JPEG) e audio (OGG/WAV/MP3) com caminhos relativos em assets/, sem segmentos de navegação, controles, unidades ou nomes reservados. O host deve montar somente recursos confiáveis, sem symlinks externos ou caminhos virtuais que sobreponham arquivos; não há sandbox de filesystem/decodificador de mídia.
- Project:scene(id) cria uma Scene nova de objetos ordenados pai antes do filho, transformações, sprites e animações por atlas. Project:map(id) importa tiles esparsos, camadas e colisores compatíveis com Tilemap, e retorna o descritor do atlas. Project:preflight(resources) carrega imagens e verifica frames reais; arquivos de áudio são abertos somente por adaptador explícito Project:audioFactory(audio). Limite de 65535 frames por atlas.
- Project:story() cria uma Narrative independente, sem views nesta versão; IDs de minigames precisam estar declarados e suas fábricas ainda são registradas explicitamente pelo host confiável. Nenhuma fábrica, script, shader ou módulo é carregado por caminho do manifesto. Entradas story ou scene; o host escolhe o runtime e mantém controle do loop.
- Exemplo de definição em examples/project_manifest.lua (arte ilustrativa não incluída). A demo principal anterior continua independente. Importação de arquivos externos/cópia de mídia, rig declarativo, catálogo visual narrativo, componentes de física, editor e integração completa do player de projetos ainda pendentes. O manifesto não é formato JSON/TMX; migrações de versões futuras não automáticas.

## Catálogo narrativo e eventos visuais 0.9.6
- Manifesto 1 aceita campo opcional catalog com backgrounds por ID e characters com expressions. Cada expressão usa asset, frame opcional ou animation e clip opcionais; convertida por Project:catalog() para Stage. Story aceita view com background, actors (id, expression, x, y, height, z), duration. Validação de referências, duplicatas, limites e frames na preflight. Rig por dados e player completo ainda pendentes; fábricas Lua existentes continuam disponíveis em catálogos confiáveis.
- Cenas podem declarar logic={variables={score=0},rules={...}}. Cada regra tem event, when opcional (lista AND de {var,op,value}) e actions. Comparações eq/ne/lt/le/gt/ge; ordenadas apenas para números. Ações nativas set/add (var,value), emit (event), enable (object,value), transform (object,property,value), play (object,clip). Transform rejeita objetos com corpo físico. Somente sprite animation nesta ação play.
- Logic.new(scene,definition,extensions) aceita extensões confiáveis por nome com validate(self,action) e run(self,action), sem sobrescrever ações nativas. O manifesto não registra funções. Logic:emit(event) enfileira; Logic:flush() executa FIFO e regras na ordem declarada. Scene:update emite update e drena após física. Outros eventos (teclado, colisão, UI) devem ser encaminhados explicitamente pelo criador. Exemplo: scene.logic:emit("tap").
- Limites: 256 regras, 64 ações por regra, 32 condições, 256 eventos pendentes, 4096 passos por flush. Erro limpa fila e mantém ações já realizadas; não é transação. Sem loops recursivos, scripts de arquivos ou funções de sistema embutidas. Variáveis de logic pertencem à cena e não são automaticamente salvas. Editor gráfico de regras, adaptadores de input e física e integração de player seguem pendentes.
- Testes verificam pipeline de Stage, referência inválida, instâncias independentes, regras, extensões confiáveis e proteção contra ciclo. O editor e o formato declarativo de rig ainda não fazem parte desta versão.

## Controles por ações 0.9.7
- ActionInput.new(definition): mapa de ação para lista de bindings {kind,code}; kind key, mouse, virtual, button ou axis. Axis exige direction=-1/1 e deadzone opcional (padrão .2). Força normalizada 0..1, máximo entre fontes; axis(negative,positive) retorna diferença -1..1. Sem duplicar força se teclado e toque pressionados.
- value(action), down(action), key(code,down), mouseButton(code,down), setVirtual(mapBoolean), gamepadButton(device,code,down), gamepadAxis(device,code,value), disconnect(device), reset(). Cada runtime mantém o próprio estado. Eventos pressed/released nas bordas e changed na variação de intensidade. Remap valida configuração antes de resetar; requer nova entrada. configuration() retorna cópia serializável; armazenamento de preferências e editor de remapeamento ainda não implementados.
- LogicBridge.new(logic,actions,collisions) conecta input.pressed:<ação>, input.released:<ação> e regras de colisão explícitas {phase="begin"/"end",a,b,event}. Bridge:close() remove listeners. Eventos seguem fila e limites existentes; lógica executa depois da física. A ponte é opt-in por Lua confiável; não altera os controles de outros jogos.
- Runtime da demo usa teclado, multitouch e gamepad (direcional, analógico esquerdo, A), libera estado ao perder foco, desconectar ou restaurar checkpoint. O próprio jogo define layout e ações. Remapeamento via context.options.bindings; sem interface global obrigatória. Não há polling de dispositivos ao recuperar foco; é necessário novo evento. Testes de múltiplas fontes, deadzone, remapeamento, desconexão e eventos. Hardware físico não homologado.

## UI independente e ciclo de vida 0.9.8
- UI.new(theme), add(id,definition), resize(w,h), rect(id), setText, setValue, draw(graphics), pointer(source,id,phase,x,y), reset(). Widgets panel/label/button/bar; âncoras x/y/w/h normalizadas e offsets dx/dy/dw/dh em pixels relativos ao pai. Ordem de desenho/inserção, hit-test reverso, clipping hierárquico, visibilidade/habilitação herdadas. Botão ativa no release dentro da área capturada; resize/reset cancelam capturas. Cada jogo decide encaminhamento de input e callbacks Lua confiáveis.
- Até 512 widgets; tema por instância. Menus podem alternar visibilidade de painéis. Não inclui editor visual, text input, foco por teclado/gamepad, layout automático, navegação acessível, integração declarativa de UI ou remoção dinâmica nesta etapa.
- Demo integra HUD com barra de tempo, status e botões de checkpoint; controles de gameplay continuam independentes. Botões da UI usam captura, não acionam ao simples toque inicial.
- Host:setPaused(boolean), isPaused(): atualização congelada, desenho e despacho explícito permanecem disponíveis (jogo decide como tratar entradas e menus). Callbacks pause/resume opcionais; demo limpa input ao pausar. Não pausa automaticamente por perda de foco; callbacks existentes preservados.
- Audio:pause(channel), resume(channel), sem argumento aplica todos os canais; preserva Sources suspensos e permite enfileirar reprodução durante pausa. stopAll limpa estado de pausa. O adaptador precisa de Source:pause(). Não inclui crossfade de música ou suspensão global automática.
- Testes de geometria, captura, clipping lógico, lifecycle e mixer simulado; smoke gráfico real exercita os widgets. Homologação de layouts e áudio em dispositivos físicos pendente.

## Física e efeitos 0.9.9
- Light:build(w,h) retorna mapa de luz; draw multiplica sobre cena. Cada luz com shadows (polígonos) ou segments ({ax,ay,bx,by}) usa canvas temporário reutilizado e máscara própria, sem apagar outras luzes. Light.shadowSegment projeta segmentos não degenerados. Coordenadas em tela; até 128 luzes e 128 polígonos/segmentos por luz, 16.777.216 pixels por canvas. Uma passagem extra por luz sombreada; sem penumbra, normal maps, geração automática de oclusores ou MRT. Intensidade/RGB 0..1. Mudança intencional: sombras anteriores agora afetam somente sua luz.
- Nav.find e Nav.tilemap aceitam options após maxVisits: diagonal=true, sem corte de quinas; cost(x,y) estável entre 1 e 1e6. Custo diagonal sqrt(2), heurística octile/Manhattan. APIs antigas preservadas.
- Particles recicla registros de partículas, stats() informa active/pooled/allocated/limit; clear() limpa partículas e carry. Limit fixo após criação; pool guarda pico de alocação, sem batching GPU.
- Physics.new aceita step (1/240..1/15) e maxSteps (1..32), defaults mantidos. Damping linear/angular opcional. queryAABB retorna IDs únicos ordenados de candidatos broad-phase, não teste exato. stats() informa corpos, juntas, subpassos e tempo descartado.
- Testes de Lua e LÖVE real, incluindo leitura de pixels para isolamento da sombra. Benchmark em hardware e homologação móvel pendentes.

## Extensões, diagnóstico e rede opcional 0.9.10
- Extensions.new(context), install({id,apiVersion=1,requires,install}), get(id), remove(id), close(). Dependências precisam estar instaladas primeiro; install(scope) retorna tabela API. scope.context fornece serviços confiáveis, scope.get(id) só aceita dependências declaradas, scope.defer(fn) registra limpeza em ordem reversa. Falha de instalação executa finalizadores registrados; remoção bloqueada enquanto houver dependentes. Até 128 extensões e 256 finalizadores por extensão. Código Lua confiável, sem sandbox ou carregamento automático de paths do projeto; rollback não desfaz efeitos que o autor não registrou.
- Diagnostics.new(capacity,clock) mantém ring buffer de 1..4096 registros; log(level,category,message), entries(level), clear(). Retorna cópias; mensagens truncadas a 2048 bytes. Diagnostics.inspect(core) e object(scene,id) retornam contagens e snapshot simples para futuro inspetor. Core.new({diagnostics=logger}) registra erro de update e relança erro original; logger opcional. Sem interface de depuração, breakpoints, persistência de logs ou profiler completo. Evitar segredos nos logs.
- NetProtocol.encode/decode usa LUAFNET 1 e GameData, máximo 16 KiB por mensagem. Protocol.new(transport), register(kind,validator,handler), send(kind,payload), poll(budget), close(). Um peer por sessão, sequência crescente estrita, validação de schema explícita, até 128 handlers e 128 mensagens por poll (default 32). Pacote inválido, erro do handler ou sequência inesperada encerra sessão. Sem execução de texto como Lua.
- Transporte deve ser confiável, ordenado, preservar fronteiras de mensagens e aceitar send atomicamente. NetLoopback.pair(capacity) fornece dois endpoints em memória com filas limitadas a 256 mensagens (default 128), backpressure e fechamento. Exemplo examples/network_loopback.lua simula mensagens de movimento e resposta autoritativa em um processo.
- Não há transporte por socket, servidor online, matchmaking, autenticação, criptografia, sincronização automática de cenas ou anti-cheat. Não expor diretamente a internet; transporte real e política de autoridade são responsabilidades futuras do jogo/host. Nenhuma dependência de rede no Core offline.
- Testes de ring buffer, snapshots, rollback e dependências, roundtrip, schema, sequência, fila cheia, mensagens malformadas e fechamento em Lua 5.1/5.4.

## Player de projetos 0.9.11
- Player.new(project,options), fromBytes(bytes,options), update(dt), draw(), dispatch(event,...), resize(w,h,font), close(). Adaptadores graphics/font obrigatórios; resources opcional, factories e services confiáveis, gameOptions e filesystem opcionais. Preflight antes da execução. Project mantém manifesto de dados; factories não são carregadas do disco.
- Entrada story: Stage, Dialogue, Playback, Theme, escolhas paginadas, fluxo automático limitado a 100 transições, GameHost independente. Resultado escalar retorna à narrativa; revisão/nó verificados. Player:advance e choose(index real), save/load(index) com slots isolados pelo ID do projeto e preparação de candidato antes de trocar runtime. A versão básica desenha texto literal; não integra ainda localização, áudio declarativo, histórico visual nem menus completos de save. Auto/skip acessíveis pela API Playback.
- Entrada scene: renderização, Scene:update, LogicBridge, ActionInput e evento start. Opções confiáveis scene={width,height,map,bindings,collisions} selecionam câmera, mapa e controles; não há configuração de física, UI, rig ou mapas por cena dentro do manifesto nesta etapa. Touch bruto fica para runtimes próprios; ação virtual precisa de adaptador. Sem save genérico de cena.
- examples/project_launcher.lua adapta callbacks LÖVE; `love . --project-demo` cria manifesto de exemplo sem arte externa e permite jogar challenge; `love . --project` lê project.lfs do filesystem já montado. Apenas o jogo challenge está registrado no launcher; outros exigem registro confiável por Lua. A demo antiga continua sem flags. Não monta diretórios externos, não importa mídia nem carrega scripts por caminhos.
- Testes headless de fluxo narrativo, retorno de resultado false, restauração de checkpoint, isolamento de slots, renderização simulada e eventos em cena. Execução real do launcher e homologação em dispositivos físicos permanecem pendentes.

## Configuração declarativa e importação de mídia 0.9.12
- Cada scenes[id].config pode conter width/height, map, bindings, controls, physics, bodies e collisions. Project:sceneConfig retorna cópia; ProjectPlayer aplica e permite overrides explícitos do host. Controles usam retângulos normalizados com binding virtual de mesmo nome, estado independente, teclado/mouse/gamepad e toque. Física opcional exige backend; bodies por ID de objeto raiz não escalado, caixa/círculo, propriedades de massa/atrito/damping/sensor. Colisões explícitas entre corpos declarados entram na LogicBridge. O mapa desenha atrás dos sprites; colisores automáticos de tiles, juntas e polígonos declarativos ainda pendentes (API Lua existente disponível).
- MediaImport.add(project,id,extension,bytes,adapter,options) valida ID, extensão, assinatura inicial, limite 32 MiB e novo manifesto; adapter.validate(bytes,asset) deve decodificar e validar conteúdo/dimensões, adapter.createExclusive(path,bytes) deve criar atomicamente sem sobrescrever, no root confiável. Retorna novo Project e caminho em sucesso; em falha de criação retorna nil/erro. Não modifica definição anterior. Não realiza leitura arbitrária, montagem de pastas, execução de scripts nem seleção de arquivo. Assinatura sozinha não garante integridade; adaptador de mídia real e UI de importação são responsabilidades do editor/host.
- Testes de configuração, referências, controles, importação com adaptador simulado e integração com Box2D real. Smoke gráfico usa ProjectPlayer com LÖVE; não executa launcher interativo completo. Localização/áudio declarativo, rig e UI por manifesto ainda pendentes.

## Apresentação declarativa 0.9.13
- presentation={theme,translations,language,fallback} no manifesto 1. Player usa textos traduzidos por textKey/speakerKey e textKey nas escolhas, fallback literal, Player:setLanguage(lang). Tema e idioma podem ser substituídos pelo host. Idioma não persistido automaticamente.
- Expressão de personagem pode conter {rig={width,height,bones,parts,clips,initial}}. Bones seguem Skeleton; parts {bone,asset,x,y,rotation,scaleX,scaleY,originX,originY} referem imagens (não atlas). Clips seguem RigTimeline. Fábrica interna confiável instancia rig e timeline independentes por ator. Origem do rig deve ser definida pelo autor, normalmente pés em (0,0). Sem malhas, IK ou estados declarativos nesta versão; APIs Lua preservadas.
- Nó visível pode declarar audio={music={asset,volume,loop},voice={asset,volume},effect={asset,volume}}. music=false para parar, omissão mantém faixa corrente; voz reinicia a cada nó, efeitos tocam na entrada. Player usa backend options.audio ou services.audio; sem backend permanece silencioso. Auto aguarda voz; minigame pausa música e interrompe voz/efeitos. Revisão evita repetir áudio ao redimensionar/traduzir. Load prepara candidato sem áudio e após sucesso reinicia apenas música/voz explicitamente declaradas no nó salvo, sem repetir efeito; não reconstrói música herdada, playhead ou áudio de gameplay. Fechamento para mixer.
- Teste simulado de tradução, timeline, independência de rig, áudio e auto. UI declarativa, juntas/colisores de mapas, malhas declarativas, mídia real e transporte online ainda pendentes.

## HUD, malhas e física declarativa 0.9.14
- scenes[id].config.ui={theme,widgets}: até 128 widgets ordenados, pai antes do filho; campos de UI existentes, id, event opcional em botão (emite na fila Logic), var em barra/rótulo. min/max normalizam barra (default 0..1), texto de rótulo é prefixo. Atualização após lógica, captura de ponteiro antes de controles de gameplay. Sem editor, foco de menu por gamepad ou UI narrativa customizada por manifesto.
- config.mapColliders lista camadas sólidas do mapa, cria corpos estáticos por segmento horizontal com IDs tile:<camada>:<índice>. Limite conjunto de 4096 corpos, dimensão máxima 10000 px. config.joints lista {id,a,b,kind,x,y,collide}, tipos distance/revolute, apenas corpos explícitos; colisões podem referenciar IDs de tiles gerados. Falha de montagem fecha mundo e remove objetos de tile criados. Polígonos continuam na API Lua.
- rig.meshes lista {asset,vertices,triangles}, imagens comuns, UV normalizado, pesos 1..4 por vértice; até 32 malhas e 8192 vértices somados por rig, partes rígidas opcionais. Desenha partes rígidas e depois malhas. GPU mesh independente por instância, descarte no Stage; Skin:build libera mesh em erro de configuração. Sem IK/estado declarativo.
- MediaLove.adapter(love,createExclusive) usa FileData, ImageData e Sound Decoder. Valida dimensões de imagem (até 8192 por eixo e 16 MP após decodificar), divisibilidade/limite de atlas, duração e primeiro bloco de áudio (não valida todos os frames). Não garante limite de memória do decodificador antes da abertura. Writer exclusivo continua responsabilidade do host; sem seletor de arquivos ou garantia de atomicidade da API LÖVE.
- Testes de HUD, captura, malhas e ciclo de vida simulado, Box2D real para tiles/juntas e decodificação PNG real. Validação de áudio real e dispositivo físico pendentes.

## Transporte TCP e sincronização 0.9.15
- NetTCP usa LuaSocket fornecido explicitamente; não há require de socket no núcleo offline. TCP.listen(socket,port,host) default 127.0.0.1, porta 0 permite testes; accept não bloqueia. TCP.connect(socket,host,port,timeout) tentativa explícita com timeout de 2s por padrão; DNS pode exceder timeout, não chamar no update. Endpoint usa prefixo big-endian 4 bytes, payload 1..16384, buffer de leitura parcial, até 64 frames em saída e 8 chamadas send por flush. receive bombeia fila de saída. Erro fatal fecha socket.
- NetSync.server({snapshot,validateInput,input,disconnected}) suporta até 32 conexões; attach cria peer novo e snapshot inicial, poll processa até 16 mensagens por peer, publish envia snapshot completo com tick crescente e desconecta fila saturada. Jogo decide cadência, estado e regras; cliente envia comandos, não estado autoritativo. Callbacks confiáveis e determinísticos; limites de taxa por tempo e anti-cheat são responsabilidade da aplicação. NetSync.client(validator), connect(transport), input(command), poll(), snapshot(), close(); novo connect descarta estado velho e recebe snapshot integral, sem identidade persistente ou retentativa automática.
- Exemplos de servidor/cliente localhost e CI com LuaSocket, duas conexões sucessivas, rejeição de comando, fragmentação de frame e estado autoritativo. TCP confiável/ordenado, sem TLS, login, matchmaking, NAT traversal, heartbeat, interpolação/predição ou proteção de produção. Não expor a rede pública sem camada de segurança e controle de abuso.
- Corrigida chave ausente no teste project_advanced_test.lua da versão 0.9.14; CI agora usa xargs para propagar falhas de sintaxe (find -exec anterior não propagava corretamente).

## Próximos estágios
1. Importador de recursos, controles de jogo, testes LÖVE reais e melhorias de UI.
2. Narrativa: escopos locais/globais, capítulos, chamadas de sub-histórias, editor de temas e importador de traduções.
3. Importação de mapas, filtros avançados, oclusão por luz, otimização de partículas e navegação avançada.
4. Integração narrativa do rig, exemplos e validações de animação.
5. Eventos visuais, scripts opcionais com fronteiras de confiança, editor desktop/mobile, exportadores.
6. Rede opcional e extensões.

Não incluir editor de desenho vetorial ou sistemas exclusivamente 3D. Não executar código Lua arbitrário de arquivos de projeto não confiáveis. A demonstração não é o editor comercial. O save narrativo usa um adaptador de filesystem (LÖVE na demo); não é um save completo de jogo 2D. A hierarquia compõe transformações via módulo transform; ainda não há editor; o rig básico é opcional.

## Reutilização
Os dois módulos em engine/inherited são cópias do repositório do próprio usuário, Lua-Flash, sem alteração upstream. Não presumir licença de terceiros; revisar avisos e direitos antes de distribuição comercial.

- Origem: player-lua/src/sprite_tween.lua — blob 9204ed8cf8d28d7862299ce109d99dc3ccc6a999

- Origem: player-lua/src/sprite_transform.lua — blob 4ccf1fc228bbd3d9e8693b79b12c81edcf13a334
