extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorGestureScript = preload("res://scripts/explore/door_gesture.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_touch_write_and_turn_call_room_change_once() -> void:
	var gesture: DoorGestureScript = DoorGestureScript.new()
	var balance: BalanceScript = BalanceScript.new()
	gesture.configure(balance)
	_runner.root.add_child(gesture)
	_runner.assert_true(gesture.touch_seconds <= 0.3, "Toque abre o painel em até 0,3 s")
	_runner.assert_eq(gesture.write_seconds, 0.6, "Escrita dura o valor configurado")
	_runner.assert_eq(gesture.turn_seconds, 0.5, "Virada dura o valor configurado")
	var panel_opens: Array[int] = [0]
	var room_changes: Array[int] = [0]
	gesture.play_touch(Vector2(100.0, 100.0), Vector2(300.0, 100.0), func() -> void: panel_opens[0] += 1)
	gesture.advance_effects(gesture.touch_seconds)
	_runner.assert_eq(panel_opens[0], 1, "Toque abre o painel uma vez")
	gesture.write_and_turn("Tesouro", Vector2(300.0, 100.0), func() -> void: room_changes[0] += 1)
	_runner.assert_eq(gesture.visible_text, "", "Escrita começa sem letras")
	gesture.advance_effects(gesture.write_seconds * 0.5)
	_runner.assert_true(gesture.visible_text.length() <= "Tesouro".length(), "Escrita nunca passa do texto")
	gesture.advance_effects(gesture.write_seconds * 0.5)
	_runner.assert_eq(gesture.visible_text, "Tesouro", "Escrita termina com o nome completo")
	_runner.assert_eq(gesture.phase, DoorGestureScript.Phase.TURNING, "Depois da escrita a página vira")
	_runner.assert_true(gesture.should_draw_inscription(), "Inscrição completa aparece ao abrir a virada")
	gesture.advance_effects(gesture.turn_seconds * 0.5)
	_runner.assert_true(not gesture.should_draw_inscription(), "Inscrição sai conforme a página avança")
	gesture.advance_effects(gesture.turn_seconds * 0.5)
	_runner.assert_eq(room_changes[0], 1, "Troca de sala ocorre uma vez após a virada")
	gesture.advance_effects(gesture.turn_seconds)
	_runner.assert_eq(room_changes[0], 1, "Callback de troca não se repete")
	var visited_changes: Array[int] = [0]
	gesture.turn_page(func() -> void: visited_changes[0] += 1)
	_runner.assert_eq(gesture.visible_text, "", "Porta visitada não escreve carta")
	gesture.advance_effects(gesture.turn_seconds)
	_runner.assert_eq(visited_changes[0], 1, "Porta visitada conclui só a virada")
	var long_shop_text: String = "Loja: Loja: compre e melhore cartas"
	var shop_font_size: int = gesture.fitted_font_size(long_shop_text)
	var shop_text_width: float = ThemeDB.fallback_font.get_string_size(
		long_shop_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, shop_font_size
	).x
	_runner.assert_true(shop_text_width <= gesture.writing_width, "Texto longo se ajusta à área da porta")
	_runner.root.remove_child(gesture)
	gesture.free()


func test_skip_finishes_immediately_and_cancel_never_changes_room() -> void:
	var gesture: DoorGestureScript = DoorGestureScript.new()
	gesture.configure(BalanceScript.new())
	_runner.root.add_child(gesture)
	var skipped_changes: Array[int] = [0]
	var panels_opened: Array[int] = [0]
	gesture.play_touch(Vector2.ZERO, Vector2.RIGHT, func() -> void: panels_opened[0] += 1)
	_runner.assert_true(not gesture.attack_pressed(), "Pressão inicial não pula o toque")
	gesture.attack_released()
	_runner.assert_true(gesture.attack_pressed(), "Nova pressão pula o toque")
	_runner.assert_eq(panels_opened[0], 1, "Pular o toque abre o painel sem esperar")
	gesture.write_and_turn("Batalha", Vector2.ZERO, func() -> void: skipped_changes[0] += 1)
	_runner.assert_true(not gesture.attack_pressed(), "Pressão que iniciou confirmação não pula a escrita")
	gesture.attack_released()
	_runner.assert_true(gesture.attack_pressed(), "Nova pressão pula escrita e virada")
	_runner.assert_eq(skipped_changes[0], 1, "Pular vai direto à troca")
	gesture.skip()
	_runner.assert_eq(skipped_changes[0], 1, "Pular depois de terminar não repete a troca")
	var cancelled_changes: Array[int] = [0]
	gesture.turn_page(func() -> void: cancelled_changes[0] += 1)
	gesture.cancel()
	gesture.advance_effects(2.0)
	_runner.assert_eq(cancelled_changes[0], 0, "Cancelar não chama a troca de sala")
	_runner.root.remove_child(gesture)
	gesture.free()
