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
