# Critérios de liberação do Core 1.0

Proposta técnica para candidato de desenvolvimento, não homologação comercial.

## Obrigatórios para declarar candidato
- CI verde no commit exato: sintaxe Lua 5.1, suites 5.1/5.4, TCP localhost, Box2D e gráficos LÖVE.
- Smoke do launcher declarativo: narrativa, escolhas, entrada em gameplay independente, resize e encerramento.
- Regressões de saves, falha de backend durante preparação, limites de dados/cache, UTF-8 e eventos.
- Documentação de API, execução e limitações; nenhum defeito bloqueante conhecido nos caminhos testados.
- Relatório de auditoria revisado, sem prometer FPS ou plataformas não testadas.

## Pendentes sem impedir testes privados do candidato
- Homologação em Windows, Android e iOS físicos; legibilidade, GPU, áudio, touch e gamepad em hardware real.
- Editor visual, seletor de arquivos e writer exclusivo de autoria, empacotamento/exportação.
- Multiplayer de produção: autenticação, TLS, heartbeat, abuso, WAN e carga real; TCP atual só para ambiente confiável.
- Licença e revisão de direitos antes de distribuição externa. Nenhuma licença escolhida pelo assistente.

## Decisão
0.9.19 prepara os critérios; não cria tag 1.0 nem afirma aprovação do CI antes do resultado. A revisão seguinte deve confirmar o CI e tratar qualquer falha antes de rotular candidato.

## Verificação 0.9.20
- CI 0.9.19 falhou no encerramento gráfico após os demais testes aprovados. Não elegível para RC1.
- Correção de callbacks do launcher após close e teste de regressão adicionados na 0.9.20. Elegibilidade depende de CI completo verde no commit exato, inclusive smoke gráfico. Nenhuma tag criada.

## Resultado — Core 1.0 RC1
- Commit validado: `6b3c70ac9886b15ea9b0fd151a596bc75d1ea5cf` (código identificado como 0.9.20).
- [CI 47936096514](https://github.com/SrTristeSad/Lua-Flash-Studio/actions/runs/47936096514): concluído com sucesso, incluindo sintaxe, 27 suites em Lua 5.1/5.4, TCP localhost, microbenchmarks, Box2D e smoke gráfico do launcher com eventos tardios.
- [Branch core-1.0-rc1](https://github.com/SrTristeSad/Lua-Flash-Studio/tree/core-1.0-rc1) criada e verificada no commit exato. Não é tag nem GitHub Release; a integração disponível não oferece criação de tags/releases. Não modificar esta referência durante o desenvolvimento do editor.
- Elegível como candidato de desenvolvimento nos caminhos automatizados. Não equivale a versão 1.0 final, homologação física, segurança de rede pública ou autorização de distribuição.
