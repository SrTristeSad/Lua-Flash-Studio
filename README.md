# Lua-Flash Studio

Engine 2D em Lua com foco em visual novels, jogos 2D e animações interativas. Baseada no Lua-Flash original, que permanece independente e intacto.

## Core 0.3 experimental

Cenas, objetos, componentes, eventos, narrativa declarativa e reprodução lógica de sprites. Dois módulos originais de tween e geometria foram copiados para engine/inherited.

A fundação gráfica inclui matrizes afins hierárquicas, câmera, atlas de sprites, cache de imagens, renderização por camadas e entrada unificada. A demonstração ainda usa a interface narrativa básica; o renderizador está disponível como módulo independente.

A narrativa agora suporta condições, escolhas filtradas, atribuições, histórico limitado, retorno de minijogos e saves versionados sem execução de código. A demonstração inclui um minijogo de escolha de resultado e slots F5/F9.

### Executar
Com LÖVE 11.5 instalado, na raiz do projeto: `love .`
A demonstração aceita Enter/Espaço, 1/2 ou clique/toque. F5 salva; F9 carrega fora do minijogo. No minijogo, 1 vence e 2 perde.
Testes: `lua tests/core_test.lua` , `lua tests/graphics_test.lua` e `lua tests/narrative_test.lua` (Lua 5.1 ou 5.4).

[Arquitetura e próximos passos](docs/ARCHITECTURE.md)

Ainda não é um editor comercial; exportação, física, integração gráfica completa no editor, rigging e suporte mobile serão implementados em etapas. Não há licença comercial definida neste estágio.
