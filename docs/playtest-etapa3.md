# Playtest da Etapa 3 — rota completa e chefe

Wesley, marque o resultado de cada passo e anote qualquer comportamento inesperado.

1. **Rota com Descanso:** comece uma partida e conclua as três salas escolhidas, incluindo Descanso antes do chefe. Observe a cura ao entrar na próxima sala e vença o chefe. No resumo, confira a ordem da rota, recompensa total, derrotas e vida final.
   - Resultado: [x] ok (verificado pelo Revisor)  [ ] problema
   - Notas: Descanso curou de 20 para 60. A batalha seguinte começou com 60/80. Resumo com a rota na ordem, 300 pontos, 0 derrotas e 18/80 de vida.
2. **Rota sem Descanso:** em outra partida, escolha salas sem Descanso e chegue ao chefe ferido. Vença e confira a vida final e a recompensa no resumo.
   - Resultado: [x] ok (verificado pelo Revisor)  [ ] problema
   - Notas: A luta contra o chefe começou com 12/80. Resumo com 360 pontos, 7/80 de vida e a rota sem Descanso.
3. **Cancelar portas:** cancele uma porta de sala comum e depois a porta do chefe. Confira se a carta permanece na mão e se o destino do chefe aparece como “Chefe”.
   - Resultado: [x] ok (verificado pelo Revisor)  [ ] problema
   - Notas: O botão B cancelou a porta de Tesouro e a porta do chefe. A mão ficou igual e a prévia da porta final mostrou Chefe.
4. **Derrota para o chefe:** perca de propósito. Confira o retorno à sala 1, vida cheia, mão inicial, recompensa zerada e contador de derrotas incrementado; complete outra partida para conferir o contador no resumo.
   - Resultado: [x] ok (verificado pelo Revisor)  [ ] problema
   - Notas: A derrota voltou à sala 1 com 80/80 de vida, uma carta e zero pontos. O resumo da vitória seguinte contou 1 derrota.
5. **Mão vazia (teste automático):** execute `test_emergency_card_is_granted_once` em `game/tests/test_run_flow.gd`. Ele esvazia a mão, verifica a carta Batalha de emergência e confirma que a proteção não concede outra. Na raiz do projeto, rode no PowerShell:

   ```powershell
   $godot='C:/Program Files/Godot_v4.7.2/Godot_v4.7.2-stable_win64_console.exe'
   & $godot --headless --path game -s res://tests/run_tests.gd
   ```

   A mão vazia é preparada no teste controlado; o fluxo jogável avança ao confirmar uma porta.
   - Resultado: [x] ok (verificado pelo Revisor)  [ ] problema
   - Notas: A suíte executou test_emergency_card_is_granted_once. Resultado geral de 90 testes, 0 falhas.

## Perguntas

- A escolha da porta foi interessante?
- O destino mostrado antes de confirmar foi suficiente?
- A diferença de recompensa pesou na escolha?
- O descanso compensou?
- O chefe estava difícil demais ou fácil demais?
- A partida durou o que você esperava?
