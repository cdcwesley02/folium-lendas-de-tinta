# Playtest da Etapa 3 — portas e recompensas

Wesley, marque o resultado de cada passo e anote qualquer comportamento inesperado.

1. **Rota Tesouro:** derrote os inimigos, escolha a porta Tesouro e abra o baú. Confira o resumo e os 30 pontos de recompensa.
   - Resultado: [ ] ok  [ ] problema
   - Notas: __________________________________________________________
2. **Rota Batalha:** em outra partida, escolha a porta Batalha, vença o inimigo e confira o resumo com 60 pontos.
   - Resultado: [ ] ok  [ ] problema
   - Notas: __________________________________________________________
3. **Cancelar porta:** abra a escolha de porta, selecione uma carta e cancele. Confira se a carta continua na mão.
   - Resultado: [ ] ok  [ ] problema
   - Notas: __________________________________________________________
4. **Derrota intencional:** perca uma batalha e confira o retorno à sala 1, mão inicial e contador de derrotas no resumo final.
   - Resultado: [ ] ok  [ ] problema
   - Notas: __________________________________________________________
5. **Carta de emergência (reprodução controlada):** depois de simular as vitórias dos inimigos da sala 1, esvazie a mão no teste `test_emergency_card_is_granted_once` de `game/tests/test_run_flow.gd`. Ele chama a proteção de saída, confirma que uma carta Batalha foi adicionada e chama a proteção outra vez para confirmar que não concede uma segunda carta. Na raiz do projeto, rode no PowerShell:

   ```powershell
   $godot='C:/Program Files/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe'
   & $godot --headless --path game -s res://tests/run_tests.gd
   ```

   O fluxo jogável atual consome uma carta ao confirmar a primeira porta e já segue para a sala 2; portanto, a mão vazia na sala 1 é preparada no teste controlado, não por comandos normais do jogador.
   - Resultado: [ ] ok  [ ] problema
   - Notas (inclua o resultado do teste): __________________________________

## Perguntas

- A escolha da porta foi interessante?
- O destino mostrado antes de confirmar foi suficiente?
- A diferença de recompensa pesou na escolha?
