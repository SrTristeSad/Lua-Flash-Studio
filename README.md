# Lua-Flash Studio

Engine de visual novels em Lua com ferramentas 2D avançadas para animações e minijogos opcionais. Baseada no Lua-Flash original, que permanece independente e intacto.

## Alpha 1 — Editor 0.31 (candidato de teste)

Base de código validada: [branch alpha-1](https://github.com/SrTristeSad/Lua-Flash-Studio/tree/alpha-1), commit `86a150d7f75687f57c57d39d601ad755dd83af93`. [CI 47968606455 aprovado](https://github.com/SrTristeSad/Lua-Flash-Studio/actions/runs/47968606455), incluindo LÖVE real, execução do pacote .love e do ZIP extraído e checksums.

[Baixar artefato de teste](https://github.com/SrTristeSad/Lua-Flash-Studio/actions/runs/47968606455/artifacts/16125604390) (login GitHub pode ser necessário; expira em 8 de março de 2027). Extraia o artefato e depois o ZIP Windows; execute Editor.bat, Demo.bat ou Sample.bat. Requer LÖVE 11.5. Não inclui instalador nem executável independente. Consulte [checklist Windows](docs/ALPHA_1_WINDOWS.md).

Aprovação automatizada não equivale a homologação manual do Windows. A branch alpha-1 preserva o candidato; main continua disponível para desenvolvimento. Não é uma GitHub Release pública nem uma versão comercial.

## Core 1.0 RC1 — candidato de desenvolvimento

Base validada: Core 0.9.20, commit `6b3c70a`, preservado na [branch core-1.0-rc1](https://github.com/SrTristeSad/Lua-Flash-Studio/tree/core-1.0-rc1). [CI aprovado](https://github.com/SrTristeSad/Lua-Flash-Studio/actions/runs/47936096514). Ainda não é 1.0 final nem uma release comercial.

Cenas, objetos, componentes, eventos, narrativa declarativa e reprodução lógica de sprites. Dois módulos originais de tween e geometria foram copiados para engine/inherited.

A fundação gráfica inclui matrizes afins hierárquicas, câmera, atlas de sprites, cache de imagens, renderização por camadas e entrada unificada. A demonstração integra o renderizador de sprites ao palco narrativo.

A narrativa agora suporta condições, escolhas filtradas, atribuições, histórico limitado, retorno de minijogos e saves versionados sem execução de código. A demonstração inclui um minijogo de plataforma e slots F5/F9.

O palco narrativo agora suporta personagens, expressões, cenários, posicionamento normalizado, fades e movimentos. A caixa de diálogo inclui revelação UTF-8 e paginação; a demonstração usa arte procedural provisória.

O núcleo inclui mixer de música/voz/efeitos, histórico visual, avanço automático, skip de falas já lidas, temas por dados, localização PT/EN e três slots com backup validado. A demo usa um efeito sonoro procedural; música e dublagem dependem de arquivos fornecidos pelo criador.

Física 2D opcional por cena, com Box2D, passo fixo, corpos estáticos/dinâmicos/cinemáticos, sensores, colisões, forças, gravidade, impulso, articulações e controlador de plataforma. A demo possui um minijogo físico integrado à história.

Mapas ortogonais por tiles, camadas, paralaxe, câmera de acompanhamento, colisores convexos, filtros e raycasting. O minijogo agora tem um cenário maior que a tela e controles virtuais configuráveis por dados.

Minijogos agora executam em um GameHost independente, com Core e cenas próprios, interface em tela inteira e callbacks de entrada próprios. A narrativa fica suspensa até receber o resultado. O exemplo de plataforma define seu HUD e controles fora do player narrativo.

Efeitos opcionais: partículas CPU, presets de chuva/neve, shake de câmera, shaders e iluminação radial por light map, além de navegação A* em tiles. O exemplo independente demonstra neve. Sombras independentes por luz, com polígonos ou projeção de segmentos. A* aceita diagonais sem cortar quinas e custos de terreno. Partículas reutilizam alocações; física oferece consultas AABB, damping e contadores.

Rig 2D opcional: hierarquia de ossos rígidos, FK, IK analítico de dois elos, anexos de imagem e malhas com até quatro pesos por vértice, integrados ao Renderer. Timeline esquelética com keyframes, mistura de poses/crossfade e estados declarativos disponíveis; catálogo narrativo aceita atores com rig opcional e fábrica Lua confiável. A demo usa um personagem articulado após a vitória. Sprites continuam suportados sem alterações de API.

A narrativa aceita capítulos, chamadas/retornos de sub-histórias e variáveis locais explícitas. O save LUAFNOVEL 2 preserva capítulo, escopos e pilha de chamadas; histórias sem estado de escopo mantêm o formato 1. Jogos independentes podem optar por checkpoints versionados por dados; a demo salva e retoma posição, velocidade e tempo do desafio junto da história.

Manifesto LUAFPROJECT 1: recursos por ID, caminhos relativos em assets/, atlas e animações, cenas de sprites, mapas de tiles e entrada narrativa ou de cena. Arquivos são dados, não scripts Lua. O exemplo em examples/project_manifest.lua demonstra o formato; os arquivos de arte ali referenciados são ilustrativos e devem ser fornecidos pelo criador.

Projetos declarativos agora aceitam catálogo de fundos, personagens e expressões (imagem ou atlas animado), além de views narrativas. Cenas independentes aceitam regras de eventos, condições e ações registradas, com fila e limite de execução, sem scripts embutidos.

Controles por ações independentes por runtime: teclado, mouse, toque virtual, gamepad e eixos analógicos com deadzone, remapeamento por dados e ponte opcional para eventos visuais de entrada/colisões. O desafio usa teclado, toque e gamepad; não há tela de configuração de controles ainda.

UI 2D opcional por runtime: painéis, rótulos, botões e barras, com âncoras responsivas, hierarquia, captura de ponteiro e tema. O desafio usa HUD de tempo e botões de save/load. Host permite pausa explícita de atualização sem bloquear desenho; mixer oferece pausa/retomada por canal.

Extensões Lua confiáveis com dependências e limpeza reversa, diagnóstico em memória e inspeção de objetos/cenas. Infraestrutura opcional de multiplayer: protocolo de mensagens versionado e limitado, validação de schema e transporte loopback em memória. O transporte TCP opcional usa LuaSocket e snapshots autoritativos; modo offline não depende de rede.

Player de projetos integrado: ProjectPlayer carrega manifesto, preflight de recursos, palco, diálogo, escolhas, fluxo narrativo, GameHost e checkpoints, ou cena 2D com renderização e eventos de entrada. Execute `love . --project-demo` para um exemplo declarativo sem arte externa ou `love . --project` com project.lfs na raiz do filesystem LÖVE. Somente fábricas confiáveis registradas pelo host são executadas (launcher inclui challenge). A demonstração anterior permanece em `love .`.

Cenas do manifesto podem configurar câmera, mapa, bindings, botões virtuais, física Box2D (caixa/círculo) e eventos de colisão. O importador de mídia recebe bytes de arquivo selecionado e adaptador confiável de validação e criação exclusiva; retorna um novo manifesto sem sobrescrever o anterior. Interface de seleção de arquivos e adaptador de armazenamento do editor ainda não incluídos.

Apresentação declarativa de narrativas: tema, catálogos de tradução, áudio por nó e atores articulados com peças rígidas de imagem e timelines esqueléticas. O player usa backend de áudio opcional e pausa música durante jogos independentes. Rig com malha deformável disponível por manifesto e API Lua.

Cenas podem declarar HUD com botões que emitem eventos, barras e rótulos ligados a variáveis, colisores de camadas sólidas e juntas físicas. Personagens aceitam malhas com pesos por vértice. Adaptador LÖVE valida imagens e abertura/primeiro bloco de áudio importado; escrita exclusiva ainda deve ser fornecida pelo host.

Rede experimental para desenvolvimento local: instale LuaSocket e execute `lua examples/network_server.lua` e, em outro terminal, `lua examples/network_client.lua`. TCP sem criptografia/autenticação, por padrão apenas localhost; não é servidor público pronto. Reconexão explícita inicia nova sessão e recebe snapshot completo.

Auditoria em andamento (quatro passagens): [relatório e pendências](docs/CORE_AUDIT.md). Cinco passagens de auditoria concluídas; correção de encerramento validada no CI da base RC1.

Microbenchmark CPU/heap Lua (informativo): `lua tests/benchmark_core.lua`. Cache de recursos tem orçamentos configuráveis; não representa toda a memória do processo.

### Executar
Com LÖVE 11.5 instalado, na raiz do projeto: `love .`
A demonstração aceita Enter/Espaço, 1/2 ou clique/toque. O primeiro toque conclui a digitação, os seguintes percorrem as páginas e avançam a história. F5 ou botão Salvar salva; F9 ou botão Carregar carrega, inclusive no desafio demonstrativo. Tab troca slot, A alterna auto, S alterna skip de falas já lidas, H abre histórico, L alterna idioma; há controles equivalentes por toque. Os slots antigos da demo (demo) não são migrados automaticamente. No minijogo, use as setas esquerda/direita e espaço, os botões de toque ou direcional/analógico esquerdo e A do gamepad. Alcance a área verde em 30 segundos para vencer.
Testes: `lua tests/core_test.lua` , `lua tests/graphics_test.lua` , `lua tests/narrative_test.lua` , `lua tests/presentation_test.lua` , `lua tests/novel_features_test.lua` e `lua tests/map_test.lua` (Lua 5.1 ou 5.4). Execute também `lua tests/rig_test.lua`, `lua tests/rig_timeline_test.lua`, `lua tests/game_save_test.lua` `lua tests/project_test.lua` `lua tests/visual_events_test.lua` e `lua tests/action_input_test.lua`.

[Arquitetura](docs/ARCHITECTURE.md) · [Guia de API](docs/CORE_API.md) · [Checklist](docs/CORE_ROADMAP.md) · [Critérios de liberação](docs/CORE_RELEASE_GATE.md)

Ainda não é um editor comercial; exportação, ampliação da física, integração gráfica completa no editor, rigging e suporte mobile serão implementados em etapas. Não há licença comercial definida neste estágio.

## Editor 0.16 — menu e tilemaps

Documento editável, validação transacional, undo/redo limitado, armazenamento por adaptador e preview isolado em `editor/`. [API do editor](docs/EDITOR_API.md). Interface gráfica provisória; o núcleo validado permanece na branch core-1.0-rc1.

Comandos transacionais de cenas, objetos e recursos, hierarquia, renomeação com referências e seleção independente. Arquivos físicos não são apagados por comandos do documento.

Execute `love . --editor` para abrir o primeiro shell desktop. Crie/abra/salve um documento local, selecione cenas e objetos, arraste marcadores, edite transforms, desfaça/refaça e use Play/F6 para preview (Esc encerra). Layout provisório; viewport mostra origens, não sprites. Workspace local único, importação e gerenciador de projetos pendentes.

Projetos locais separados por ID; Open solicita ID. Arraste imagens/áudios na janela para importar e atribua imagem/atlas pelo botão Sprite do inspetor. Viewport mostra sprites estáticos e origens. Preview usa recursos do projeto. Importação exclusiva em um único processo, sem escrita atômica; arquivos antigos preservados.

Palco: G/R/S move/rotate/scale, roda para zoom, botão do meio para pan, Snap para grade, Fit para restaurar. Importação de imagens permite definir tamanho de frame de atlas. Transformações são aplicadas ao soltar.

Inspetor rolável com propriedades de sprite e física; aba Anim cria clips de atlas por sequência de frames, FPS e loop. Botão Anim no palco reproduz sprites sem simular física ou eventos. Timeline visual ainda pendente.

Aba Story cria nós e navega por links; inspetor edita diálogos, escolhas, condições, atores, fundos, áudio e minigames por fábrica registrada. Play executa o runtime real. Grafo livre e composição visual ainda pendentes.

Aba Objects: + Instance referencia cena visual reutilizável. Editar a fonte atualiza instâncias em nova construção; estado independente. [Arquitetura](docs/COMPOSITION.md). Core RC1 preservado em branch; main estende o manifesto de forma retrocompatível para arquivos antigos.

Na aba Story: Stage mostra cenário e atores reais, Background e + Character escolhem imagens importadas, arrastar reposiciona atores, + Dialogue insere falas, + 2 Routes transforma um final em duas escolhas, Links navega destinos. Animate reproduz animações no palco. O editor 2D continua disponível; grafo livre, timeline e atividades opcionais ainda pendentes.

No editor 2D, movimento, rotação e escala têm prévia visual durante o arraste; a transação de undo continua única ao soltar, Escape cancela.

Story > Graph: grafo de rotas em camadas com seleção de nós, pan pelo botão do meio e reconexão via Connect. Anim: miniaturas de frames de atlas, preview, FPS/loop, inserção, remoção, substituição e reordenação. Layout automático e timeline de sprites, não editor de keyframes/rigging.

Story: seletor com miniaturas, edição de texto no painel sobre o palco, cursor UTF-8, Ctrl+A, copiar/colar e Ctrl+Enter. Scenes > Inspector > Events / logic: regras, condições, ações, variáveis e teclado; execução via Play. Sem scripts embutidos.

Story > Cast: biblioteca reutilizável de personagens e expressões. Events / logic: colisões e botões de toque, configurados por dados. Hitbox mostra contornos de corpos e sensores no palco 2D.

Story > Inspector > Novel theme personaliza cores, raio, velocidade; Transition seconds altera a transição do palco. + 2D minigame conecta uma cena com regras de lógica à narrativa, usando uma variável de conclusão escalar (não inicializar até finalizar). Cada execução cria runtime independente. Saves durante esse tipo de jogo ainda não suportados; fábricas Lua antigas continuam disponíveis.

Optional activity: abre minijogo por botão ou F2 sem avançar história. Back/Escape cancela; conclusão registra resultado apenas se configurado. Test here (F7) testa nó/cena selecionados em snapshot independente, sem simular história anterior.

Draw hotspot no Inspector: posicione a atividade sobre um objeto do cenário, com rótulo opcional. History/F3 mostra falas e escolhas anteriores em modo de consulta; Escape fecha. Não altera decisões.

Novel theme > Main menu ativa tela inicial New game/Continue (slot 1). Scene > Tilemap editor cria mapa com atlas, camadas, pintura, borracha (frame 0), colisores e pan com botão do meio. Test here ignora menu.

## Editor 0.17 — navegação centrada na história
No Windows, execute Editor.bat (LÖVE 11.5 instalado). A tela História agrupa cenas, animações e jogos 2D; ações de criação ficam na parte inferior. Cena narrativa abre em modo focado, com Propriedades opcionais; F8 retorna à História. Os editores técnicos de animação/2D continuam reaproveitados nesta primeira etapa. Ainda não há timeline cinematográfica geral nem chamada arbitrária de cena a partir de jogo 2D. Núcleo sem alterações.

## Editor 0.18 — elementos contextuais
Na cena, + Elemento abre lista de cenário, personagem, diálogo, escolhas, animação de sprites, jogo 2D, áudio e conexões. Seletores por listas substituem IDs para animação/atlas e jogos. Animações de sprites podem ser aplicadas a personagem existente ou fundo sem alterar outras cenas. Escolhas após diálogo preservam primeira rota; segunda cria final. Estúdio de sprites tem palco maior e propriedades opcionais. Sem alteração no núcleo; timeline cinematográfica geral ainda não implementada.

## Editor 0.19 — diálogo e biblioteca
Edite personagem e fala em um formulário único (Tab alterna campo, Ctrl+Enter aplica, Esc cancela), sem modificar o documento até confirmar. Recursos em grade com filtros e miniaturas, renomear/remover protegido. Ao arrastar imagem enquanto escolhe cenário, personagem ou expressão, importa e aplica na cena. Atlas permanece disponível pela biblioteca. Núcleo preservado; edição cinematográfica ainda pendente.

## Editor 0.20 — estúdio 2D
O jogo 2D abre com palco, lista de objetos e propriedades recolhidas. Barra inferior alterna Objetos, Mapas, Eventos, Propriedades e Testar. + Objeto permite escolher imagem, animação de sprites, objeto vazio ou instância de composição. Opções do objeto permitem renomear, trocar imagem, ativar/desativar e remover. A engine permanece intacta; editor de eventos ainda usa formulários técnicos e timeline cinematográfica ainda não foi desenvolvida.

## Editor 0.21 — árvore de nós (Alpha 1, etapa 1)
O estúdio 2D usa hierarquia expansível, raiz selecionável, tipos derivados dos componentes e inspetor. + Adicionar nó cria Node2D, Sprite2D, AnimatedSprite2D, SceneInstance e corpos/sensores suportados. Corpos físicos devem ficar na raiz; outros nós podem ser filhos. Alterar pai mantém transformação local. Veja docs/ALPHA_1_PLAN.md para o roteiro até a versão de teste. Não é uma implementação da API Godot. Cinemática e integração avançada ainda pendentes.

## Editor 0.22 — cenas de animação
+ Nova animação cria uma composição 2D cinematográfica com árvore de nós, palco e inspetor compartilhados. Animações de sprites continuam em seção própria. Cenas cinematográficas são separadas de jogos 2D, sem física/eventos/mapas, e podem ser reutilizadas como composição visual estática. O manifesto aceita metadados opcionais; projetos antigos continuam compatíveis com a versão nova. Testar palco ainda não executa uma timeline cinematográfica. A branch core-1.0-rc1 permanece intacta.

## Editor 0.23 — timeline cinematográfica inicial
Cenas de animação têm timeline de transformações por nó (x, y, rotação em radianos, escala X/Y), duração, playhead, reprodução e keyframes editáveis. Selecione nó e propriedade, escolha tempo e + Keyframe. Clique no diamante para selecionar; Remover key remove a chave nesse tempo. Feche Timeline para editar pose base no palco. Testar animação reproduz transformações e para no fim. Interpolação linear (step disponível no formato). Sprites continuam independentes; áudio/câmera/opacidade e chamadas da VN ainda pendentes. Cenas instanciadas permanecem composições estáticas. Projetos anteriores legíveis; branch RC1 não modificada.

## Editor 0.24 — integração cinematográfica
No editor de cena narrativa, + Elemento > Animação lista cenas cinematográficas e sprites. Cenas cinematográficas podem executar na sequência da fala (ou antes do final) e retornar automaticamente, ou abrir como atividade opcional com botão/hotspot. Reutilização por referência, sem variáveis artificiais de resultado. Não é necessário renderizar vídeo. Salvamento durante cinematográfica em andamento não é suportado, assim como jogos declarativos sem checkpoint. Não há ainda chamada arbitrária de cena narrativa de dentro de jogo 2D, nem animação de instâncias aninhadas. Branch RC1 preservada.

## Editor 0.25 — jogo chama narrativa
Em Eventos, crie uma regra e use + Chamar cena narrativa. Escolha diálogo/escolha/final e, opcionalmente, mapeie uma variável global da narrativa para uma do jogo. A sessão narrativa é isolada, o jogo fica suspenso e retorna ao chegar ao final. Esc cancela a chamada (sem resultado); eventos story.returned, story.cancelled e story.failed permitem reagir. Use eventos pontuais, não update incondicional, para evitar repetir chamadas. Limite de quatro níveis de chamadas; não há persistência do jogo suspenso, áudio da narrativa chamada ou incorporação arbitrária de nós. Branch RC1 intacta.

## Editor 0.26 — acabamento de interface
Eventos por listas: gatilhos, ações, nós, variáveis, tipos de valores e condições. Inspetor organizado em grupos, seleção de textura e pai sem digitar IDs, marcadores coloridos por tipo, timeline central e rótulos recortados. Estilo escuro azul/cinza inspirado no Godot, sem importar código ou ícones do Godot. Corrigida expectativa do teste 0.25: o frame que dispara a chamada termina antes da suspensão. Validação 0.26 pendente. Ainda não há verificação manual no Windows.

## Editor 0.27 — estabilidade do salvamento
O editor verifica os bytes gravados no manifesto e no backup antes de considerar um salvamento bem-sucedido. Uma nova tentativa após gravação incompleta não substitui o backup por um manifesto inválido. Se houver falha, o documento permanece com alterações não salvas. Recuperação manual: com o editor fechado, preserve uma cópia dos arquivos e, se necessário, restaure um `project.lfs.bak` válido como `project.lfs` na pasta do projeto. A gravação continua não atômica e não oferece proteção entre processos. Testes de regressão adicionados; CI e validação manual no Windows pendentes.

## Editor 0.28 — regressão integrada
Adicionado `lua tests/editor_alpha_flow_test.lua` (Lua 5.1/5.4 no CI). Exercita criação via comandos do editor, gravação/reabertura, undo/redo, rejeição de links inválidos, cinematográfica com duas propriedades, cena 2D reutilizando composição, caminhos de vitória/derrota e pular jogo, save/load e isolamento do preview. O teste não substitui o fluxo manual da interface no Windows nem a amostra distribuível da Alpha. CI 0.27 aprovado; CI 0.28 pendente.

## Editor 0.29 — demonstração Alpha 1
Execute `love . --alpha-demo` para jogar Estação de sinal: diálogo, animação, escolha e desafio 2D. Use Espaço/Enter para avançar, 1/2 para escolher, seta direita para mover e Enter para confirmar (ou os botões na tela). `Editor.bat --alpha-sample` ou `love . --editor --alpha-sample` instala uma cópia editável no armazenamento local, ou reabre a existente sem sobrescrever alterações. Arte original simples incluída. Sem checkpoints durante cenas declarativas; não é uma release final. CI 0.28 aprovado; CI 0.29 e Windows manual pendentes.

## Editor 0.30 — preparação da Alpha
Corrigida a cópia de assets no teste gráfico (CI 0.29 falhou por arquivo ausente no ambiente temporário). `Editor.bat` abre o editor, `Demo.bat` joga a demonstração e `Sample.bat` abre a cópia editável. Requer LÖVE 11.5 instalado. `python scripts/package_alpha.py` gera `.love` e ZIP de código em `dist/`; o CI publica os dois como artefatos após aprovação dos testes. Não inclui executável do LÖVE nem é instalador autônomo. [Checklist Windows](docs/ALPHA_1_WINDOWS.md). CI 0.30 e teste manual pendentes; nenhuma release final criada.

## Editor 0.31 — validação da distribuição
Novo diagnóstico `love . --alpha-check`: executa a demonstração no backend real, testa animação, botões do minijogo por mouse, vitória, derrota e rota sem jogo, sem gravar documentos ou saves. CI exige o diagnóstico no `.love` e no ZIP extraído antes do upload dos artefatos, e inclui `SHA256SUMS.txt`. O pacote continua dependente de LÖVE 11.5. CI 0.30 ainda em execução durante a preparação; 0.31 pendente. Homologação Windows e release pública pendentes.

## Editor 0.32 — reconstrução dos ambientes
Referências aprovadas: VN simples inspirada no Kocho e áreas 2D/animação inspiradas na organização desktop do Godot. Cabeçalho compacto, navegação de projeto por categorias à esquerda, lista de cenas narrativas ao lado do palco, ações da fala abaixo, árvore compacta e recursos no canto inferior esquerdo, inspetor à direita e timeline abaixo do palco. Eventos/mapas em modos locais. Sem alterar runtime ou branch alpha-1. CI e avaliação visual pelo criador pendentes.

## Editor 0.33 — fluxo de criação confirmado
Correção do layout 0.32: Projetos em uma tela, História com lista única das cenas narrativas, animações, sprites e minigames, três ações de criação no rodapé. Editor narrativo sem barra lateral: palco, ferramentas da cena embaixo e opções avançadas em telas próprias. O inspetor, árvore e timeline permanecem nos ambientes 2D/animação. Nenhuma alteração de runtime ou formato. CI 0.32 aprovado (48194311104); CI 0.33 e avaliação visual pendentes.

## Editor 0.34 — navegação do fluxo confirmado
A abertura normal inicia em Projetos, sem abrir automaticamente o primeiro projeto; a amostra explícita continua abrindo História. Projetos legados permanecem acessíveis. História mantém as três ações no rodapé, oferece rolagem com mouse e setas e restaura a posição da lista ao voltar de um elemento. Seletores contextuais não deixam ações globais disponíveis atrás deles. Teste de capturas agora percorre as linhas clicáveis reais de projeto, narrativa, animação e minigame. CI 0.33 aprovado (48199116767), capturas disponíveis no artefato 16236086166; CI 0.34 pendente. Não há homologação visual do criador ainda.

## Editor 0.35 — edição narrativa direta
Preserva o fluxo 0.34. Clique na caixa de diálogo do palco para editar a fala ou as escolhas. Criação de duas escolhas em um formulário único, com validação de textos e uma transação de histórico. Escolhas existentes podem ter texto e destino alterados por seletores contextuais, mantendo demais atributos. Não requer digitar IDs de destino. Testes de interação e três capturas adicionais. CI 0.34 aprovado (48200413302); 0.35 pendente. Sem alterações no runtime, no formato ou na Alpha 1.

## Editor 0.36 — foco visual novel
Minigames e animações independentes ficam fora da criação padrão. Acesso às ferramentas legadas pelo menu Projeto; nenhum recurso ou referência existente é excluído. Nova camada editor/ui.lua centraliza cores, botões, estados hover, bordas, campos, superfícies de diálogo, linhas e indicador de rolagem. Mantida a organização Projetos > História > Cena. Corrigido caminho de edição de escolhas com comando transacional patchChoice. CI 0.35 falhou no teste de edição de texto de escolha (48206042154); CI 0.36 pendente. Ainda não é uma biblioteca completa, nem homologação visual ou Windows.

## Editor 0.37 — controles e ícones
Ícones vetoriais originais reutilizáveis sem dependências, botões com ícone e texto, indicadores de navegação e listas mais legíveis. Corrige o filtro de entrada de uma linha que interpretava barras invertidas literais no padrão Lua e removia r/n; regressão explícita para nomes e escolhas. CI 0.36 falhou no texto da escolha (48216092401); 0.37 pendente. Foco VN mantido, ferramentas legadas opcionais, sem mudanças no runtime.
