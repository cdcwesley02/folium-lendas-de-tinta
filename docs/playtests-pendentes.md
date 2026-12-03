# Playtests pendentes

Lista do que o Wesley precisa jogar e validar. Marque `[x]` quando estiver ok; se algo estiver errado, escreva em **Notas** e avise o Planejador. Atualizado pelo Planejador a cada etapa. Como abrir o jogo e os controles: [FOLIUM_STATUS.md](../FOLIUM_STATUS.md).

## Etapa 1 — Batalha (parcialmente testada em 2026-12-03)
- [ ] J ataca; a carta sobe do carrossel (esquerda) até o meio e fica lá até o golpe terminar.
- [ ] A carta fica parada no meio por ~0,6 s depois de chegar, até o golpe terminar (validado na Etapa 1).
- [ ] O personagem avança contra o inimigo ao golpear; o alvo pisca ao ser atingido; o inimigo faz o mesmo.
- [ ] Choque: uma carta maior quebra a menor e quem perde fica atordoado (~0,8 s). Zero perde para qualquer carta. Empate anula as duas.
- [ ] Recarga: com a carta vazia, segurar J enche a barra e o deck volta (com menos cartas a cada recarga).
- [ ] U/O giram o carrossel; Q/E não fazem nada. Controle: A, LB/RB.
- [ ] Vitória e derrota aparecem e J (ou A) volta ao menu.
- Notas:

## Etapa 2 — Combos, deck e menus (ainda não testada)
**Combos**
- [ ] K guarda a carta do topo (até 3); item não guarda; slots aparecem ao lado do carrossel.
- [ ] K com 3 guardadas joga o combo (L e X não fazem mais nada): 3 cartas sobem juntas e aparece o nome do golpe (Folium, Atramentum, Tempestas, Finis, Vacuum).
- [ ] Três cartas iguais: nome em amarelo com "x1.5". Combo contra carta/combo menor quebra o menor.
- [ ] Com 3 guardadas e uma carta no ar (ou atordoado), K não joga o combo.
- [ ] O inimigo joga combos de vez em quando e eles também podem quebrar ou ser quebrados.
- [ ] Primeira vez de cada faixa: "Combo descoberto!" aparece uma só vez.

**Menu inicial, deck e caderno**
- [ ] O jogo abre no menu; os botões funcionam por teclado e por controle; Esc/B voltam.
- [ ] Montar deck: `+`/`−` mudam os pontos; passar de 120 é recusado com aviso; abaixo de 60 não deixa salvar; Esc descarta.
- [ ] Salvar o deck e batalhar: o carrossel mostra o deck novo. Fechar e reabrir o jogo mantém o deck.
- [ ] Caderno de combos: perfil novo mostra `0/5`; depois de jogar um combo a faixa aparece revelada; reabrir o jogo mantém.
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

## Etapa 3 — Portas e salas (protótipo pronto, não testado)
Roteiro com 5 passos e 3 perguntas em [playtest-etapa3.md](playtest-etapa3.md): rota Tesouro (30 pontos), rota Batalha (60), cancelar a porta, derrota e carta de emergência.
- [ ] Passos 1 a 4 jogados no menu "Explorar (protótipo)".
- [ ] Passo 5 (carta de emergência) conferido pelo teste automático indicado no roteiro; não dá para provocar jogando.
- [ ] Perguntas finais respondidas (a escolha da porta foi interessante? o destino mostrado bastou? a diferença de recompensa pesou?).
- Notas:
