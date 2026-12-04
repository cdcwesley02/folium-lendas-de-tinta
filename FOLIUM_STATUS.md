# Folium: Lendas de Tinta — status

**Data:** 2026-12-04 · **Branch:** `main` · **Base:** `131a90a` (T-041) mais o T-042, commitado em seguida; o hash final é o commit `T-042` em `main`.
**Legenda:** *publicado* = no GitHub · *local* = só nesta máquina (este arquivo, até o commit) · *planejado* = só em cartão, sem código.

## 1. Visão do jogo
Jogo de cartas em tempo real para PC (Godot 4, GDScript), no estilo de Kingdom Hearts: Chain of Memories, com folclore brasileiro. Numa batalha o jogador anda pela arena e usa cartas numeradas (0–9) para atacar. Cartas de números diferentes se chocam: a maior quebra a menor e quem perde fica atordoado. Três cartas guardadas formam um combo cuja soma define o golpe.

## 2. O que já funciona (publicado)
- **Batalha 1 contra 1** com HP, vitória e derrota, contra um inimigo comum com IA simples.
- **Carrossel** à esquerda, girado com U/O; carta vazia que se recarrega segurando o ataque.
- **Carta usada sobe ao meio da tela** e só ataca ao chegar; o golpe é animado nos dois lados.
- **Choque de cartas** (maior quebra menor, zero, empate) e **atordoamento** de 0,8 s.
- **Guardar até 3 cartas** e **jogar o combo**, ambos com K (com 3 guardadas, K joga): faixas por soma (Folium, Atramentum, Tempestas, Finis, Vacuum), bônus para três iguais. O inimigo também joga combos.
- **Perfil salvo** em arquivo: coleção de cartas, deck atual e combos descobertos.
- **Batalha usa o deck do perfil** e, na primeira vez que o jogador joga uma faixa de combo, mostra "Combo descoberto!" e grava (mesmo que o combo seja quebrado depois).
- **Menu inicial** (Batalhar, Montar deck, Caderno de combos), navegável por teclado e controle; ao fim da batalha volta ao menu. As telas "Montar deck" e "Caderno" já funcionam (ver abaixo).
- **Montar deck** (menu): adicionar e tirar cartas da coleção, limite de 120 pontos (carta 0 custa 10), mínimo de 60 para batalhar; o deck salvo vale na batalha seguinte.
- **Caderno de combos:** mostra as 5 faixas; as descobertas aparecem reveladas e as outras como `???` (`Descobertos: N/5`).
- **Exploração (protótipo, botão "Explorar" no menu):** mapa top down com sala 1 (2 inimigos que abrem a batalha existente) e três salas escolhidas pela porta (Tesouro, Batalha ou Descanso), cada porta mostrando o destino antes de confirmar e permitindo cancelar. Depois das salas escolhidas, a porta leva sempre ao chefe provisório ("Guardião", vida 300, deck forte, combos frequentes); vencer fecha a partida, e o resumo mostra a rota feita, a recompensa, as derrotas e a vida final. A vida do jogador passa de uma sala para a outra; sala de Tesouro também solta uma carta de porta, e a sala de Descanso cura metade da vida máxima e solta uma carta. Derrota reinicia na sala 1. Ao fim da última sala, resumo com a recompensa (Tesouro 30, Batalha 60, valores de teste) e o número de derrotas; "Jogar de novo" recomeça. Regras das portas: cartas de porta Tesouro e Batalha separadas das de combate, mão de portas, porta com prévia/cancelar/confirmar que gasta uma carta só, queda de carta e carta de emergência contra ficar sem saída.
- **A carta fica parada no meio da tela** até a animação do golpe terminar (jogador e inimigo; carta quebrada some na hora).
- **Dano por atributo:** todo personagem tem Dano base; a carta única causa Dano base + número (o zero agora acerta); combos inalterados; o golpe já carrega o tipo de dano (físico ou mágico), ainda sem efeito.
- **Gesto da porta:** a pena toca a porta e pinga uma gota, as cartas aparecem como páginas soltas, a carta escolhida é escrita na porta e a página vira para a sala nova. Dá para pular com `attack`; cancelar não faz nada; porta de sala visitada só vira a página. Só apresentação: a regra da porta é a mesma.
- **Nome do combo no ar:** ao jogar um combo de 3 cartas, o nome (Folium, Atramentum, Tempestas, Finis, Vacuum) aparece escrito letra por letra e some depois do golpe; o Finis tem um jato maior e três cartas iguais brilham. O inimigo também escreve o nome. Só apresentação.
- **A pena na batalha:** o menino carrega uma pena (visual provisório) e cada golpe de carta única sacode respingos de tinta no inimigo; a carta do jogador que perde o choque borra antes de sumir. Só apresentação: nenhum tempo ou regra mudou.
- **Portas ligadas ao mapa:** a partida em fila acabou. Cada sala tem uma porta por ligação; escolher a carta numa porta escura revela a sala no mapa e leva até ela; porta de sala visitada abre direto, sem carta. A sala guarda o que mudou (inimigos mortos, baú aberto com a mesma cor, caixas). O fim é o Curupira na sala 9. A derrota reinicia o mapa na sala 1, todo escuro, e a poça de Tinta volta na sala de mesmo número. O limite de 3 salas escolhidas saiu.
- **Tela do mapa:** na exploração, M (ou Select no controle) abre o mapa das 9 salas por cima do jogo e fecha com o mesmo botão. Salas não visitadas aparecem escuras, as visitadas mostram a cor e a letra do tipo, o chefe escuro aparece como "?" e a sala atual tem uma moldura que pisca. Com o mapa aberto, a exploração fica parada. O mapa acompanha a partida real.
- **Regras do mapa fixo:** o capítulo tem um mapa de 9 salas ligadas por 11 portas, definido em arquivo de dados. As salas começam escuras (só a 1 é visitada), a 9 é a do chefe, e a carta escolhida numa porta revela o tipo da sala. Voltar a uma sala visitada é livre e a sala guarda o que mudou nela. 
- **Capítulo 1 jogável do começo ao fim:** o botão "Capítulo 1" do menu substitui o protótipo. Há três textos de história provisórios (o menino cai no livro, o Domovoi se apresenta e o rastro da mãe depois do Curupira). Ao vencer o Curupira aparece "Capítulo 1 concluído" com o resumo, e o perfil grava a conclusão. O Domovoi só aparece nos textos.
- **Sala de Loja:** quarto tipo de porta. A loja vende 3 cartas de ataque (números 1 a 6) por 50 DP cada, com estoque novo a cada visita, e tem um menu para melhorar uma carta da coleção pagando Tinta. Dá para sair sem comprar. Teclado e controle.
- **DP, caixas e baús:** os DomoPontos (DP) têm carteira própria no perfil e só saem de caixas e do baú vermelho. Caixas quebráveis nas salas de batalha dão 5 a 10 DP e podem soltar uma carta de porta (25%) ou uma carta de combate de 1 a 6 (15%). A sala de Tesouro tem um baú de cor sorteada: vermelho (50 a 100 DP), verde (cura 30 de vida) ou amarelo (carta de ataque). Os pontos de recompensa provisórios saíram, e o resumo lista os ganhos reais. O DP é gasto na loja.
- **Coleção por carta e melhoria (regras):** a coleção guarda cada carta individualmente (perfis antigos são convertidos ao carregar). Existe a regra de melhorar uma carta com Tinta (+1 no número, máximo 9, custo = novo número × 3), e a tela fica na loja. Se uma melhoria estourar o limite de pontos, o deck fica inválido e o jogo leva ao montador antes da batalha.
- **Tinta e poça:** inimigos soltam Tinta (comum 3 a 5, chefe 30) que vai para a carteira do perfil. Ao perder, metade da carteira vira uma poça na sala e no lugar onde o jogador caiu; encostar nela na partida seguinte devolve a Tinta. Só existe uma poça por vez. A Tinta é gasta para melhorar cartas na loja.
- **Curupira:** o chefe agora se chama Curupira (vida 300, deck de 12 cartas de 3 a 9, Dano 3) e joga um combo de 3 cartas a cada 10 s, sem contar o tempo atordoado ou recarregando. Ainda sem característica única.
- **Experiência e nível:** vencer inimigo dá XP (comum 20, chefe 150); a tela de vitória mostra a barra subindo; cada nível pede mais XP que o anterior e abre a escolha entre +vida, +pontos de deck ou +Dano; tudo fica no perfil.
- **Inimigos no mapa andam:** vagam, perseguem o jogador de perto (mais devagar que ele) e abrem a batalha ao tocar; há 1,5 s de margem ao entrar na sala ou voltar da batalha; o chefe espera e depois persegue. O último inimigo de toda sala de Batalha solta uma carta de porta (tipo sorteado).
- **Mapa da rota no resumo:** ao vencer o Curupira, o resumo mostra o mapa de 9 salas com o caminho feito: ordem da primeira visita, tipo da sala, carta de porta usada e a sala final marcada; salas não visitadas ficam escuras. Cancelar porta e revisitar sala não registram nada. A derrota agora abre um resumo da tentativa (rota até a derrota) com "Tentar de novo", e o mapa reinicia como antes. A lista longa de ganhos rola com U/O (LB/RB). Só apresentação e registro; nenhuma regra mudou.
- **Último cartão concluído:** [T-042](tarefas/T-042.md). Cartões T-001 a T-042 estão `concluido`.
- **Abrir:** abrir `game/project.godot` no Godot 4.x e apertar F5 (abre o menu inicial). Teclado: WASD move, J ataca/recarrega, U/O giram, K guarda e, com 3 guardadas, joga o combo. Controle: A, LB/RB, B.
- **Testes:** comando em [docs/arquitetura.md](docs/arquitetura.md). **Não rodados agora:** o resultado vem do registro do cartão T-042 (146 testes passando no T-042, conferido pelo Revisor).

