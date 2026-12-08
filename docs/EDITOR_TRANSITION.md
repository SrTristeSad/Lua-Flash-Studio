# Transição para o Lua-Flash Studio Editor

Base: core-1.0-rc1, commit 6b3c70ac9886b15ea9b0fd151a596bc75d1ea5cf. O código do núcleo permanece independente; o editor consome suas APIs e o manifesto LUAFPROJECT 1. Esta é uma proposta técnica de sequência, não um design visual aprovado.

## Primeiro incremento sugerido
1. Camada de documento editável: abrir/criar projeto, estado de edição separado do runtime, validação, serialização, undo/redo.
2. Shell desktop do editor: área de trabalho, lista de cenas/recursos, viewport, inspetor. A aparência, organização definitiva e tecnologia da interface ainda dependem de decisão do criador.
3. Preview isolado: instanciar ProjectPlayer a partir de cópia validada; encerrar preview sem alterar o documento.
4. Importação: seleção de arquivos e armazenamento exclusivo por adaptador de autoria; reutilizar MediaImport/MediaLove.
5. Ferramentas narrativas e 2D: diálogo/escolhas, sprites e mapas, eventos visuais, timeline; rigging avançado opcional.
6. Testes de projetos reais, empacotamento e homologação física.

## Fronteiras
- O editor não escreve dados dentro da engine original Lua-Flash.
- Não executar scripts de projetos não confiáveis.
- Não substituir o GameHost por uma interface narrativa obrigatória.
- Não tornar rede dependência do runtime offline.
- Não antecipar publicação comercial, licença, suporte móvel certificado ou multiplayer público.

## Editor 0.1
Documento, workspace e preview implementados em editor/. Consulte [EDITOR_API.md](EDITOR_API.md). Testes Lua 5.1/5.4 aprovados no CI 47936817294. Próxima etapa: comandos especializados de edição e shell visual, sem fixar design unilateralmente.

## Editor 0.2
Comandos de projeto/cenas/objetos/recursos e seleção independente implementados em editor/. Referências reescritas em renomeações e protegidas em exclusões; CI aprovado 47937655855. Próxima etapa: shell visual e integração de armazenamento/importação.

## Editor 0.3
Shell desktop funcional provisório em LÖVE: controller, listas, inspetor, viewport de marcadores, edição e preview. Executar love . --editor. Sem design final, sprites na edição ou gerenciador de projetos/importação. CI aprovado 47938256405.

## Editor 0.4
Projetos locais separados, backup simples, importação por drop, backends de mídia escopados e sprites estáticos no viewport. CI aprovado 47938786883. Próxima etapa: ferramentas de cena e recursos avançados.

## Editor 0.5
Ferramentas de palco, zoom/pan, snap, seleção por retângulo de sprite, rotação/escala e importação de atlas. CI pendente. Próxima etapa: propriedades de sprite, animações e componentes de cena.

## Editor 0.6
Inspetor rolável, propriedades de sprite, corpos físicos, dimensões/gravidade de cena, editor textual de clips por atlas e reprodução de sprite no palco. CI aprovado 47940439354; próxima etapa: ferramentas narrativas e edição gráfica de frames/timeline.

## Editor 0.7
Comandos narrativos, navegador de conexões e inspetor de nós, escolhas, ramificações, catálogos, atores, áudio e minigames por fábrica. CI aprovado 47941218671. Prioridade reformulada: composição reutilizável antes de ampliar grafo narrativo.

## Editor 0.8 — composição
Instâncias visuais de cenas reutilizáveis, integração editor/runtime, limites e validação. [Arquitetura e limitações](COMPOSITION.md). CI aprovado 47944349152.

## Editor 0.9 — autoria visual de VN
Palco narrativo real, seleção de imagens importadas, posicionamento por mouse, criação rápida de diálogo e duas rotas a partir de final. Links preservados; animação de sprites/rig no palco opcional. Editor 2D permanece independente. CI pendente. Próxima prioridade: grafo de rotas, edição direta de texto e timeline visual; em paralelo, atividades 2D opcionais e sinais. Interface ainda provisória.

Ferramentas 2D: durante arraste, transformações temporárias são renderizadas em objetos e descendentes; documento só muda ao soltar. Escape cancela. Teste gráfico cobre visualização sem alterar revisão. CI pendente para este complemento.

## Editor 0.10 — rotas e timeline de sprites
Grafo automático em camadas, nós desconectados, ciclos, navegação por seleção, pan com botão do meio, reconexão de destinos sem perder condições/opções. Timeline na aba Anim com preview do atlas, seleção de frame, reprodução, FPS, loop, inserção/substituição/remoção e reordenação. Sem layout livre persistente, edição de keyframes de transformação ou rigging visual. CI 0.9 aprovado 47947844200; CI 0.10 pendente. Próxima prioridade: edição de texto, biblioteca visual e teste de projeto completo; em 2D, eventos e atividades opcionais.

## Editor 0.11 — autoria e eventos
VN primeiro na barra, miniaturas no seletor de imagens, edição de diálogo em painel sobre palco e cursor UTF-8, teclas de navegação, seleção total e clipboard no launcher. Scene > Inspector > Events / logic: regras por evento, variáveis, condições, ações set/add/emit/enable/transform/play e bindings de teclado, validados pelo manifesto. Alterações transacionais; não é programação visual por blocos, não inclui edição de colisões ou subcenas ativas. CI 0.10 aprovado 47948310967; CI 0.11 pendente.

