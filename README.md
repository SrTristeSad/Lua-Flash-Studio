# Lua-Flash Studio

Engine 2D em Lua com foco em visual novels, jogos 2D e animações interativas. Baseada no Lua-Flash original, que permanece independente e intacto.

## Core 0.1 experimental

Cenas, objetos, componentes, eventos, narrativa declarativa e reprodução lógica de sprites. Dois módulos originais de tween e geometria foram copiados para engine/inherited.

### Executar
Com LÖVE 11.5 instalado, na raiz do projeto: `love .`
A demonstração aceita Enter/Espaço, 1/2 ou clique.
Testes: `lua tests/core_test.lua` (Lua 5.1 ou 5.4).

[Arquitetura e próximos passos](docs/ARCHITECTURE.md)

Ainda não é um editor comercial; exportação, física, renderização completa de sprites, rigging e suporte mobile serão implementados em etapas. Não há licença comercial definida neste estágio.
