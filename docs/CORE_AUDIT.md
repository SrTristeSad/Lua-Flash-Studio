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
