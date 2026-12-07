# Escopo de finalização do núcleo (rumo a 1.0)
O foco é a execução de visual novels e gameplay 2D independente em Lua/LÖVE. Editor comercial, publicação em lojas, 3D e desenho vetorial estão fora do escopo. O Lua-Flash original é somente referência. Cada item exige documentação, teste automatizado e CI verde; itens parciais permanecem abertos.

## Entregas verificáveis
- [x] Cenas, hierarquia, eventos, sprites, transformações, câmera, atlas e recursos básicos (0.1-0.2).
- [x] Narrativa básica, escolhas/condições, palco, diálogos, localização, áudio e slots narrativos (0.3-0.5).
- [x] Box2D opcional, tilemaps, câmera e GameHost independente (0.6-0.7.1).
- [x] Partículas, shaders, luz radial e A* básico (0.8; CI 47856327739).
- [x] Rig 2D: FK, IK de dois elos, anexos rígidos, pesos CPU e renderização integrada (0.9.0, CI verde); timeline, crossfade e estados (0.9.1, CI verde 47870404735); integração de personagens narrativos e exemplo procedural (0.9.2, CI verde 47881272913).
- [x] Capítulos, chamadas/retornos, variáveis locais/globais, versionamento e compatibilidade de saves narrativos (0.9.3, CI verde 47895524602).
- [x] Persistência de gameplay opt-in, estado seguro por dados, retomada e integração com história; teste de save/load em jogo independente (0.9.4, CI verde 47896286972).
- [ ] Manifesto versionado, referências de recursos, importação de mapas, validação de paths e limites; execução de cenas/histórias declarativas (0.9.5, CI verde 47897655697). Catálogo narrativo e views (0.9.6, coberto pelo CI verde 47906529089); player básico integrado (0.9.11, CI verde 47923962231); importador por bytes/adaptador e configuração de cenas (0.9.12, CI verde 47924903577); rig rígido, áudio, tema e traduções declarativos (0.9.13, CI verde 47925580405); HUD, malhas, tiles/juntas e adaptador de decodificação LÖVE (0.9.14, falha de sintaxe corrigida; CI verde 0.9.15 47931895644); armazenamento exclusivo e UI de autoria pendentes.
- [ ] Eventos visuais por dados, ações/condições registradas, API Lua e limites (0.9.6, coberto pelo CI verde 47906529089); adaptadores opt-in de input/colisões (0.9.7, CI verde 47906529089); integração de eventos de entrada no player de cena (0.9.11, CI verde 47923962231); configuração declarativa de controles/colisões (0.9.12, CI verde 47924903577).
- [ ] Input por ações e remapeamento, teclado, toque, mouse e gamepad (0.9.7, CI verde 47906529089); UI responsiva de runtime independente, pausa de áudio por canal e lifecycle explícito (0.9.8, CI verde 47914780379).
- [ ] Melhorias de física, iluminação por luz/oclusão, partículas e navegação (0.9.9, CI verde 47915722067); benchmark em hardware pendente.
- [ ] Extensões confiáveis, logging/diagnóstico e inspeção; infraestrutura opcional de mensagens e loopback isolada do modo offline (0.9.10, CI verde 47922139903). TCP opcional, snapshots autoritativos e reconexão explícita (0.9.15, CI verde 47931895644). Depurador visual, autenticação/TLS e homologação de rede pública pendentes.
- [x] Auditoria de compatibilidade Lua 5.1/5.4 e LÖVE 11.5, testes reais gráficos/físicos, demonstrações integradas, documentação de API, regressões e limites.
- [x] Candidato Core 1.0: CI verde no HEAD, nenhum defeito bloqueante conhecido, documentação de execução e relatório de auditoria; homologação em dispositivos físicos explicitamente identificada se indisponível.

Primeira passagem de auditoria (0.9.16): validação estrutural de checkpoints, limites de variáveis/contatos, códigos de entrada e cleanup; relatório em [CORE_AUDIT.md](CORE_AUDIT.md). CI verde 47932402240. Segunda passagem (0.9.17): orçamentos de cache, áudio, recuperação gráfica e microbenchmark informativo; CI verde 47932816297. Terceira passagem (0.9.18): persistência de música, validação UTF-8, viewport e carga de 32 peers em memória; CI verde 47933596960. Quarta passagem (0.9.19): paginação, load com mixer candidato, smoke do launcher e documentação; CI 47935243638 falhou no encerramento gráfico. Correção 0.9.20: proteção de callbacks tardios e regressão; CI verde 47936096514. RC1 preservado na branch core-1.0-rc1. Ver [critérios de liberação](CORE_RELEASE_GATE.md).

## Decisões e bloqueios
- Nenhuma aprovação necessária nesta etapa. Rig utiliza transformações rígidas (translação/rotação), sem escala de osso; escala de objeto continua disponível.
- Nenhuma licença de distribuição definida; não alterar sem aprovação. Revisão de direitos é pré-requisito de distribuição, não de testes privados do núcleo.
- Nenhuma homologação física Android/iOS/desktop foi realizada. Não confundir smoke Linux com suporte comercial.
