# Folium: Lendas de Tinta — status

**Data:** 2026-12-02 · **Branch:** `main` · **Commit consultado:** `3a671ec` (igual a `origin/main`); este documento descreve o estado após o T-015, commitado logo em seguida.
**Legenda:** *publicado* = no GitHub · *local* = só nesta máquina (este arquivo, até o commit) · *planejado* = só em cartão, sem código.

## 1. Visão do jogo
Jogo de cartas em tempo real para PC (Godot 4, GDScript), no estilo de Kingdom Hearts: Chain of Memories, com folclore brasileiro. Numa batalha o jogador anda pela arena e usa cartas numeradas (0–9) para atacar. Cartas de números diferentes se chocam: a maior quebra a menor e quem perde fica atordoado. Três cartas guardadas formam um combo cuja soma define o golpe.

## 2. O que já funciona (publicado)
- **Batalha 1 contra 1** com HP, vitória e derrota, contra um inimigo comum com IA simples.
- **Carrossel** à esquerda, girado com U/O; carta vazia que se recarrega segurando o ataque.
- **Carta usada sobe ao meio da tela** e só ataca ao chegar; o golpe é animado nos dois lados.
- **Choque de cartas** (maior quebra menor, zero, empate) e **atordoamento** de 0,8 s.
- **Guardar até 3 cartas** (K) e **jogar o combo** (L): faixas por soma (Folium, Atramentum, Tempestas, Finis, Vacuum), bônus para três iguais. O inimigo também joga combos.
- **Perfil salvo** em arquivo: coleção de cartas, deck atual e combos descobertos.
- **Batalha usa o deck do perfil** e, na primeira vez que o jogador joga uma faixa de combo, mostra "Combo descoberto!" e grava (mesmo que o combo seja quebrado depois).
- **Menu inicial** (Batalhar, Montar deck, Caderno de combos), navegável por teclado e controle; ao fim da batalha volta ao menu. "Montar deck" e "Caderno" ainda são telas vazias.
- **Montar deck** (menu): adicionar e tirar cartas da coleção, limite de 120 pontos (carta 0 custa 10), mínimo de 60 para batalhar; o deck salvo vale na batalha seguinte. "Caderno de combos" ainda é uma tela vazia.
- **Último cartão concluído:** [T-015](tarefas/T-015.md). Cartões T-001 a T-015 estão `concluido`.
- **Abrir:** abrir `game/project.godot` no Godot 4.x e apertar F5 (abre o menu inicial). Teclado: WASD move, J ataca/recarrega, U/O giram, K guarda, L combo. Controle: A, LB/RB, B, X.
- **Testes:** comando em [docs/arquitetura.md](docs/arquitetura.md). **Não rodados agora:** o resultado vem do registro do cartão T-015 (61 testes passando, conferido pelo Revisor).

## 3. Em andamento e próximo passo
- **Etapa atual:** 1 (batalha mínima). O `estado.md` do Planejador diz "aguardando playtest"; o dono do projeto ainda não pôde validar o resultado final da etapa.
- **Cartão em execução:** nenhum.
- **Próximo cartão (planejado, parado):** [T-016](tarefas/T-016.md) (caderno de combos) espera a decisão sobre as faixas; é o que falta para fechar a Etapa 2.
- **Decisão pendente:** o que significa uma faixa de combo "desbloqueada". Provisório nos cartões: todas jogáveis desde o início; descobrir só avisa e registra. Afeta T-012 e T-016.
- **Valores de teste a confirmar jogando:** duração da carta no ar (0,4 s), chance de combo do inimigo (25%), alcance do golpe (110 px), velocidades, tempos de recarga. Ficam em [game/data/balance.json](game/data/balance.json).
- **Bloqueios:** o T-016 depende da decisão sobre as faixas de combo.

## 4. Decisões recentes
- **Carrossel à esquerda e carta que sobe ao meio** — pedido do playtest 1; o ataque só vale na chegada. Ver [T-007](tarefas/T-007.md).
- **U/O no lugar de Q/E** — pedido do playtest 2. Ver [T-008](tarefas/T-008.md).
- **K guarda a carta do topo (até 3) e L joga o combo** — para o jogador escolher o combo; só com 3 cartas, sem itens. Ver [T-009](tarefas/T-009.md).
- **Inimigo também faz combos (25% das jogadas)** — para o inimigo disputar o centro da tela. Ver [T-010](tarefas/T-010.md).
- **Perfil salvo em arquivo (coleção, deck, combos descobertos)** — para o deck e o caderno sobreviverem entre sessões. Ver [T-011](tarefas/T-011.md).
- **"Combo descoberto!" registra ao jogar, não ao acertar** — para o aviso não depender de o golpe acertar. Ver [T-012](tarefas/T-012.md).
- **Deck mínimo para batalhar = metade do limite de pontos (60 de 120)** — decidido pelo dono do projeto; vai para o `balance.json` em [T-014](tarefas/T-014.md).

## Divergências entre as fontes
- `roadmap.md` ainda marca a Etapa 1 como atual e T-005/T-006 como "cartão a escrever", mas os dois cartões estão `concluido`. Vale o status dos cartões.
- `estado.md` registra "último playtest: nenhum", enquanto `decisoes.md` lista ajustes vindos de "playtest 1" e "playtest 2". Não há registro de uma validação final da Etapa 1.
- Os resultados de testes (31, 32, 34, 43, 48, 53, 55, 61) vêm do registro de cada cartão; nenhum foi rodado de novo para este documento.