## 3. Em andamento e próximo passo
- **Etapa atual:** 4 (Capítulo 1 completo, com mapa fixo e a pena) **implementada e verificada tecnicamente pelo Revisor com combate simulado**: menu, rota com salas de batalha, tesouro, descanso e loja, XP e nível, Tinta e poça, DP, caixas e baús, Curupira e três textos de história provisórios. Falta o playtest do dono do projeto sobre sensação de jogo, dificuldade e economia. Roteiros (com mapa e pena): [docs/playtest-etapa4.md](docs/playtest-etapa4.md) e [docs/playtests-pendentes.md](docs/playtests-pendentes.md).
- **Cartão em execução:** nenhum. T-001 a T-042 estão concluídos; não há cartão planejado.
- **Etapa 4 (T-028 a T-035 concluídos):** [T-028](tarefas/T-028.md) experiência e nível; [T-029](tarefas/T-029.md) Curupira; [T-030](tarefas/T-030.md) Tinta e poça; [T-031](tarefas/T-031.md) coleção por carta e melhoria; [T-032](tarefas/T-032.md) DP, caixas e baús; [T-033](tarefas/T-033.md) loja; [T-034](tarefas/T-034.md) Capítulo 1 completo; [T-035](tarefas/T-035.md) inimigos andando no mapa.
- **Próximo passo do dono do projeto:** jogar o Capítulo 1 do menu até o fim e responder às perguntas do [roteiro](docs/playtest-etapa4.md): ritmo, dificuldade (Curupira com 300 de vida), economia de Tinta e DP, e se as cartas de porta bastam para subir de nível. Também reescrever os textos provisórios.
- **Decisão pendente:** nenhuma de design; as faixas de combo ficam como estão (ver Decisões recentes).
- **Valores de teste a confirmar jogando:** duração da carta no ar (0,4 s), chance de combo do inimigo (25%), alcance do golpe (110 px), velocidades, tempos de recarga. Ficam em [game/data/balance.json](game/data/balance.json).
- **Bloqueios:** nenhum.

