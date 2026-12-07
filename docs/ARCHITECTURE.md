# Core 0.3 — arquitetura experimental

Visual novels são a prioridade. O motor Lua/LÖVE compartilha cenas, objetos, componentes e eventos com jogos 2D e animações. O editor não é requisito para executar o motor.

## Implementado neste estágio
- Registro de cenas e transição entre atualizações.
- Objetos hierárquicos, componentes, eventos síncronos e atualização ordenada.
- Narrativa declarativa: fala, escolha, fim, variáveis escalares e snapshot em memória.
- Reprodução lógica de animações de sprites (sem renderização de atlas nesta etapa).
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

## Próximos estágios
1. Integrar renderização ao jogo de exemplo, importador e controles de jogo; validar LÖVE real.
2. Narrativa: personagens e expressão visual, transições, variáveis locais, localização, interface responsiva e recuperação de saves.
3. Física Box2D, câmera, tilemaps, partículas, iluminação, áudio e navegação.
4. Animação por esqueletos, rigging e deformação de malhas; integração com timeline e estados.
5. Eventos visuais, scripts opcionais com fronteiras de confiança, editor desktop/mobile, exportadores.
6. Rede opcional e extensões.

Não incluir editor de desenho vetorial ou sistemas exclusivamente 3D. Não executar código Lua arbitrário de arquivos de projeto não confiáveis. A demonstração não é o editor comercial. O save narrativo usa um adaptador de filesystem (LÖVE na demo); não é um save completo de jogo 2D. A hierarquia compõe transformações via módulo transform; ainda não há editor, física ou animação esquelética.

## Reutilização
Os dois módulos em engine/inherited são cópias do repositório do próprio usuário, Lua-Flash, sem alteração upstream. Não presumir licença de terceiros; revisar avisos e direitos antes de distribuição comercial.

- Origem: player-lua/src/sprite_tween.lua — blob 9204ed8cf8d28d7862299ce109d99dc3ccc6a999

- Origem: player-lua/src/sprite_transform.lua — blob 4ccf1fc228bbd3d9e8693b79b12c81edcf13a334
