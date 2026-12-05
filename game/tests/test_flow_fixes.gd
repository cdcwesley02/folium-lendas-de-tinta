extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const ExploreSceneScript = preload("res://scripts/explore/explore.gd")
const MainMenuScript = preload("res://scripts/ui/main_menu.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

class MemoryProfile extends ProfileScript:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return OK

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner
	var source: ProfileScript = ProfileScript.new_default(BalanceScript.new())
	var profile: MemoryProfile = MemoryProfile.new()
	profile.collection = source.collection.duplicate(true)
	profile.deck = source.deck.duplicate()
	profile.discovered_combos = source.discovered_combos.duplicate()
	profile.level = source.level
	profile.xp = source.xp
	profile.hp_upgrades = source.hp_upgrades
	profile.card_point_upgrades = source.card_point_upgrades
	profile.damage_upgrades = source.damage_upgrades
	profile.pending_levels = source.pending_levels
	profile.ink_wallet = source.ink_wallet
	profile.ink_puddle = source.ink_puddle.duplicate(true)
	profile.domo_points = source.domo_points
	profile.chapter1_done = source.chapter1_done
	ProfileScript._shared_instance = profile


func test_room_rebuild_preserves_or_resets_player_position_as_requested() -> void:
	var floor_rect: Rect2 = Rect2(Vector2(40.0, 104.0), Vector2(1200.0, 560.0))
	var size: Vector2 = Vector2(30.0, 36.0)
	var previous: Vector2 = Vector2(650.0, 390.0)
	var entry: Vector2 = Vector2(52.0, 360.0)
	_runner.assert_eq(
		ExploreSceneScript.position_after_room_rebuild(false, previous, entry, floor_rect, size),
		previous,
		"Reconstruction local mantém posição dentro da sala"
	)
	_runner.assert_eq(
		ExploreSceneScript.position_after_room_rebuild(false, Vector2(5000.0, -100.0), entry, floor_rect, size),
		Vector2(1210.0, 104.0),
		"Posição preservada é limitada ao piso"
	)
	_runner.assert_eq(
		ExploreSceneScript.position_after_room_rebuild(true, previous, entry, floor_rect, size),
		entry,
		"Troca de sala continua usando ponto de entrada"
	)


func test_treasure_reward_cannot_be_claimed_twice() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.room_type = ExploreRunScript.DoorCardScript.RoomType.TREASURE
	ExploreRunScript.enemy_total = 0
	ExploreRunScript.room_complete = false
	ExploreRunScript.chest_opened = false
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Baú concede o prêmio na primeira abertura")
	var dp_after_first: int = ExploreRunScript.run_dp
	var hp_after_first: float = ExploreRunScript.player_hp
	var cards_after_first: Array[String] = ExploreRunScript.run_cards.duplicate()
	var hand_after_first: int = ExploreRunScript.door_hand.size()
	_runner.assert_true(ExploreRunScript.chest_opened, "Estado do baú fica aberto")
	_runner.assert_true(not ExploreRunScript.complete_treasure(), "Segunda chamada não concede prêmio")
	_runner.assert_eq(ExploreRunScript.run_dp, dp_after_first, "DP não é repetido")
	_runner.assert_eq(ExploreRunScript.player_hp, hp_after_first, "Cura não é repetida")
	_runner.assert_eq(ExploreRunScript.run_cards, cards_after_first, "Cartas não são repetidas")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_after_first, "Mão não recebe nova carta")


func test_main_menu_focus_target_falls_back_when_missing() -> void:
	var available: Array[StringName] = [&"Battle", &"Explore", &"Deck", &"ComboBook"]
	_runner.assert_eq(MainMenuScript.focus_target(&"Deck", available), &"Deck", "Retorno restaura botão que abriu o menu")
	_runner.assert_eq(MainMenuScript.focus_target(&"", available), &"Battle", "Foco vazio cai em Batalhar")
	_runner.assert_eq(MainMenuScript.focus_target(&"Missing", available), &"Battle", "Foco inválido cai em Batalhar")


func test_ui_directions_include_wasd_arrows_and_controller() -> void:
	var actions: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]
	var letter_codes: Array[int] = [KEY_W, KEY_S, KEY_A, KEY_D]
	var arrow_codes: Array[int] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
	for index: int in range(actions.size()):
		var has_letter: bool = false
		var has_arrow: bool = false
		var has_controller: bool = false
		var controller_uses_all_devices: bool = false
		for input_event: InputEvent in InputMap.action_get_events(actions[index]):
			if input_event is InputEventKey:
				var key: InputEventKey = input_event as InputEventKey
				has_letter = has_letter or key.physical_keycode == letter_codes[index]
				has_arrow = has_arrow or key.keycode == arrow_codes[index]
			elif input_event is InputEventJoypadButton or input_event is InputEventJoypadMotion:
				has_controller = true
				controller_uses_all_devices = controller_uses_all_devices or input_event.device == -1
		_runner.assert_true(has_letter, "%s contém a tecla WASD correspondente" % actions[index])
		_runner.assert_true(has_arrow, "%s mantém a seta correspondente" % actions[index])
		_runner.assert_true(has_controller, "%s mantém controle" % actions[index])
		_runner.assert_true(controller_uses_all_devices, "%s aceita controle de qualquer índice" % actions[index])