## 4. Decisões recentes
- **Carrossel à esquerda e carta que sobe ao meio** — pedido do playtest 1; o ataque só vale na chegada. Ver [T-007](tarefas/T-007.md).
- **U/O no lugar de Q/E** — pedido do playtest 2. Ver [T-008](tarefas/T-008.md).
- **K guarda a carta do topo (até 3) e, com 3 guardadas, K também joga o combo; a tecla L foi removida** — pedido do playtest 4, uma tecla só para os dois passos. Substitui a regra do [T-009](tarefas/T-009.md); ver [T-021](tarefas/T-021.md).
- **A carta fica 0,6 s parada no meio, tempo próprio** — ajuste do playtest 4, separado da animação do golpe. Ver [T-021](tarefas/T-021.md).
- **Inimigo também faz combos (25% das jogadas)** — para o inimigo disputar o centro da tela. Ver [T-010](tarefas/T-010.md).
- **Perfil salvo em arquivo (coleção, deck, combos descobertos)** — para o deck e o caderno sobreviverem entre sessões. Ver [T-011](tarefas/T-011.md).
- **"Combo descoberto!" registra ao jogar, não ao acertar** — para o aviso não depender de o golpe acertar. Ver [T-012](tarefas/T-012.md).
- **XP só ao derrotar inimigo; inimigos andam no mapa e a batalha começa ao tocar no personagem; inimigos não renascem, então mais XP exige abrir novas portas com cartas de porta** — pedido do dono do projeto; cartão planejado [T-035](tarefas/T-035.md), que também faz o último inimigo de toda sala de Batalha soltar uma carta de porta.
- **Mapa pré-definido de salas fixas, estilo Kingdom Hearts: Chain of Memories** — pedido do dono do projeto: botão abre o mapa, salas não visitadas aparecem escuras, o chefe é a última, e a carta escolhida na porta revela a sala. Layout de 9 salas e tecla M são valores de teste. Ver [T-036](tarefas/T-036.md) a [T-038](tarefas/T-038.md).
- **A arma do menino é uma pena de escrever grande** — decisão do dono do projeto: o golpe sacode tinta no inimigo, o combo escreve no ar o nome latino do golpe e a porta é aberta com a pena e uma página que vira. É só apresentação, nenhuma regra muda. Feitos: [T-039](tarefas/T-039.md) e [T-040](tarefas/T-040.md); e o gesto da porta, [T-041](tarefas/T-041.md).
- **Tipos de inimigo variam pela carta de porta usada, pelo nível do jogador e pelo conteúdo da sala** — decisão do dono do projeto; regras detalhadas ainda em aberto.
- **Caixas quebráveis podem soltar cartas de porta e de combate, além do DP** — ideia do dono do projeto; entra no cartão planejado [T-032](tarefas/T-032.md) (chances de teste: 25% e 15%).
- **Todo personagem passa a ter o atributo Dano; a carta 0 causa dano** — o zero não dava dano. Dano da carta única = Dano base + número; subir de nível passa a oferecer +Dano; magias terão outro tipo de dano (só marcado por ora). Substitui a regra antiga de "sem atributo de dano". Ver [T-027](tarefas/T-027.md).
- **Partida da Etapa 3 com 3 salas escolhidas** — para o Descanso poder ser usado antes de uma sala útil; valor de teste `run.chosen_rooms` = 3. Ver [T-023](tarefas/T-023.md).
- **Etapa 3 continua com salas encadeadas, descanso e chefe provisório** — autorizado pelo dono do projeto antes do playtest do protótipo. Ver [T-022](tarefas/T-022.md) a [T-025](tarefas/T-025.md).
- **Etapa 3 pode começar antes do playtest da Etapa 2** — autorizado pelo dono do projeto; os testes pendentes ficam em [docs/playtests-pendentes.md](docs/playtests-pendentes.md).
- **Faixas de combo: manter o provisório** — todas jogáveis desde o início; "Combo descoberto!" só avisa e registra no caderno. Decidido pelo dono do projeto. Ver [T-012](tarefas/T-012.md) e [T-016](tarefas/T-016.md).
- **A carta fica no meio da tela até o golpe terminar** — ajuste do playtest 3: ela sumia assim que chegava. Ver [T-020](tarefas/T-020.md).
- **Deck mínimo para batalhar = metade do limite de pontos (60 de 120)** — decidido pelo dono do projeto; vai para o `balance.json` em [T-014](tarefas/T-014.md).

## Divergências entre as fontes
- Nenhuma divergência relevante entre as fontes no momento da consulta.
- Os resultados de testes (31, 32, 34, 43, 48, 53, 55, 61, 65, 71, 76, 81, 82, 85, 89, 90, 93, 98, 103, 107, 108, 111, 115, 123, 131, 135, 138, 139, 141, 143, 146) vêm do registro de cada cartão; nenhum foi rodado de novo para este documento.
