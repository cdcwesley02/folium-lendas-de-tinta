# Playtests pendentes

Lista do que o Wesley precisa jogar e validar. Marque `[x]` quando estiver ok; se algo estiver errado, escreva em **Notas** e avise o Planejador. Atualizado pelo Planejador a cada etapa. Como abrir o jogo e os controles: [FOLIUM_STATUS.md](../FOLIUM_STATUS.md).

## Etapa 1 — Batalha (validada pelo Wesley em 2026-12-03)
- [x] J ataca; a carta sobe do carrossel (esquerda) até o meio e fica lá até o golpe terminar.
- [x] A carta fica parada no meio por ~0,6 s depois de chegar, até o golpe terminar (validado na Etapa 1).
- [x] O personagem avança contra o inimigo ao golpear; o alvo pisca ao ser atingido; o inimigo faz o mesmo.
- [x] Choque: uma carta maior quebra a menor e quem perde fica atordoado (~0,8 s). Zero perde para qualquer carta. Empate anula as duas.
- [x] Recarga: com a carta vazia, segurar J enche a barra e o deck volta (com menos cartas a cada recarga).
- [x] U/O giram o carrossel; Q/E não fazem nada. Controle: A, LB/RB.
- [x] Vitória e derrota aparecem e J (ou A) volta ao menu.
- Notas:

## Etapa 2 — Combos, deck e menus (verificada; falta só o item de carta de item)
**Combos** (conferidos em 2026-12-03, exceto o que está aberto)
- [x] K guarda a carta do topo (até 3) e os slots aparecem ao lado do carrossel.
- [ ] Item não guarda: não dá para testar ainda, porque não há itens no deck.
- [x] K com 3 guardadas joga o combo; as 3 cartas sobem juntas.
- [x] L e X não fazem mais nada (verificado pelo Revisor).
- [x] Com 3 guardadas e uma carta ainda no ar (ou atordoado), K não joga outro combo (verificado pelo Revisor): é uma trava, só observe se parece estranho.
- [x] O nome do golpe aparece certo (Folium, Atramentum, Tempestas, Finis, Vacuum).
- [x] Três cartas iguais: nome em amarelo com "x1.5".
- [x] Combo contra carta ou combo menor quebra o menor.
- [x] O inimigo joga combos e eles também quebram ou são quebrados.
- [x] Primeira vez de cada faixa: "Combo descoberto!" aparece uma só vez.

**Menu inicial, deck e caderno**
- [x] O jogo abre no menu; os botões funcionam por teclado e por controle; Esc/B voltam (verificado pelo Revisor).
- [x] Montar deck: `+`/`−` mudam os pontos; passar de 120 é recusado com aviso; abaixo de 60 não deixa salvar; Esc descarta (verificado pelo Revisor).
- [x] Salvar o deck e batalhar: o carrossel mostra o deck novo. Fechar e reabrir o jogo mantém o deck (verificado pelo Revisor).
- [x] Caderno de combos: perfil novo mostra `0/5`; depois de jogar um combo a faixa aparece revelada; reabrir o jogo mantém (verificado pelo Revisor).
- Notas:

## Valores de teste para decidir jogando
Ficam em `game/data/balance.json`. Diga "ok" ou o valor novo.
| Valor atual | Pergunta | Decisão |
| --- | --- | --- |
| Carta no ar 0,4 s | Os choques acontecem o bastante? | |
| Combo no ar 1,2 s | Parece lento ou rápido? | |
| Combo do inimigo 25% | Frequente demais ou de menos? | |
| Alcance do golpe 110 px | Justo? | |
| Velocidades 280 (jogador) / 170 (inimigo) | Ok? | |
| Recarga: 1,5 s, 2 cartas a menos, mínimo 5 | Ok? | |
| Recarga do inimigo 15 e com itens 14 | Ok? | |
| Atordoamento renova pelo maior valor | Ok? | |
| Deck mínimo 60 de 120 pontos | Ok? | |
| Coleção extra (6, 8, 8, 9, 9) | Dá escolha de verdade ao montar o deck? | |

## Etapa 3 — Portas, salas e chefe (verificado tecnicamente pelo Revisor; falta o seu playtest de sensação)
Roteiro com 5 passos e 6 perguntas em [playtest-etapa3.md](playtest-etapa3.md): rota com Descanso, rota sem Descanso, cancelar portas comuns e do chefe, derrota para o chefe e teste automático de mão vazia.
- [x] Passos 1 a 4 jogados no menu "Explorar (protótipo)"; rota, recompensa, derrotas e vida final conferidas no resumo (verificado pelo Revisor).
- [x] Passo 5 (mão vazia) conferido pelo teste automático indicado no roteiro (verificado pelo Revisor).
- [ ] Perguntas finais respondidas (escolha da porta, destino, recompensa, descanso, dificuldade do chefe e duração da partida).
- Notas:

