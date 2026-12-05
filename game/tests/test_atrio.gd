extends RefCounted

const AtrioScene: PackedScene = preload("res://scenes/atrio/atrio.tscn")
const AtrioScript = preload("res://scripts/atrio/atrio.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
const BookEntryScript = preload("res://scripts/rules/book_entry.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const MainMenuScript = preload("res://scripts/ui/main_menu.gd")
const SummaryScript = preload("res://scripts/explore/summary.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")


class MemoryProfile extends ProfileScript:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return OK


var _runner: SceneTree
var _balance: BalanceScript


func _init(runner: SceneTree) -> void:
	_runner = runner
	_balance = BalanceScript.new()
	ProfileScript._shared_instance = ProfileScript.new_default(_balance)


func test_pedestal_reach_and_floor_bounds() -> void:
	var pedestal: Rect2 = Rect2(Vector2(600.0, 220.0), Vector2(112.0, 72.0))
	_runner.assert_true(
		AtrioScript.is_near_pedestal(Rect2(Vector2(570.0, 235.0), Vector2(30.0, 36.0)), pedestal),
		"Jogador dentro do alcance consegue interagir"
	)
	_runner.assert_true(
		not AtrioScript.is_near_pedestal(Rect2(Vector2(300.0, 235.0), Vector2(30.0, 36.0)), pedestal),
		"Jogador fora do alcance não interage"
	)
	var floor_rect: Rect2 = Rect2(Vector2(40.0, 104.0), Vector2(1200.0, 560.0))
	_runner.assert_eq(
		AtrioScript.clamp_to_floor(Vector2(5000.0, -100.0), floor_rect, Vector2(30.0, 36.0)),
		Vector2(1210.0, 104.0),
		"Movimento fica limitado ao piso"
	)
	_runner.assert_eq(
		AtrioScript.movement_direction(Vector2.ZERO, Vector2.RIGHT),
		Vector2.RIGHT,
		"Direcional de UI também movimenta o personagem"
	)
	_runner.assert_eq(
		AtrioScript.movement_direction(Vector2.LEFT, Vector2.RIGHT),
		Vector2.LEFT,
		"Ações move existentes têm prioridade sobre ui_*"
	)
	var atrio: Control = Control.new()
	atrio.set_script(AtrioScript)
	var panel: ColorRect = ColorRect.new()
	panel.hide()
	atrio.set("_panel_overlay", panel)
	_runner.assert_true(not bool(atrio.call("_is_panel_open")), "Painel escondido não bloqueia a sala")
	panel.show()
	_runner.assert_true(bool(atrio.call("_is_panel_open")), "Painel visível pausa o movimento")
	panel.free()
	atrio.free()


func test_book_entry_flag_and_direct_menu_entry() -> void:
	ExploreRunScript.active = true
	ExploreRunScript.defeat_summary_pending = true
	BookEntryScript.enter_from_atrio()
	_runner.assert_true(BookEntryScript.via_atrio, "Pedestal registra entrada pelo Átrio")
	_runner.assert_true(not ExploreRunScript.active, "Entrada pelo Pedestal limpa partida anterior")
	_runner.assert_true(not ExploreRunScript.defeat_summary_pending, "Entrada pelo Pedestal limpa resumo de derrota anterior")
	BookEntryScript.enter_from_menu()
	_runner.assert_true(not BookEntryScript.via_atrio, "Capítulo 1 direto limpa flag do Átrio")


func test_summary_label_depends_on_entry_path() -> void:
	_runner.assert_eq(SummaryScript.menu_button_text(true), "Voltar ao Átrio", "Resumo vindo do Átrio retorna ao Átrio")
	_runner.assert_eq(SummaryScript.menu_button_text(false), "Voltar ao menu", "Resumo direto mantém retorno ao menu")
	ExploreRunScript.active = true
	ExploreRunScript.defeat_summary_pending = true
	_runner.assert_eq(
		BookEntryScript.return_to_atrio_scene_path(), "res://scenes/atrio/atrio.tscn", "Resumo volta à cena do Átrio"
	)
	_runner.assert_true(not ExploreRunScript.active, "Retorno ao Átrio desativa a tentativa")
	_runner.assert_true(not ExploreRunScript.defeat_summary_pending, "Retorno ao Átrio limpa derrota pendente")


func test_atrio_return_and_new_run_reset_after_victory_and_defeat() -> void:
	ExploreRunScript.start(_balance)
	ExploreRunScript.boss_room = true
	ExploreRunScript.current_enemy_id = 0
	ExploreRunScript.enemy_total = 1
	ExploreRunScript.enemies_remaining = 1
	ExploreRunScript.run_xp = 90
	ExploreRunScript.run_ink = 20
	ExploreRunScript.run_dp = 12
	ExploreRunScript.run_cards = ["antiga"]
	ExploreRunScript.finish_battle(true, 45.0)
	_runner.assert_true(ExploreRunScript.boss_defeated, "Setup simula vitória da tentativa")
	_assert_atrio_restart()

	ExploreRunScript.start(_balance)
	ExploreRunScript.current_enemy_id = 0
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_true(ExploreRunScript.defeat_summary_pending, "Setup simula derrota com resumo pendente")
	_runner.assert_eq(ExploreRunScript.defeats, 1, "Derrota simulada registra contador")
	_assert_atrio_restart()


func test_menu_focus_includes_and_restores_atrio_button() -> void:
	var names: Array[StringName] = MainMenuScript.available_focus_names()
	_runner.assert_true(names.has(&"Atrio"), "Menu inclui o novo botão na lista de foco")
	_runner.assert_eq(MainMenuScript.focus_target(&"Atrio", names), &"Atrio", "Retorno restaura foco no Átrio")
	_runner.assert_eq(MainMenuScript.focus_target(&"Deck", names), &"Deck", "Foco anterior continua funcionando")


func test_pedestal_panel_has_exactly_one_book_option() -> void:
	var atrio: Control = AtrioScene.instantiate() as Control
	_runner.root.add_child(atrio)
	if not atrio.has_node("PedestalPanel"):
		atrio.call("_create_pedestal_panel")
	var content: VBoxContainer = atrio.get_node("PedestalPanel/PanelContainer/VBoxContainer") as VBoxContainer
	var book_option_count: int = 0
	var cancel_found: bool = false
	for child: Node in content.get_children():
		if child is Button:
			if child.name == "Cancel":
				cancel_found = true
			else:
				book_option_count += 1
				_runner.assert_eq(child.name, "BookCurupira", "Não há outro livro no painel")
				_runner.assert_eq((child as Button).text, "Livro do Curupira", "Única opção é Livro do Curupira")
	_runner.assert_eq(book_option_count, 1, "Painel tem exatamente uma opção de livro")
	_runner.assert_true(cancel_found, "Painel mantém ação explícita de cancelar")
	atrio.free()


func test_attack_closing_panel_waits_for_release_before_reopening() -> void:
	var atrio: Control = Control.new()
	atrio.set_script(AtrioScript)
	var panel: ColorRect = ColorRect.new()
	panel.show()
	atrio.set("_panel_overlay", panel)
	var pressed: InputEventAction = InputEventAction.new()
	pressed.action = &"attack"
	pressed.pressed = true
	atrio.call("_input", pressed)
	panel.hide()
	_runner.assert_true(
		not AtrioScript.should_interact(true, bool(atrio.get("_suppress_attack_reopen"))),
		"Mesmo toque usado para cancelar não reabre o painel"
	)
	var released: InputEventAction = InputEventAction.new()
	released.action = &"attack"
	released.pressed = false
	atrio.call("_input", released)
	_runner.assert_true(not bool(atrio.get("_suppress_attack_reopen")), "Soltar J/A libera nova interação")
	_runner.assert_true(
		AtrioScript.should_interact(true, bool(atrio.get("_suppress_attack_reopen"))),
		"Um novo toque abre o painel normalmente"
	)
	panel.free()
	atrio.free()


func _assert_atrio_restart() -> void:
	ExploreRunScript.active = true
	ExploreRunScript.defeat_summary_pending = ExploreRunScript.defeat_summary_pending or ExploreRunScript.boss_defeated
	BookEntryScript.return_to_atrio_scene_path()
	_runner.assert_true(not ExploreRunScript.active, "Voltar ao Átrio desativa tentativa antiga")
	_runner.assert_true(not ExploreRunScript.defeat_summary_pending, "Voltar ao Átrio limpa estado de derrota")
	ExploreRunScript.start(_balance)
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Nova entrada começa na sala 1")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 1, "Mapa novo começa na sala 1")
	_runner.assert_eq(ExploreRunScript.defeats, 0, "Nova entrada zera derrotas")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Nova entrada recebe mão inicial")
	_runner.assert_eq(ExploreRunScript.door_hand.cards()[0], ExploreRunScript.initial_card, "Mão contém carta inicial")
	_runner.assert_eq(ExploreRunScript.run_xp, 0, "XP da tentativa anterior foi zerado")
	_runner.assert_eq(ExploreRunScript.run_ink, 0, "Tinta da tentativa anterior foi zerada")
	_runner.assert_eq(ExploreRunScript.run_dp, 0, "DP da tentativa anterior foi zerado")
	_runner.assert_true(ExploreRunScript.run_cards.is_empty(), "Cartas da tentativa anterior foram zeradas")
	for room_id: int in ExploreRunScript.chapter_map.rooms:
		var room: Dictionary = ExploreRunScript.chapter_map.room_data(int(room_id))
		var expected_state: int = ChapterMapScript.State.VISITED if int(room_id) == 1 else ChapterMapScript.State.DARK
		_runner.assert_eq(int(room["state"]), expected_state, "Mapa novo só marca a sala 1 como visitada")
