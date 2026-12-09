# Alpha 1 — checklist Windows (Editor 0.34)

Status: aguardando verificação manual. Não é uma versão comercial nem um instalador autônomo.
Requisitos: LÖVE 11.5 instalado, Windows compatível com LÖVE, pasta extraída e gravável para os arquivos de autoria no diretório de dados do usuário.

## Preparar
1. Extraia o ZIP da Alpha em uma pasta nova; não substitua uma instalação em uso.
2. Execute Editor.bat. A janela deve abrir sem erro. Se LÖVE não for localizado, o launcher informa a dependência.
3. Execute Demo.bat para jogar a demonstração original.
4. Execute Sample.bat para instalar/abrir a cópia editável. Repetir a operação não deve substituir alterações.
5. Alternativa multiplataforma: `love Lua-Flash-Studio-Alpha-0.34.love --editor --alpha-sample`.

## Diagnóstico automático opcional
Execute `love Lua-Flash-Studio-Alpha-0.34.love --alpha-check` em um terminal. Deve encerrar com código 0 após percorrer as três rotas. Não grava saves ou documentos. O CI executa esse diagnóstico tanto no `.love` quanto no ZIP extraído e confere SHA-256; isso não substitui os testes de Windows.

## Testes manuais (todos pendentes)
- [ ] Criar projeto vazio, importar PNG, adicionar nó filho e mover objeto.
- [ ] Salvar, fechar, reabrir, verificar posição e imagem.
- [ ] Desfazer/refazer e confirmar que alteração inválida mantém documento anterior.
- [ ] Na amostra, abrir cinematográfica, mover playhead e testar a animação.
- [ ] F6: jogar a amostra até vitória (duas setas direita + Enter); repetir com derrota (Enter sem mover).
- [ ] Repetir desafio por mouse; verificar que a escolha de pular não abre o jogo.
- [ ] Redimensionar janela, testar painel e preview; Esc fecha preview e F8 retorna à História.
- [ ] Editar a amostra e salvar; abrir Sample.bat novamente, verificar alteração preservada.
- [ ] Fechar editor e reabrir; confirmar armazenamento local. Fazer backup antes de testar recuperação de manifesto.
- [ ] Registrar Windows, versão do LÖVE, CPU, GPU, RAM, resolução, erros e eventuais problemas de fluidez.

## Limites
Sem runtime Windows embutido, sem exportação de jogo autônomo, sem homologação mobile, sem checkpoint em cenas declarativas ativas, sem garantia de gravação atômica. HUD declarativo da amostra usa recursos do manifesto que ainda não têm editor visual completo. Não há licença de distribuição definida. Não considerar aprovação manual ou release pública apenas pela execução do CI.
