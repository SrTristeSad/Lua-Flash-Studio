# Lua-Flash Studio

Engine 2D em Lua com foco em visual novels, jogos 2D e animações interativas. Baseada no Lua-Flash original, que permanece independente e intacto.

## Core 0.5 experimental

Cenas, objetos, componentes, eventos, narrativa declarativa e reprodução lógica de sprites. Dois módulos originais de tween e geometria foram copiados para engine/inherited.

A fundação gráfica inclui matrizes afins hierárquicas, câmera, atlas de sprites, cache de imagens, renderização por camadas e entrada unificada. A demonstração integra o renderizador de sprites ao palco narrativo.

A narrativa agora suporta condições, escolhas filtradas, atribuições, histórico limitado, retorno de minijogos e saves versionados sem execução de código. A demonstração inclui um minijogo de escolha de resultado e slots F5/F9.

O palco narrativo agora suporta personagens, expressões, cenários, posicionamento normalizado, fades e movimentos. A caixa de diálogo inclui revelação UTF-8 e paginação; a demonstração usa arte procedural provisória.

O núcleo inclui mixer de música/voz/efeitos, histórico visual, avanço automático, skip de falas já lidas, temas por dados, localização PT/EN e três slots com backup validado. A demo usa um efeito sonoro procedural; música e dublagem dependem de arquivos fornecidos pelo criador.

### Executar
Com LÖVE 11.5 instalado, na raiz do projeto: `love .`
A demonstração aceita Enter/Espaço, 1/2 ou clique/toque. O primeiro toque conclui a digitação, os seguintes percorrem as páginas e avançam a história. F5 ou botão Salvar salva; F9 ou botão Carregar carrega fora do minijogo. Tab troca slot, A alterna auto, S alterna skip de falas já lidas, H abre histórico, L alterna idioma; há controles equivalentes por toque. Os slots antigos da demo (demo) não são migrados automaticamente. No minijogo, 1 vence e 2 perde.
Testes: `lua tests/core_test.lua` , `lua tests/graphics_test.lua` , `lua tests/narrative_test.lua` , `lua tests/presentation_test.lua` e `lua tests/novel_features_test.lua` (Lua 5.1 ou 5.4).

[Arquitetura e próximos passos](docs/ARCHITECTURE.md)

Ainda não é um editor comercial; exportação, física, integração gráfica completa no editor, rigging e suporte mobile serão implementados em etapas. Não há licença comercial definida neste estágio.
