# Arquitetura

## Engine e comando
- Godot 4.7.2, GDScript **tipado**. PC (Windows) primeiro.
- Pasta do Godot: `C:\Program Files\Godot_v4.7.2`. Use o executável console `Godot_v4.7.2-stable_win64_console.exe` (confirmado).
- Rodar testes (PowerShell, na raiz do repositório):
  `& "C:\Program Files\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path game -s res://tests/run_tests.gd`
  Sai com código 0 se tudo passou; imprime só as falhas e o total.

## Pastas (`game/` é a raiz do projeto Godot)
```
game/
  project.godot
  data/balance.json        números de balanceamento (fonte única no código)
  scripts/rules/           regras PURAS: sem Node, sem cena, sem input (extends RefCounted)
  scripts/battle/          nós da batalha: jogador, inimigo, IA, controle da arena
  scripts/ui/              HUD e menus; só escutam sinais
  scenes/                  .tscn
  tests/run_tests.gd       runner próprio (extends SceneTree)
  tests/test_*.gd          um arquivo por script de regras
```

## Padrões
- **Regras puras primeiro.** Toda regra do jogo (choque, deck, recarga, combos, dano) vive em `scripts/rules/` e é testada sem abrir cena. Os nós só chamam essas classes. Isso deixa o código pequeno para revisar.
- `scripts/explore/enemy_wander.gd` mantém o movimento, perseguição e contato dos inimigos como regra pura, com sorteio injetado.
- `scripts/rules/leveling.gd` calcula XP e níveis pendentes; `Profile` persiste progresso e escolhas de atributo.
- `scripts/rules/chapter_map.gd` carrega a topologia fixa do Capítulo 1 e mantém descoberta, navegação e conteúdo das salas.
- `scripts/rules/route_log.gd` registra primeiras visitas e snapshots da rota exibidos no resumo da tentativa.
- `scripts/explore/map_panel.gd` desenha o mapa da rota no resumo de vitória ou derrota usando os estilos e coordenadas do mapa de exploração.
- `scripts/explore/explore_run.gd` usa o mapa real para navegação por portas, persistência de estado por sala e histórico da rota da partida.
- `scripts/explore/map_panel.gd` desenha o mapa de salas durante a exploração; a ação `map` alterna o painel e pausa o movimento.
- `scripts/explore/door_gesture.gd` apresenta o toque, a escrita e a virada de página da porta; o callback só troca de sala ao concluir ou pular.
- `scripts/explore/door_panel.gd` agrupa cartas de porta por tipo em uma grade, mostra estoque e prévia e mantém a confirmação sob controle do jogador.
- `scripts/battle/pen_visual.gd` desenha a pena e respingos sem alterar o relógio de combate; `HUD` revela nomes de combo por letra e limpa os efeitos visuais no fim.
- Nenhum número de balanceamento fixo no código: ler de `Balance` (`scripts/rules/balance.gd`, carrega `data/balance.json`). Regras puras recebem os valores por parâmetro/construtor para os testes não dependerem do arquivo.
- `Profile.shared()` carrega uma instância compartilhada de `user://profile.json` para batalha, menu e caderno. Chame `save()` após mudanças que devam persistir.
- `class_name` em cada script de regra; nomes de classes e campos seguem o glossário: `Card`, `Deck`, `Clash`, `Combo`, `Balance`.
- `DoorCard` e `DoorHand` são estado de portas da partida, sem mistura com `Card` ou `Profile`; `Door` só gasta a carta após confirmação.
- snake_case para funções e variáveis; PascalCase para classes; sinais no passado (`card_broken`, `reload_finished`).
- Input só pelo Input Map com ações nomeadas: `move_left/right/up/down`, `attack`, `store_card`, `deck_prev`, `deck_next`.
- UI não altera estado do jogo; reage a sinais.
- Sem addons externos por enquanto.

- `scripts/atrio/atrio.gd` apresenta o Átrio mínimo e o painel de entrada no Livro do Curupira; `scripts/rules/book_entry.gd` mantém apenas a origem temporária da entrada.
- `scenes/atrio/atrio.tscn` é a sala de teste entre o menu principal e o fluxo atual de diálogo e exploração.

- `scripts/rules/combo_execution.gd` deriva se um combo do jogador ainda ocupa a fila a partir do voo, permanência e sequência visual.
- `scripts/rules/combo_strike_sequence.gd` agenda três golpes visuais do combo do jogador na ordem das cartas; o dano continua aplicado uma vez na chegada.
- `scripts/rules/attack_guard.gd` autoload coordena a confirmação de J/A pela interface e bloqueia a leitura do mesmo toque no jogo até a soltura.
- `scripts/rules/part_map.gd`, `book_progress.gd` e `run_checkpoint.gd` calculam partes provisórias, acesso por requisitos e rollback por entrada.
- `scripts/rules/run_save.gd` valida o bloco `book_run`; `legacy_open_parts` preserva acesso de saves legados a partes já visitadas.
- A tentativa pode ser salva ao sair da exploração e restaurada no mesmo mapa; derrotas retornam ao checkpoint da parte, sem autosave de combate.
## Testes
- Cada arquivo `tests/test_x.gd` estende `RefCounted` e tem funções `test_*()` que retornam nada e usam os helpers do runner: `assert_eq(a, b, msg)`, `assert_true(cond, msg)`.
- O runner acha sozinho todos os `test_*.gd` em `res://tests/`.

## Git
- Executor e Revisor rodam no Codex, cujo sandbox bloqueia escrita em `.git`: **eles não fazem commit**.
- O `.git` pertence ao usuário do Wesley. No Codex, use git só para ler e sempre com a exceção: `git -c safe.directory=* status` e `git -c safe.directory=* diff` (arquivos novos: os listados no cartão).
- Ao receber "aprovado", o **Planejador** (Claude Code) faz `git add -A` e o commit `T-00X: <título do cartão>`. Cada commit = uma tarefa aprovada.
- Se ainda não houver repositório, o Planejador roda `git init` antes do primeiro commit.