## Etapa 4 - Capitulo 1
Roteiro em [playtest-etapa4.md](playtest-etapa4.md): abertura, apresentacao de Domovoi, trilha da mae apos Curupira, resumo e persistencia da conclusao.
- [ ] Validar o Capitulo 1 jogavel do inicio ao fim.
- [ ] Confirmar a conclusao apos fechar e reabrir o jogo.
- [ ] Conferir o mapa da rota no resumo (vitoria e derrota): roteiro em [playtest-mapa-rota.md](playtest-mapa-rota.md).
- Notas:

## Correções do playtest de 2026-12-05 (T-043 a T-045) — conferir jogando
- [ ] Sair da loja, abrir o baú e usar o descanso não leva o personagem ao início da sala (T-043).
- [x] Ao voltar de Montar deck ou Caderno, o menu principal volta ao botão que abriu a tela; W, A, S, D navegam nos menus (T-043). Confirmado pelo Wesley no reteste de 2026-12-05.
- [x] Menu de porta em grade: texto legível (T-044). Confirmado pelo Wesley no reteste de 2026-12-05.
- [ ] Menu de porta em grade: estoque certo, J/Enter confirma, Esc/B cancela sem gastar (T-044). Ainda não confirmado.
- [ ] Barra do Curupira fixa no topo, sem pular nem cobrir o texto do combo (T-045).
- Notas: reteste do Wesley em 2026-12-05 relatou também que a "Rodada 2 passou" (não identifiquei no repositório a que roteiro essa rodada se refere; **a Rodada 1 e o playtest do Capítulo 1 continuam abertos**, aguardando confirmação dele).

## Átrio mínimo (T-046) — comparar os dois caminhos
- [ ] Menu "Átrio (teste)" → andar até o Pedestal → "Livro do Curupira" → jogar → resumo com "Voltar ao Átrio" → entrar de novo sem estado antigo (vitória e derrota).
- [ ] Entrada direta pelo botão "Capítulo 1" continua igual e o resumo diz "Voltar ao menu".
- [ ] Teclado e controle: andar, interagir (J/A), cancelar (Esc/B).
- Notas:

## Fila de combos (T-047) — roteiro em [playtest-fila-combo.md](playtest-fila-combo.md)
- [ ] Apertar K várias vezes durante a subida, na chegada e durante o golpe não corta o combo atual; o próximo só sobe com um novo toque em K depois do fim.
- [ ] Combo quebrado ou atordoamento não trava a fila; carta única (J) continua como antes.
- Notas:

## J e A confirmam nos menus (T-048) — roteiro em [playtest-confirmacao-j.md](playtest-confirmacao-j.md)
- [ ] J/A confirmam uma vez no menu principal, Montar deck, Caderno, resumo, subida de nível, loja, grade de portas e Pedestal; Enter continua funcionando.
- [ ] Nenhum toque confirma duas vezes, reabre painel ou ataca por trás; segurar J não repete.
- Notas:

## Save e checkpoint (T-049) — roteiro em [playtest-save-checkpoint.md](playtest-save-checkpoint.md)
- [ ] Salvar e sair na sala 6 e Continuar retoma na sala 6; Esc não abre pausa em combate.
- [ ] Derrota em Memória volta à sala 3 com a Origem intacta; XP/nível voltam; baú aberto não paga de novo; carta de baú não se perde nem duplica.
- [ ] Poça de Tinta recuperável na sala da derrota, sem débito duplicado; começar do zero pede confirmação.
- Notas:

## Acesso às partes (T-050) — roteiro em [playtest-acesso-partes.md](playtest-acesso-partes.md)
- [ ] Com só uma de Memória/Caminho restaurada, as portas para o Destino (3→5, 4→5, 6→8, 7→8) mostram o que falta sem abrir a grade, gastar carta ou mover; com as duas, abrem. Nas duas ordens.
- [ ] Retorno pelas salas visitadas nunca bloqueia; mão vazia numa sala de Loja sempre tem caminho.
- [ ] Save do T-049 em Destino segue jogável; livro novo não herda.
- Notas:

## Combo em três golpes (T-052) — roteiro em [playtest-combo-tres-golpes.md](playtest-combo-tres-golpes.md)
- [ ] As três cartas chegam à fila e só então a pena faz três golpes, na ordem das cartas guardadas; trocar a ordem troca os golpes.
- [ ] K cedo não corta o combo nem agenda; um novo K depois do fim lança o próximo; o dano total é o mesmo de antes.
- [ ] Matar com o combo, atordoamento e J no meio não deixam golpe sobrando nem travam a fila.
- Notas:
