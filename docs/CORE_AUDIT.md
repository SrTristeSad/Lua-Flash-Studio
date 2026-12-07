# Auditoria do núcleo — passagem 1 (0.9.16)

Escopo: revisão direcionada de fronteiras de dados, saves, input, filas, lifecycle e rede a partir do HEAD 956ff4d. Não equivale a auditoria integral de todos os módulos ou certificação de segurança.

## Achados e correções
| Achado | Impacto | Correção |
|---|---|---|
| Slots validavam só o nó narrativo, não o envelope interno de gameplay | save incompatível podia aparecer pronto e substituir backup | Checkpoint.decode compartilhado por Host e Slots; valida ID, versão, estado, campos e tamanho |
| Set/add podiam ultrapassar 1024 variáveis | limite documentado não aplicado em execução | atribuição limitada para ações nativas |
| Nome de ação e código físico usavam mesma gramática | teclas de pontuação podiam gerar erro | validação separada de códigos |
| Falha de fechamento podia impedir limpeza de outros módulos | vazamento de recursos | Player e Host tentam fechar todos os módulos e relançam primeiro erro |
| Candidato de load herdava stage antigo antes de inicializar | limpeza de candidato podia afetar palco ativo | candidato inicia sem stage |
| Contatos de Box2D acumulavam fila sem teto | pico de memória e processamento | teto 8192; overflow sinaliza erro após retorno do backend, sem executar callback Lua de erro dentro do Box2D |

## Testes
- tests/audit_regression_test.lua: pontuação, limite de variáveis, saves inválidos e backup, limpeza após erro.
- CI anterior 47931895644 da 0.9.15 estava em execução durante a revisão. CI de 0.9.16 deve validar o conjunto completo; não declarar aprovação antes do resultado.

## Limites e pendências
- Auditoria adicional: validação de UTF-8/strings, layout em telas pequenas, restauração de áudio, limites e cleanup de recursos gráficos, rede sob carga, cenários de transição e medição de desempenho.
- Transporte TCP é experimental, sem TLS/autenticação, heartbeat, identidade persistente ou controle temporal de abuso. Não expor publicamente.
- Decoder de mídia não garante limite antes de decodificação; armazenamento exclusivo depende do host. Sem licença de distribuição definida.
- Testes Linux automatizados não substituem homologação Windows/Android/iOS nem benchmarks em hardware real.
- Não alterar o Lua-Flash original. Não iniciar editor visual ou declarar 1.0 até regressões e escopo mínimo estarem resolvidos.


## Passagem 2 — renderização, áudio e memória (0.9.17)

A versão 0.9.15 passou no CI 47931895644; a 0.9.16 passou no CI 47932402240. A falha de sintaxe da 0.9.14 foi corrigida e sua suíte coberta pelos testes posteriores.

- Cache de imagens e atlas: orçamentos acumulados padrão de 512 imagens, 64 Mi pixels (aprox. 256 MiB em RGBA8 sem mipmaps) e 131072 quads. Configuráveis via Resources.new(graphics,options) ou Player options.resourceBudget. registerImage registra também imagens procedurais. Cache rejeita imagem acima do orçamento após carregamento, não antes do decode; não é medição de VRAM, não inclui meshes/canvases, e clear apenas solta referências, preservando usuários externos. Player limpa somente cache próprio ao fechar. Não mutar images/atlases diretamente.
- Áudio: mesma música reaproveita playhead mas aplica ganho/loop novos. Fonte nova é preparada e iniciada antes da troca; se preparação ou play falhar, faixa velha permanece. Se stop do backend falhar, não há garantia de rollback físico. stop e stopAll tentam todos os Sources, retiram registros e relançam primeiro erro. Fontes não são explicitamente liberadas porque API retorna objetos ao host; GC mantém referências externas válidas.
- Partículas: draw restaura pilha gráfica mesmo em erro e lê dimensões da textura uma vez por draw. Luz: feedback detectado antes de resize, shader externo desativado dentro do build; resetCanvases solta referências internas sem invalidar retornos usados pelo host.
- Teste audit_render_audio_test.lua cobre orçamento, troca de faixa, falha de stop e restauração gráfica. benchmark_core.lua mede CPU/heap Lua de cenas, partículas e A* de forma informativa no CI; sem limiar artificial de tempo. Resultados ainda não coletados neste commit, não confundir com FPS/VRAM ou benchmark de dispositivos.
- Pendências: stress de rede, testes de transição de player (incluindo áudio de save e viewport), auditoria de textos UTF-8/layout, armazenamento exclusivo de autoria, documentação consolidada, execução em hardware físico. Rede pública e licença permanecem fora da homologação.