## Editor 0.12 — catálogo de personagens e controles 2D
Story > Cast: personagens reutilizáveis, miniaturas de expressões, escolha sem perder transformações, adicionar/renomear/remover expressões com proteção de referências. Events / logic: criar/editar/remover regras de colisão de corpos e botões de toque normalizados; vinculados ao runtime existente. Hitbox no palco mostra caixas/círculos e sensores. Não é editor de malha/rig nem editor de geometria por arraste. CI 0.11 aprovado 47950157639; CI 0.12 pendente. Próximo: tema e interface da VN, preview de rota e atividades 2D opcionais.

## Editor 0.13 — tema e integração de cenas 2D
Story > Inspector > Novel theme: cores RGBA, raio e velocidade de texto, amostra e palco com tema real; duração por nó. + 2D minigame insere cena declarativa após fala ou antes de final, usando GameHost e Player 2D independente. Uma variável de lógica escalar não nil conclui a atividade e retorna à narrativa; pode ser false. Não inicializar essa variável antes de terminar. Escolhas podem tornar o caminho opcional; ainda não há abertura livre de atividade durante qualquer fala, nem checkpoint de cenas. Manifesto games aceita true (fábrica externa) ou {scene,result}; arquivos antigos continuam válidos, RC1 não lê nova declaração. CI 0.12 aprovado 47950557923; CI 0.13 pendente.

## Editor 0.14 — atividades opcionais e teste localizado
Story > Inspector > Optional activity: botão em nó visível, F2 ou clique abre cena independente, Escape ou Back cancela, resultado escalar opcionalmente escrito em variável global. Narrativa e áudio pausados, sem avanço de nó, sinais activity.started/finished/cancelled para Lua confiável. Save/load bloqueados durante atividade. Botão fixo no topo (não hotspot livre). Redimensionar/trocar idioma durante atividade recompõe diálogo na volta. Test here/F7 inicia snapshot no nó visível ou cena selecionada; variáveis iniciais, sem reconstruir histórico/condições anteriores. CI 0.13 aprovado 47951946755; CI 0.14 pendente.

## Editor 0.15 — hotspots e histórico
No nó com atividade: Draw hotspot permite arrastar retângulo sobre o palco; coordenadas normalizadas, rótulo opcionalmente oculto e retorno ao botão fixo. Uma atividade por nó, retângulo simples, botão History tem prioridade em caso de sobreposição; F2 permanece acessível. Histórico F3 ou History, navegação por entrada/página, leitura de falas e escolhas (até 200 transições), suspende atualização narrativa sem modificar estado; áudio continua. Não é rollback. CI 0.14 aprovado 47952899477; CI 0.15 pendente.

## Editor 0.16 — menu e tilemaps
Novel theme > Main menu ON/OFF: menu inicial opcional com título, New game, Continue (slot 1), sem avanço de história antes de iniciar. Test here ignora menu. Scene > Inspector > Tilemap editor: cria/associa mapa de atlas, camadas, pintura/borracha com undo por pincelada, seleção de frame, pan, sólido e colisão gerada; palco 2D renderiza mapa. Grade ortogonal finita, sem redimensionar/reordenar camadas ou tiles animados; menu sem fundo personalizado ou galeria. CI 0.15 aprovado 47954259832; CI 0.16 pendente.

## Editor 0.17 — reformulação de navegação
Tela Projetos, História central com seções e criação na barra inferior, edição focada de cena, propriedades opcionais, rotas, acesso contextual a animações, recursos, jogos 2D, objetos, mapas e eventos. Editor.bat para Windows. Sem alterações ao runtime ou formato de projeto. A interface técnica anterior é reaproveitada nas áreas especializadas; rótulos internos ainda parcialmente em inglês. CI 0.16 aprovado 47955049521, 0.17 pendente.

## Editor 0.18 — criação contextual
Seletores reutilizáveis de recurso/anim/clip/alvo/jogo/modo, menu + Elemento na cena, transações atômicas de animação no catálogo e escolha depois da fala. Editor de sprites focado, propriedades opcionais. Jogo 2D ainda exige evento de conclusão; não suporta chamar cena diretamente do jogo nem timeline cinematográfica. CI 0.17 aprovado 47960348401; 0.18 pendente.

## Editor 0.19
Formulário de fala com dois campos e commit único, biblioteca visual filtrável, importação contextual de imagem estática para palco; importação e aplicação são transações separadas. Teste gráfico LÖVE cobre editar/cancelar, biblioteca e navegação. CI 0.18 aprovado 47961081555; 0.19 pendente. Não altera runtime, formato ou timeline.

## Editor 0.20 — espaço 2D focado
Palco e lista de objetos com miniaturas; painel técnico opcional, seleção de cenas por lista, criação de objetos por recursos existentes em transação única, navegação contextual para mapa/eventos e teste. Smoke LÖVE ampliado. CI 0.19 aprovado 47961526646; 0.20 pendente. Não altera runtime, manifesto ou branch RC1.
