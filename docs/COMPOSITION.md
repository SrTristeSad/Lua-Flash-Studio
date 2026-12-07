# Composição reutilizável — primeiro incremento

O projeto deixa a narrativa como recurso opcional. Uma cena pode ser criada isoladamente e utilizada como instância em outras cenas. O manifesto LUAFPROJECT 1 ganha campo opcional object.instance com ID de uma cena do mesmo projeto. Projetos antigos sem esse campo continuam válidos; o Core RC1 anterior não lê projetos que usem esse campo.

Exemplo: cena computador com objetos de interface, cena quarto com objeto pc01 que instancia computador. Outra cena pode instanciar computador novamente. Alterar a fonte atualiza todas as instâncias na próxima construção da cena. Transformações e enabled do nó raiz afetam seus descendentes. Runtime expande em IDs privados separados por dois pontos (pc01:tela), com limite de 2048 objetos expandidos, profundidade 8, rejeição de ciclos e referências inválidas. Não compartilha estados ou objetos runtime. Instância pode ter filhos locais, mas não sprite próprio. Seleção do sprite interno seleciona raiz da instância; edição de detalhes ocorre na fonte.

Primeiro incremento deliberadamente visual. Cena embutida aceita objetos, sprites/animações e dimensões, mas não lógica, física, mapa, UI, controles ou outra configuração independente. A validação rejeita tais casos em vez de descartar comportamento. Não é ainda uma implementação de subcenas autônomas com ciclo de vida separado.

Próximos incrementos: host de atividades opcionais (sem depender de história), entrada/saída e resultados por sinais, cenas com runtime independente, visual novels e jogos Lua invocáveis em ambas as direções. WebView opcional com contrato de adaptadores por plataforma, HTML local e acesso a rede/despacho de mensagens explicitamente permitido; sem renderizador nativo implementado nesta etapa. Não tornar nenhum desses componentes obrigatório.

Editor: aba Objects, + Instance, ID de cena fonte e instância; Inspector permite trocar fonte e editar a fonte. Undo/redo, renomeação de cena com atualização de referências, exclusão protegida. CI pendente.