## Passagem 3 — integração (0.9.18)
CI 0.9.17 (47932816297) aprovado. Microbenchmarks do runner, Lua 5.1 / 5.4: cena de 1000 objetos, 120 updates: 93,215 / 76,173 ms total; partículas, 600 updates: 75,842 / 37,141 ms, 530 registros alocados; A* diagonal 128x128, 60 buscas: 92,145 / 54,382 ms. Não são FPS nem testes de hardware móvel.
- Novo envelope LUAFPLAYER 1 guarda diretiva de música herdada, inclusive durante minigame; slots antigos continuam legíveis. Sem playhead, sem repetição de efeito ao carregar. Legado tenta inferir música dos últimos 200 nós de histórico. Saves novos de Player exigem versão compatível e validador de apresentação, inclusive na inspeção de Slots. Faixa reinicia ao carregar; não persiste posição ou término natural de faixa não-loop.
- Textos de diálogo, opções, traduções e widgets validados por UTF-8 escalar compartilhado; dados binários gerais continuam permitidos. Layout evita dimensões negativas em viewport pequeno; fonte pode continuar maior que espaço disponível, não é homologação de legibilidade.
- NetSync isola falha de envio de snapshot por peer, copia ordem de poll para tolerar remoções em callbacks, limpeza de sessão não interrompe demais peers quando callback de desconexão falha (detach retorna erro secundário). Teste de 32 peers em memória, 640 comandos e fila saturada; TCP real já aprovado, stress de TCP real/WAN não realizado. Sem TLS/autenticação ou heartbeat.
- Testes de regressão para persistência de áudio, checkpoint e retomada, UTF-8 inválido, viewport pequeno e carga em loopback. CI pendente. Ainda faltam revisão final de transações de carregamento em falhas de backend, opções longas em tela pequena, dispositivos físicos, documentação final e critérios de liberação.


## Passagem 4 — preparação de candidato (0.9.19)
CI 0.9.18 aprovado (47933596960). Escolhas agora são paginadas por linhas do wrap, com fragmentos de opções longas preservando o índice original; teclado numérico e toque usam o mesmo layout. Load prepara mixer candidato independente e preserva runtime ativo em falha de abertura de áudio. Depois de commit, tenta todos os cleanups antigos e retorna aviso secundário. Serviços/fábricas confiáveis não são transacionais, fontes podem tocar brevemente durante preparação, playhead não preservado. Falha de preparação visual/áudio não tenta backup adicional automaticamente. O slot inspect usa o validador de apresentação do player. Teste de regressão de áudio, paginação e inspeção, e smoke real do launcher com resize e gameplay adicionados ao CI (a confirmar). Guias CORE_API.md e CORE_RELEASE_GATE.md definem critérios e limites. Ainda sem tag 1.0 ou homologação física.

## Passagem 5 — correção do encerramento (0.9.20)
CI 0.9.19 (47935243638): suites Lua, TCP, benchmark e Box2D passaram; smoke gráfico executou narrativa, gameplay e resize, mas falhou depois de fechar o player. O log registra callback de mouse em examples/project_launcher.lua:38 atingindo assert de Player:dispatch após close. Correção: callbacks do adaptador LÖVE não encaminham eventos, update, draw ou resize após close; quit idempotente. API do Player permanece estrita. Regressão em Lua 5.1/5.4 e smoke LÖVE com eventos tardios explícitos. CI do novo commit pendente. Não criar RC1 antes de CI verde.

## Resultado do pré-candidato
CI 0.9.20 (47936096514) passou integralmente; regressão de encerramento confirmada, incluindo eventos após close e smoke gráfico LÖVE. A branch core-1.0-rc1 referencia o commit 6b3c70ac9886b15ea9b0fd151a596bc75d1ea5cf, sem mudança no código testado. Limitações anteriores permanecem registradas; nenhum teste físico novo foi realizado.
