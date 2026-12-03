# Folium: Lendas de Tinta — status

**Data:** 2026-12-02 · **Branch:** `main` · **Commit consultado:** `4454cb1` (igual a `origin/main`, publicado no GitHub; nenhuma alteração local pendente antes deste arquivo).
**Legenda:** *publicado* = no GitHub · *local* = só nesta máquina (este arquivo, até o commit) · *planejado* = só em cartão, sem código.

## 1. Visão do jogo
Jogo de cartas em tempo real para PC (Godot 4, GDScript), no estilo de Kingdom Hearts: Chain of Memories, com folclore brasileiro. Numa batalha o jogador anda pela arena e usa cartas numeradas (0–9) para atacar. Cartas de números diferentes se chocam: a maior quebra a menor e quem perde fica atordoado. Três cartas guardadas formam um combo cuja soma define o golpe.

## 2. O que já funciona (publicado)
- **Batalha 1 contra 1** com HP, vitória e derrota, contra um inimigo comum com IA simples.
- **Carrossel** à esquerda, girado com U/O; carta vazia que se recarrega segurando o ataque.
- **Carta usada sobe ao meio da tela** e só ataca ao chegar; o golpe é animado nos dois lados.
- **Choque de cartas** (maior quebra menor, zero, empate) e **atordoamento** de 0,8 s.
- **Guardar até 3 cartas** (K) e **jogar o combo** (L): faixas por soma (Folium, Atramentum, Tempestas, Finis, Vacuum), bônus para três iguais. O inimigo também joga combos.
- **Último cartão concluído:** [T-010](tarefas/T-010.md) (inimigo joga combos). Cartões T-001 a T-010 estão `concluido`.
- **Abrir:** abrir `game/project.godot` no Godot 4.x e apertar F5. Teclado: WASD move, J ataca/recarrega, U/O giram, K guarda, L combo. Controle: A, LB/RB, B, X.
- **Testes:** comando em [docs/arquitetura.md](docs/arquitetura.md). **Rodados agora** (headless, Godot 4.7.2): 48 testes, 0 falhas.

## 3. Em andamento e próximo passo
- **Etapa atual:** 1 (batalha mínima). O `estado.md` do Planejador diz "aguardando playtest"; o dono do projeto ainda não pôde validar o resultado final da etapa.
- **Cartão em execução:** nenhum.
- **Próximos cartões (planejados, status `pronto`, nenhum enviado):** [T-011](tarefas/T-011.md) perfil salvo (coleção, deck, combos descobertos); [T-012](tarefas/T-012.md) batalha usa o deck do perfil e mostra "Combo descoberto!"; [T-013](tarefas/T-013.md) menu inicial. Seguem T-014 a T-016 (montador de deck, tela de deck, caderno de combos), que fecham a Etapa 2.
- **Decisão pendente:** o que significa uma faixa de combo "desbloqueada". Provisório nos cartões: todas jogáveis desde o início; descobrir só avisa e registra. Afeta T-012 e T-016.
- **Valores de teste a confirmar jogando:** duração da carta no ar (0,4 s), chance de combo do inimigo (25%), alcance do golpe (110 px), velocidades, tempos de recarga. Ficam em [game/data/balance.json](game/data/balance.json).
- **Bloqueios:** nenhum.

## 4. Decisões recentes
- **Carrossel à esquerda e carta que sobe ao meio** — pedido do playtest 1; o ataque só vale na chegada. Ver [T-007](tarefas/T-007.md).
- **U/O no lugar de Q/E** — pedido do playtest 2. Ver [T-008](tarefas/T-008.md).
- **K guarda a carta do topo (até 3) e L joga o combo** — para o jogador escolher o combo; só com 3 cartas, sem itens. Ver [T-009](tarefas/T-009.md).
- **Inimigo também faz combos (25% das jogadas)** — para o inimigo disputar o centro da tela. Ver [T-010](tarefas/T-010.md).
- **Deck mínimo para batalhar = metade do limite de pontos (60 de 120)** — decidido pelo dono do projeto; vai para o `balance.json` em [T-014](tarefas/T-014.md).

## Divergências entre as fontes
- `roadmap.md` ainda marca a Etapa 1 como atual e T-005/T-006 como "cartão a escrever", mas os dois cartões estão `concluido`. Vale o status dos cartões.
- `estado.md` registra "último playtest: nenhum", enquanto `decisoes.md` lista ajustes vindos de "playtest 1" e "playtest 2". Não há registro de uma validação final da Etapa 1.
- Resultados de testes de cada cartão (31, 32, 34, 43, 48) vêm do registro dos cartões; só o total de 48 foi reconfirmado agora.
