# Core 0.1 — arquitetura experimental

Visual novels são a prioridade. O motor Lua/LÖVE compartilha cenas, objetos, componentes e eventos com jogos 2D e animações. O editor não é requisito para executar o motor.

## Implementado neste estágio
- Registro de cenas e transição entre atualizações.
- Objetos hierárquicos, componentes, eventos síncronos e atualização ordenada.
- Narrativa declarativa: fala, escolha, fim, variáveis escalares e snapshot em memória.
- Reprodução lógica de animações de sprites (sem renderização de atlas nesta etapa).
- Cópias isoladas dos módulos de tween e geometria de sprites do Lua-Flash original.
- Demonstração LÖVE com diálogo e escolha.

## Próximos estágios
1. Recursos, transformações hierárquicas, renderização de sprites, camadas e input unificado.
2. Narrativa: condições, histórico, retorno de minijogos, persistência versionada, localização e UI responsiva.
3. Física Box2D, câmera, tilemaps, partículas, iluminação, áudio e navegação.
4. Animação por esqueletos, rigging e deformação de malhas; integração com timeline e estados.
5. Eventos visuais, scripts opcionais com fronteiras de confiança, editor desktop/mobile, exportadores.
6. Rede opcional e extensões.

Não incluir editor de desenho vetorial ou sistemas exclusivamente 3D. Não executar código Lua arbitrário de arquivos de projeto não confiáveis. A demonstração não é o editor comercial. O snapshot não é ainda um sistema de save em disco. A hierarquia atual não compõe transformações espaciais.

## Reutilização
Os dois módulos em engine/inherited são cópias do repositório do próprio usuário, Lua-Flash, sem alteração upstream. Não presumir licença de terceiros; revisar avisos e direitos antes de distribuição comercial.

- Origem: player-lua/src/sprite_tween.lua — blob 9204ed8cf8d28d7862299ce109d99dc3ccc6a999

- Origem: player-lua/src/sprite_transform.lua — blob 4ccf1fc228bbd3d9e8693b79b12c81edcf13a334
