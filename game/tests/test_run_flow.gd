extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const BattleScript = preload("res://scripts/battle/battle.gd")
const BattleDecksScript = preload("res://scripts/rules/battle_decks.gd")
const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")
const SummaryScript = preload("res://scripts/explore/summary.gd")
const ExploreScene: PackedScene = preload("res://scenes/explore/explore.tscn")
const DoorGestureScript = preload("res://scripts/explore/door_gesture.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const BookProgressScript = preload("res://scripts/rules/book_progress.gd")
const ShopScript = preload("res://scripts/rules/shop.gd")
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"
const RUN_SAVE_TEST_PATH: String = "user://test_book_run.json"


class MemoryProfile extends ProfileScript:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return OK


class FailingProfile extends MemoryProfile:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return ERR_CANT_CREATE

var _runner: SceneTree
var _memory_profile: MemoryProfile


func _init(runner: SceneTree) -> void:
	_runner = runner
	_memory_profile = _new_memory_profile(BalanceScript.new())
	ProfileScript._shared_instance = _memory_profile


func _new_memory_profile(balance: BalanceScript) -> MemoryProfile:
	var source: ProfileScript = ProfileScript.new_default(balance)
	return _copy_to_memory_profile(source)


func _copy_to_memory_profile(source: ProfileScript) -> MemoryProfile:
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
	profile.book_run = source.book_run.duplicate(true)
	return profile


func test_fixed_map_path_to_boss_is_five_doors_and_finishes_the_chapter() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	_restore_rooms_for_route_test([4, 6, 7])
	var path: Array[int] = [2, 3, 5, 8, 9]
	var route_index: int = 1
	for room_id: int in path:
		var hand_before: int = ExploreRunScript.door_hand.size()
		_runner.assert_true(hand_before > 0, "Ha carta para cada uma das cinco portas")
		_runner.assert_true(_enter_next_map_room_using_available_card(room_id), "Uma carta leva a sala %d" % room_id)
		var expected_hand: int = hand_before - 1
		if room_id != 9 and ExploreRunScript.room_type == DoorCardScript.RoomType.SHOP:
			expected_hand += 1
		_runner.assert_eq(ExploreRunScript.door_hand.size(), expected_hand, "Entrada consome uma carta; Loja pode conceder outra")
		var route_entry: String = ExploreRunScript.route_history[route_index]
		_runner.assert_true(route_entry.begins_with("Sala %d " % room_id), "Resumo registra a sala visitada")
		route_index += 1
		if room_id == 9:
			_runner.assert_true(ExploreRunScript.boss_room, "Sala 9 sempre e o chefe")
			break
		match ExploreRunScript.room_type:
			DoorCardScript.RoomType.BATTLE:
				_complete_battle_room(80.0)
			DoorCardScript.RoomType.TREASURE:
				_runner.assert_true(ExploreRunScript.complete_treasure(), "Tesouro devolve acesso ao mapa")
			DoorCardScript.RoomType.REST:
				_runner.assert_true(ExploreRunScript.complete_rest(), "Descanso devolve acesso ao mapa")
			DoorCardScript.RoomType.SHOP:
				_runner.assert_true(ExploreRunScript.complete_shop(), "Loja devolve acesso ao mapa")
	_runner.assert_eq(route_index, 6, "Caminho passa por seis salas em cinco portas")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 80.0)
	_runner.assert_true(ExploreRunScript.reward_complete, "Vitoria do chefe conclui a partida")

func test_run_summary_lists_actual_gains() -> void:
	ExploreRunScript.start(BalanceScript.new())
	ExploreRunScript.record_battle_rewards(40, 8)
	ExploreRunScript.run_dp = 17
	ExploreRunScript.run_cards = ["Porta Tesouro", "Combate 4"]
	_runner.assert_eq(
		SummaryScript.gains_text(ExploreRunScript.run_xp, ExploreRunScript.run_ink, ExploreRunScript.run_dp, ExploreRunScript.run_cards),
		"Ganhos: 40 XP, 8 Tinta, 17 DP\nCartas: Porta Tesouro, Combate 4",
		"Resumo lista ganhos e cartas reais"
	)


func test_shop_room_is_safe_grants_exit_card_and_can_close_without_buying() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	ExploreRunScript.door_hand.add(DoorCardScript.new(DoorCardScript.RoomType.SHOP))
	var hand_before: int = ExploreRunScript.door_hand.size()
	_enter_room(DoorCardScript.RoomType.SHOP)
	_runner.assert_eq(ExploreRunScript.enemy_total, 0, "Loja nao tem inimigos")
	_runner.assert_eq(ExploreRunScript.shop.stock.size(), 3, "Cada visita gera tres ofertas")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_before, "Entrada consome a porta e concede uma nova")
	_runner.assert_true(ExploreRunScript.complete_shop(), "Pode sair sem comprar")
	_runner.assert_true(ExploreRunScript.room_complete, "Sair da loja abre a porta de saida")


func test_empty_hand_at_shop_with_only_locked_dark_doors_gets_emergency_card() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.SHOP), "Entra na Loja da sala 2")
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(card)
	_runner.assert_true(ExploreRunScript.door_hand.is_empty(), "Reprodução deixa a mão vazia")
	_runner.assert_true(ExploreRunScript.complete_shop(), "Conclui a Loja sem recompensa de carta")
	_runner.assert_eq(ExploreRunScript.door_block_reason(3), "", "Memória já está aberta após restaurar Origem")
	_runner.assert_eq(ExploreRunScript.door_block_reason(4), "", "Caminho já está aberta após restaurar Origem")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Proteção concede carta para as portas escuras que exigem carta")
	_runner.assert_true(not ExploreRunScript.ensure_not_stuck(), "A carta de emergência é concedida uma vez por sala")


func test_blocked_destination_rejects_without_side_effects_and_open_part_return_works() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.SHOP), "Entra na Loja da sala 2 de Origem")
	_runner.assert_true(ExploreRunScript.complete_shop(), "Conclui a Loja de Origem")
	_runner.assert_true(_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE), "Origem restaurada permite entrar na Memória")
	_complete_battle_room(80.0)
	var cards_before: Array[Dictionary] = ExploreRunScript.door_hand.to_array()
	var rooms_before: Dictionary = ExploreRunScript.chapter_map.rooms.duplicate(true)
	var route_before: Array[Dictionary] = ExploreRunScript.route_log.entries.duplicate(true)
	var checkpoint_before: Dictionary = ExploreRunScript.checkpoint.duplicate(true)
	var chest_before: Array[Dictionary] = ExploreRunScript.chest_cards.duplicate(true)
	var room_before: int = ExploreRunScript.chapter_map.current_room_id
	var counts_before: Array[int] = [ExploreRunScript.run_xp, ExploreRunScript.run_ink, ExploreRunScript.run_dp, ExploreRunScript.run_cards.size()]
	var explore_ui: Control = ExploreScene.instantiate() as Control
	explore_ui.set("_world", explore_ui.get_node("World"))
	explore_ui.set("_status", explore_ui.get_node("Status"))
	explore_ui.set("_notice", explore_ui.get_node("Notice"))
	explore_ui.set("_chapter_map", ExploreRunScript.chapter_map)
	explore_ui.set("_floor_rect", Rect2(Vector2(40.0, 104.0), Vector2(1000.0, 600.0)))
	var door_gesture: Control = DoorGestureScript.new()
	explore_ui.add_child(door_gesture)
	explore_ui.set("_door_gesture", door_gesture)
	explore_ui.set("_enemy_markers", {})
	explore_ui.set("_door_markers", {})
	explore_ui.set("_world_objects", [])
	var door_markers: Dictionary = explore_ui.get("_door_markers")
	explore_ui.call("_build_doors")
	door_markers = explore_ui.get("_door_markers")
	var blocked_marker: ColorRect = door_markers[5]
	var marker_label: Label = blocked_marker.get_child(0) as Label
	_runner.assert_true(marker_label.text.contains("BLOQUEADA"), "UI rotula Destino fechado como BLOQUEADA")
	_runner.assert_true(blocked_marker.color != Color("#565a62"), "Porta bloqueada usa cor distinta")
	var player_marker: ColorRect = explore_ui.get("_player") as ColorRect
	if player_marker == null:
		player_marker = ColorRect.new()
		player_marker.size = Vector2(30.0, 36.0)
		(explore_ui.get("_world") as Control).add_child(player_marker)
		explore_ui.set("_player", player_marker)
	player_marker.position = blocked_marker.position + (blocked_marker.size - player_marker.size) * 0.5
	explore_ui.call("_interact")
	_runner.assert_eq(ExploreRunScript.notice, "Destino ainda fechado. Falta restaurar: Memória e Caminho.", "UI mostra o requisito faltante")
	_runner.assert_true(explore_ui.get("_door_panel") == null, "Interagir não abre a grade de cartas")
	_runner.assert_true(not (explore_ui.get("_door_gesture") as Object).call("is_active"), "Interagir não dispara gesto de porta")
	ExploreRunScript.notice = ""
	var enter_event: InputEventAction = InputEventAction.new()
	enter_event.action = "ui_accept"
	enter_event.pressed = true
	explore_ui.call("_unhandled_input", enter_event)
	_runner.assert_eq(ExploreRunScript.notice, "Destino ainda fechado. Falta restaurar: Memória e Caminho.", "Enter também mostra o requisito da porta bloqueada")
	_runner.assert_true(explore_ui.get("_door_panel") == null, "Enter não abre a grade de cartas")
	_runner.assert_true(not (explore_ui.get("_door_gesture") as Object).call("is_active"), "Enter não dispara gesto de porta")
	explore_ui.free()
	_runner.assert_true(not ExploreRunScript.enter_revealed_room(5, DoorCardScript.RoomType.BATTLE), "Destino fechado rejeita abertura no domínio")
	_runner.assert_eq(ExploreRunScript.door_hand.to_array(), cards_before, "Bloqueio não gasta cartas")
	_runner.assert_eq(ExploreRunScript.chapter_map.rooms, rooms_before, "Bloqueio não revela nem altera salas")
	_runner.assert_eq(ExploreRunScript.route_log.entries, route_before, "Bloqueio não registra rota")
	_runner.assert_eq(ExploreRunScript.checkpoint, checkpoint_before, "Bloqueio não muda checkpoint")
	_runner.assert_eq(ExploreRunScript.chest_cards, chest_before, "Bloqueio não altera origem de carta de baú")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, room_before, "Bloqueio não move o jogador")
	_runner.assert_eq([ExploreRunScript.run_xp, ExploreRunScript.run_ink, ExploreRunScript.run_dp, ExploreRunScript.run_cards.size()], counts_before, "Bloqueio não muda contadores")
	_runner.assert_true(ExploreRunScript.enter_revealed_room(6, DoorCardScript.RoomType.BATTLE), "Sala 6 interna à Memória pode ser aberta")
	_complete_battle_room(80.0)
	_runner.assert_true(ExploreRunScript.enter_visited_room(3), "Retorno 6→3 dentro da parte aberta funciona")


func test_blocked_dark_doors_do_not_trigger_useless_emergency_card() -> void:
	ExploreRunScript.start(BalanceScript.new())
	for room_id: int in [1, 2, 3, 4, 6, 7]:
		var room: Dictionary = ExploreRunScript.chapter_map.rooms[room_id]
		room["state"] = ChapterMapScript.State.VISITED
		room["room_type"] = DoorCardScript.RoomType.BATTLE
		room["cleared"] = room_id == 1 or room_id == 2 or room_id == 3 or room_id == 6
		ExploreRunScript.chapter_map.rooms[room_id] = room
	ExploreRunScript.chapter_map.current_room_id = 6
	ExploreRunScript.room_number = 6
	ExploreRunScript.room_type = DoorCardScript.RoomType.BATTLE
	ExploreRunScript.room_complete = true
	ExploreRunScript.enemy_total = 0
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(card)
	_runner.assert_true(ExploreRunScript.door_block_reason(8) != "", "Porta escura 6→8 está bloqueada até restaurar Caminho")
	_runner.assert_true(ExploreRunScript.enter_visited_room(3), "Retorno 6→3 segue permitido")
	_runner.assert_true(not ExploreRunScript.ensure_not_stuck(), "Portas escuras bloqueadas não contam como saída para carta inútil")
	_runner.assert_true(ExploreRunScript.door_hand.is_empty(), "Bloqueio de Destino não concede carta que não pode ser usada")


func test_treasure_drops_exit_card_and_cancel_keeps_card() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	var card: DoorCardScript = _find_card(DoorCardScript.RoomType.TREASURE)
	var hand: DoorHandScript = ExploreRunScript.door_hand
	var original_size: int = hand.size()
	var door: DoorScript = DoorScript.new(hand)
	door.cancel()
	_runner.assert_eq(hand.size(), original_size, "Cancelar porta nao consome carta")
	_runner.assert_true(hand.contains(card), "Carta continua disponivel apos cancelar")
	_enter_room(DoorCardScript.RoomType.TREASURE)
	for remaining_card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(remaining_card)
	_runner.assert_true(ExploreRunScript.door_hand.is_empty(), "Setup prepara mao vazia no tesouro")
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Baú conclui o tesouro")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Baú solta uma carta de porta")
	_runner.assert_true(not ExploreRunScript.door_hand.is_empty(), "Tesouro deixa uma saida disponivel")


func test_emergency_card_is_granted_once() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_runner.assert_true(ExploreRunScript.room_complete, "Sala concluida deixa a porta disponivel")
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(card)
	_runner.assert_true(ExploreRunScript.door_hand.is_empty(), "Setup esvazia a mao antes de sair")
	_runner.assert_true(ExploreRunScript.ensure_not_stuck(), "Protecao concede carta quando a saida nao tem opcao")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Protecao concede apenas uma carta")
	_runner.assert_eq(
		ExploreRunScript.door_hand.cards()[0].room_type,
		DoorCardScript.RoomType.BATTLE,
		"Carta de emergencia abre uma sala de batalha"
	)
	_runner.assert_true(not ExploreRunScript.ensure_not_stuck(), "Protecao nao concede uma segunda carta")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Mao continua com uma unica carta")


func test_health_persists_between_battles_and_menu_battle_starts_full() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(52.0)
	_runner.assert_eq(ExploreRunScript.player_hp, 52.0, "Vida restante e guardada ao concluir a sala")
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_runner.assert_eq(
		BattleScript.starting_player_hp(80.0, EXPLORE_SCENE_PATH, ExploreRunScript.player_hp),
		52.0,
		"Batalha de exploracao comeca com vida restante"
	)
	_complete_battle_room(31.0)
	_runner.assert_eq(ExploreRunScript.player_hp, 31.0, "Vida atualizada apos batalha seguinte")
	_runner.assert_eq(
		BattleScript.starting_player_hp(80.0, MAIN_MENU_SCENE_PATH, 31.0),
		80.0,
		"Batalha iniciada pelo menu comeca com vida cheia"
	)


func test_rest_heals_half_max_hp_once_and_clamps_to_maximum() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(20.0)
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(20.0)
	_enter_room(DoorCardScript.RoomType.REST)
	var cards_before: int = ExploreRunScript.door_hand.size()
	_runner.assert_true(ExploreRunScript.complete_rest(), "Descanso pode ser usado")
	_runner.assert_eq(ExploreRunScript.player_hp, 60.0, "Vida 20 recebe metade de 80")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), cards_before + 1, "Descanso solta uma carta de porta")
	_runner.assert_true(ExploreRunScript.room_complete, "Descanso abre a porta de saida")
	_runner.assert_true(not ExploreRunScript.complete_rest(), "Descanso so pode ser usado uma vez")
	_runner.assert_eq(ExploreRunScript.player_hp, 60.0, "Segundo uso nao cura de novo")
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_runner.assert_eq(
		BattleScript.starting_player_hp(80.0, EXPLORE_SCENE_PATH, ExploreRunScript.player_hp),
		60.0,
		"Sala util seguinte recebe a vida recuperada"
	)

	ExploreRunScript.start(balance)
	_complete_battle_room(70.0)
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(70.0)
	_enter_room(DoorCardScript.RoomType.REST)
	_runner.assert_true(ExploreRunScript.complete_rest(), "Segundo descanso pode ser concluido")
	_runner.assert_eq(ExploreRunScript.player_hp, 80.0, "Cura nao ultrapassa vida maxima")


func test_defeat_resets_health_reward_and_run_but_keeps_defeat_count() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.player_hp = 14.0
	ExploreRunScript.run_dp = 90
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.player_hp, 80.0, "Derrota restaura vida cheia")
	_runner.assert_eq(ExploreRunScript.run_dp, 0, "Derrota zera DP ganho na partida")
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Derrota reinicia na sala 1")
	_runner.assert_eq(ExploreRunScript.rooms_completed, 0, "Derrota limpa salas concluidas")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Derrota restaura mao inicial")
	_runner.assert_eq(ExploreRunScript.defeats, 1, "Derrota incrementa contador")


func test_boss_defeat_restarts_map_with_full_health() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	_restore_rooms_for_route_test([4, 6, 7])
	for step: Array in [[2, DoorCardScript.RoomType.BATTLE], [3, DoorCardScript.RoomType.BATTLE], [5, DoorCardScript.RoomType.BATTLE], [8, DoorCardScript.RoomType.BATTLE], [9, DoorCardScript.RoomType.BATTLE]]:
		_runner.assert_true(_enter_map_room_by_id(int(step[0]), int(step[1])), "Avanca ate sala %d" % int(step[0]))
		if int(step[0]) < 9:
			_complete_battle_room(80.0)
	ExploreRunScript.run_dp = 240
	ExploreRunScript.player_hp = 9.0
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.room_number, 5, "Derrota volta a entrada da parte Destino")
	_runner.assert_eq(ExploreRunScript.player_hp, 80.0, "Derrota do chefe restaura vida cheia")
	_runner.assert_eq(ExploreRunScript.run_dp, 0, "Reinicio limpa ganhos temporarios da partida")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 5, "Mapa volta ao checkpoint da parte")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(2)["state"], ChapterMapScript.State.VISITED, "Origem continua preservada")
	_runner.assert_true(not ExploreRunScript.boss_room, "Reinicio limpa estado de chefe")

func test_return_to_cleared_battle_does_not_restore_enemies_or_drop_a_card() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	var reward_hand_size: int = ExploreRunScript.door_hand.size()
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.TREASURE), "Entra na sala 2")
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Conclui a sala de tesouro")
	var hand_before_return: int = ExploreRunScript.door_hand.size()
	_runner.assert_true(ExploreRunScript.enter_visited_room(1), "Volta sem gastar carta")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_before_return, "Voltar nao consome carta")
	_runner.assert_eq(ExploreRunScript.enemies_remaining, 0, "Inimigos derrotados nao voltam")
	_runner.assert_true(ExploreRunScript.room_complete, "Sala limpa continua liberada")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_before_return, "Sala limpa nao solta carta novamente")
	_runner.assert_true(reward_hand_size > 0, "Batalha inicial manteve sua recompensa")

func test_defeat_resets_map_and_preserves_profile_progress_and_puddle_room_id() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: MemoryProfile = _new_memory_profile(balance)
	profile.xp = 275
	profile.domo_points = 86
	profile.ink_wallet = 20
	var collection_before: Array[Dictionary] = profile.collection.duplicate(true)
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_restore_rooms_for_route_test([4, 6, 7])
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(5, DoorCardScript.RoomType.BATTLE)
	ExploreRunScript.begin_battle(0, Vector2(140.0, 220.0))
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 5, "Derrota volta a entrada de Destino")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(2)["state"], ChapterMapScript.State.VISITED, "Salas limpas de Origem ficam visitadas")
	_runner.assert_eq(profile.xp, 275, "XP do perfil continua")
	_runner.assert_eq(profile.domo_points, 86, "DP do perfil continua")
	_runner.assert_eq(profile.collection, collection_before, "Colecao continua")
	_runner.assert_eq(profile.ink_puddle["room"], 5, "Poca guarda o id da sala da derrota")
	ProfileScript._shared_instance = _memory_profile


func test_unfinished_treasure_room_can_be_left_and_keeps_its_chest() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.TREASURE), "Entra no tesouro")
	_runner.assert_true(not ExploreRunScript.room_complete, "Tesouro continua disponivel")
	var first_chest_color: int = ExploreRunScript.chest_color
	_runner.assert_true(ExploreRunScript.enter_visited_room(1), "Sai antes de abrir o baú")
	_runner.assert_true(ExploreRunScript.enter_visited_room(2), "Retorna ao tesouro sem carta")
	_runner.assert_true(not ExploreRunScript.chest_opened, "Baú continua disponivel para uso")
	_runner.assert_eq(ExploreRunScript.chest_color, first_chest_color, "Cor do baú fechado permanece igual no retorno")
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Baú ainda pode ser aberto")


func test_shop_stock_is_kept_when_returning_to_its_room() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.SHOP), "Entra na loja da sala 2")
	var shop: RefCounted = ExploreRunScript.shop
	shop.stock.remove_at(0)
	var remaining_stock: Array[int] = shop.stock.duplicate()
	ExploreRunScript.complete_shop()
	_runner.assert_true(ExploreRunScript.enter_visited_room(1), "Volta a sala inicial sem carta")
	_runner.assert_true(ExploreRunScript.enter_visited_room(2), "Reentra na loja sem carta")
	_runner.assert_eq(ExploreRunScript.shop.stock, remaining_stock, "Estoque da visita permanece na sala")


func test_boss_configuration_creates_expected_enemy_and_deck() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var config: Dictionary = BattleScript.resolve_enemy_config(balance, {
		"name": "Curupira",
		"hp": balance.get_value("enemy.curupira.hp"),
		"damage": balance.get_value("enemy.curupira.damage"),
		"deck_size": balance.get_value("enemy.curupira.deck_size"),
		"number_min": balance.get_value("enemy.curupira.number_min"),
		"number_max": balance.get_value("enemy.curupira.number_max"),
		"combo_every_seconds": balance.get_value("enemy.curupira.combo_every_seconds"),
	})
	_runner.assert_eq(config["name"], "Curupira", "Nome do chefe vem da configuração")
	_runner.assert_eq(config["hp"], 300.0, "Vida do Curupira vem do balance")
	_runner.assert_eq(config["damage"], 3.0, "Dano do Curupira vem do balance")
	_runner.assert_eq(config["deck_min"], 12, "Tamanho minimo do deck do chefe")
	_runner.assert_eq(config["deck_max"], 12, "Tamanho maximo do deck do chefe")
	_runner.assert_eq(config["combo_every_seconds"], 10.0, "Intervalo de combo vem do balance")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4521
	var deck: Array[CardScript] = BattleScript.generate_enemy_deck(rng, config)
	_runner.assert_eq(deck.size(), 12, "Deck do chefe tem doze cartas")
	for card: CardScript in deck:
		_runner.assert_true(card.number >= 3 and card.number <= 9, "Carta do chefe esta entre 3 e 9")
	var fighter: FighterScript = FighterScript.new(float(config["hp"]))
	_runner.assert_eq(fighter.hp, 300.0, "Inimigo do chefe e criado com vida configurada")
	var ai: EnemyAIScript = EnemyAIScript.new(rng, 1.0, 2.0, 1.5, 0.0, float(config["combo_every_seconds"]))
	_runner.assert_eq(ai._combo_every_seconds, 10.0, "IA recebe combo programado do Curupira")


func test_boss_victory_summary_uses_chapter_completion_title() -> void:
	_runner.assert_eq(
		SummaryScript.title_for_run(true),
		"Cap" + String.chr(237) + "tulo 1 conclu" + String.chr(237) + "do",
		"Vitoria do chefe mostra fechamento do capitulo"
	)
	_runner.assert_eq(
		SummaryScript.title_for_run(false),
		"Partida concluída",
		"Demais fechamentos mantem titulo de partida"
	)
	_runner.assert_eq(
		SummaryScript.final_hp_text(18.0, 80.0),
		"Vida final: 18 / 80",
		"Resumo mostra vida final e vida maxima"
	)
	_runner.assert_eq(
		SummaryScript.final_hp_text(0.4, 80.0),
		"Vida final: 0.4 / 80",
		"Resumo preserva vida final fracionaria"
	)


func test_route_history_is_room_list_and_records_visited_branch_order() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
	_restore_rooms_for_route_test([3, 6, 7])
	_runner.assert_true(_enter_map_room_by_id(2, DoorCardScript.RoomType.TREASURE), "Revela sala 2")
	ExploreRunScript.complete_treasure()
	_runner.assert_true(_enter_map_room_by_id(4, DoorCardScript.RoomType.REST), "Escolhe ramificacao da sala 4")
	ExploreRunScript.complete_rest()
	_runner.assert_true(_enter_map_room_by_id(5, DoorCardScript.RoomType.BATTLE), "Retoma caminho ao chefe")
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(8, DoorCardScript.RoomType.BATTLE), "Entra na sala 8")
	_complete_battle_room(80.0)
	_runner.assert_true(_enter_map_room_by_id(9, DoorCardScript.RoomType.BATTLE), "Entra no chefe")
	_runner.assert_eq(ExploreRunScript.route_history, ["Sala 1 Batalha", "Sala 2 Tesouro", "Sala 4 Descanso", "Sala 5 Batalha", "Sala 8 Batalha", "Sala 9 Chefe"], "Resumo guarda caminho pela ramificacao")
	_runner.assert_eq(ExploreRunScript.route_name, ", ".join(ExploreRunScript.route_history), "Resumo recebe lista legivel de salas")


func test_continue_saves_and_restores_current_room_and_checkpoint_from_temp_file() -> void:
	_remove_run_save_test_file()
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.xp = 45
	profile.ink_wallet = 27
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(6, DoorCardScript.RoomType.BATTLE)
	ExploreRunScript.defeated_enemy_ids = [0]
	ExploreRunScript.chest_opened = true
	ExploreRunScript.chest_color = 2
	ExploreRunScript.boxes_remaining = 1
	ExploreRunScript.rest_used = true
	ExploreRunScript.room_complete = true
	ExploreRunScript.run_xp = 36
	ExploreRunScript.run_ink = 12
	ExploreRunScript.run_dp = 7
	ExploreRunScript.run_cards = ["Porta Tesouro"]
	ExploreRunScript._persist_current_room()
	var shop_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	shop_rng.seed = 190
	var saved_shop: ShopScript = ShopScript.new(shop_rng, balance)
	saved_shop.stock = [2, 5]
	ExploreRunScript.shop_by_room[6] = saved_shop
	ExploreRunScript.player_hp = 53.0
	_runner.assert_eq(ExploreRunScript.save_book_run(RUN_SAVE_TEST_PATH), OK, "Grava tentativa no arquivo temporario")
	var loaded: ProfileScript = ProfileScript.load(RUN_SAVE_TEST_PATH, balance)
	_runner.assert_true(RunSaveScript.validate(loaded.book_run), "Bloco salvo continua valido")
	var memory_loaded: MemoryProfile = _copy_to_memory_profile(loaded)
	ProfileScript._shared_instance = memory_loaded
	ExploreRunScript.active = false
	_runner.assert_true(ExploreRunScript.restore_book_run(balance), "Continua a tentativa salva")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 6, "Retoma na segunda sala de Memoria")
	_runner.assert_eq(ExploreRunScript.player_hp, 53.0, "Vida do jogador e restaurada")
	_runner.assert_eq(ProfileScript.shared().xp, 45, "XP do perfil continua igual")
	_runner.assert_eq(ProfileScript.shared().ink_wallet, 27, "Tinta do perfil continua igual")
	_runner.assert_true(ExploreRunScript.chapter_map.room_data(1)["cleared"], "Mapa preserva salas limpas ao continuar")
	var room_six: Dictionary = ExploreRunScript.chapter_map.room_content(6)
	_runner.assert_eq(room_six["defeated_enemy_ids"], [0], "Estado dos inimigos e restaurado")
	_runner.assert_eq(room_six["chest_color"], 2, "Cor do bau e restaurada")
	_runner.assert_true(room_six["chest_opened"], "Bau aberto e restaurado")
	_runner.assert_eq(room_six["boxes_remaining"], 1, "Caixas restantes sao restauradas")
	_runner.assert_true(room_six["rest_used"], "Descanso usado e restaurado")
	_runner.assert_true(room_six["cleared"], "Sala limpa e restaurada")
	_runner.assert_eq(ExploreRunScript.run_xp, 36, "Contador de XP e restaurado")
	_runner.assert_eq(ExploreRunScript.run_ink, 12, "Contador de Tinta e restaurado")
	_runner.assert_eq(ExploreRunScript.run_dp, 7, "Contador de DP e restaurado")
	_runner.assert_eq(ExploreRunScript.run_cards, ["Porta Tesouro"], "Cartas do resumo sao restauradas")
	_runner.assert_eq(ExploreRunScript.shop_by_room[6].stock, [2, 5], "Estoque da loja e salvo por sala")
	_runner.assert_eq(ExploreRunScript.checkpoint["part_id"], "Memoria", "Checkpoint de Memoria e carregado")
	_runner.assert_eq(ExploreRunScript.door_hand.to_array().size(), loaded.book_run["hand"].size(), "Mao com origem das cartas e restaurada")
	_runner.assert_eq(ExploreRunScript.door_hand.cards()[0].origin_id, loaded.book_run["hand"][0]["origin_id"], "Origem da carta permanece")
	_runner.assert_eq(ExploreRunScript.previous_room_id, 3, "Porta de entrada da sala salva e restaurada")
	ExploreRunScript.begin_battle(0, Vector2(140.0, 220.0))
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 3, "Perder depois de Continuar volta ao checkpoint")
	_runner.assert_eq(ExploreRunScript.room_number, 3, "Sala ativa acompanha o checkpoint restaurado")
	_runner.assert_eq(memory_loaded.ink_puddle["room"], 6, "Derrota depois do reload cria a poça na sala correta")
	_remove_run_save_test_file()
	ProfileScript._shared_instance = _memory_profile


func test_legacy_destination_save_continues_and_legacy_access_does_not_leak_to_new_run() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: MemoryProfile = _new_memory_profile(balance)
	profile.xp = 135
	profile.ink_wallet = 47
	profile.chapter1_done = true
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	var map: ChapterMapScript = ExploreRunScript.chapter_map
	map.rooms[5]["state"] = ChapterMapScript.State.VISITED
	map.rooms[5]["room_type"] = DoorCardScript.RoomType.BATTLE
	map.current_room_id = 5
	ExploreRunScript.room_number = 5
	ExploreRunScript.room_type = DoorCardScript.RoomType.BATTLE
	ExploreRunScript.room_complete = false
	ExploreRunScript.enemy_total = 1
	ExploreRunScript.enemies_remaining = 1
	var saved_hand: Array[Dictionary] = ExploreRunScript.door_hand.to_array()
	var saved_checkpoint: Dictionary = ExploreRunScript.checkpoint.duplicate(true)
	_runner.assert_eq(ExploreRunScript.save_book_run(), OK, "Save de tentativa legado e gravado")
	_runner.assert_eq(profile.book_run.get("legacy_open_parts"), [], "Save novo grava a lista de compatibilidade vazia")
	profile.book_run.erase("legacy_open_parts")
	_runner.assert_true(ExploreRunScript.restore_book_run(balance), "T-049 sem campo novo continua carregando")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 5, "Continua retoma a sala de Destino")
	_runner.assert_eq(ExploreRunScript.door_hand.to_array(), saved_hand, "Continua preserva a mão")
	_runner.assert_eq(ExploreRunScript.checkpoint, saved_checkpoint, "Continua preserva checkpoint")
	_runner.assert_eq(profile.xp, 135, "Continua preserva XP permanente")
	_runner.assert_eq(profile.ink_wallet, 47, "Continua preserva carteira permanente")
	_runner.assert_true(ExploreRunScript.legacy_open_parts.has("Destino"), "Parte visitada herdada mantém acesso nesta tentativa")
	_runner.assert_true(profile.book_run.get("legacy_open_parts", []).has("Destino"), "Campo legado passa a constar no slot")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 1, "Derrota mantém o rollback do T-049")
	_runner.assert_true(ExploreRunScript.legacy_open_parts.has("Destino"), "Derrota preserva compatibilidade na tentativa")
	ExploreRunScript.start(balance)
	_runner.assert_true(ExploreRunScript.legacy_open_parts.is_empty(), "Livro novo limpa partes legadas")
	_runner.assert_true(not BookProgressScript.is_part_open("Destino", ExploreRunScript.chapter_map, ExploreRunScript.part_map, ExploreRunScript.legacy_open_parts), "chapter1_done não abre Destino em livro novo")
	ProfileScript._shared_instance = _memory_profile


func test_defeat_returns_to_part_checkpoint_and_reverts_xp_together() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: MemoryProfile = _new_memory_profile(balance)
	profile.xp = 70
	profile.ink_wallet = 40
	profile.ink_puddle = {"room": 1, "x": 4.0, "y": 5.0, "amount": 3}
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE)
	_runner.assert_eq(ExploreRunScript.checkpoint["part_id"], "Memoria", "Entrada da sala 3 cria checkpoint de Memoria")
	_complete_battle_room(80.0)
	_enter_map_room_by_id(6, DoorCardScript.RoomType.BATTLE)
	profile.xp = 155
	profile.level = 2
	profile.hp_upgrades = 1
	profile.domo_points = 86
	ExploreRunScript.run_xp += 85
	ExploreRunScript.player_hp = 18.0
	ExploreRunScript.begin_battle(0, Vector2(140.0, 220.0))
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 3, "Derrota volta a entrada de Memoria")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(1)["cleared"], true, "Origem continua limpa")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(2)["cleared"], true, "Origem preserva a segunda sala limpa")
	_runner.assert_eq(profile.xp, 70, "XP volta ao checkpoint")
	_runner.assert_eq(profile.level, 1, "Nivel ganho depois do checkpoint tambem volta")
	_runner.assert_eq(profile.hp_upgrades, 0, "Melhoria ganha depois do checkpoint tambem volta")
	_runner.assert_eq(ExploreRunScript.run_xp, 0, "Ganhos desfeitos nao acumulam")
	_runner.assert_eq(profile.ink_puddle["room"], 6, "Poça aparece na sala da derrota")
	var expected_loss: int = floori(40.0 * float(balance.get_value("ink.lost_on_death")))
	_runner.assert_eq(profile.ink_wallet, 40 - expected_loss, "Perda de Tinta e calculada uma vez sobre a carteira do checkpoint")
	_runner.assert_eq(profile.ink_puddle["amount"], expected_loss, "A regra de slot único substitui a poça preexistente (provisório)")
	_runner.assert_eq(profile.domo_points, 86, "DP permanente ganho na tentativa permanece")
	ProfileScript._shared_instance = _memory_profile


func test_alternate_part_entry_does_not_reveal_canonical_room_on_live_map() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_restore_rooms_for_route_test([4, 7])
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(6, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(8, DoorCardScript.RoomType.BATTLE)
	_runner.assert_eq(ExploreRunScript.checkpoint["part_id"], "Destino", "Entrada alternativa em Destino cria checkpoint canonico")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(5)["state"], ChapterMapScript.State.DARK, "Checkpoint nao revela a sala 5 no mapa vivo")
	_runner.assert_true(not ExploreRunScript.enter_visited_room(5), "Sala 5 ainda exige carta para ser aberta")


func test_chest_card_survives_second_defeat_after_being_returned() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: MemoryProfile = _new_memory_profile(balance)
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.TREASURE)
	ExploreRunScript.complete_treasure()
	var chest_card: DoorCardScript = null
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.origin_id == "room:3:chest":
			chest_card = card
	_runner.assert_true(chest_card != null, "Baú concede carta identificada")
	ExploreRunScript.enter_revealed_room(6, DoorCardScript.RoomType.BATTLE, "", chest_card.origin_id)
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	var spent_room: int = -99
	for record: Dictionary in ExploreRunScript.chest_cards:
		if str(record.get("origin_id", "")) == "room:3:chest":
			spent_room = int(record.get("spent_room", -99))
	_runner.assert_eq(spent_room, -1, "Devolver carta limpa o destino da porta anterior")
	var next_battle_card: DoorCardScript = null
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.room_type == DoorCardScript.RoomType.BATTLE and card.origin_id != "room:3:chest":
			next_battle_card = card
	if next_battle_card == null:
		next_battle_card = DoorCardScript.new(DoorCardScript.RoomType.BATTLE)
		ExploreRunScript.door_hand.add(next_battle_card)
	ExploreRunScript.door_hand.remove(next_battle_card)
	ExploreRunScript.enter_revealed_room(6, DoorCardScript.RoomType.BATTLE, "", next_battle_card.origin_id)
	_complete_battle_room(80.0)
	var room_eight_card: DoorCardScript = _find_card(DoorCardScript.RoomType.BATTLE)
	if room_eight_card != null and room_eight_card.origin_id == "room:3:chest":
		room_eight_card = null
	if room_eight_card == null:
		room_eight_card = DoorCardScript.new(DoorCardScript.RoomType.BATTLE)
		ExploreRunScript.door_hand.add(room_eight_card)
	ExploreRunScript.door_hand.remove(room_eight_card)
	ExploreRunScript.enter_revealed_room(8, DoorCardScript.RoomType.BATTLE, "", room_eight_card.origin_id)
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	var chest_card_still_held: bool = false
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		chest_card_still_held = chest_card_still_held or card.origin_id == "room:3:chest"
	_runner.assert_true(chest_card_still_held, "Segunda derrota preserva carta de baú ainda na mão")
	ProfileScript._shared_instance = _memory_profile


func test_post_checkpoint_chest_card_returns_when_its_door_is_undone() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: MemoryProfile = _new_memory_profile(balance)
	ProfileScript._shared_instance = profile
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.TREASURE)
	_runner.assert_eq(ExploreRunScript.checkpoint["part_id"], "Memoria", "Entrada da parte registra checkpoint antes do baú")
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Baú concede uma carta única")
	var chest_card: DoorCardScript = null
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.origin_id == "room:3:chest":
			chest_card = card
	_runner.assert_true(chest_card != null, "Carta registra a origem do baú")
	_runner.assert_true(ExploreRunScript.enter_revealed_room(6, chest_card.room_type, "", chest_card.origin_id), "Carta do baú abre sala 6")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 3, "Rollback volta à entrada de Memoria")
	_runner.assert_true(ExploreRunScript.chest_opened, "Baú permanece aberto")
	var recovered: bool = false
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		recovered = recovered or card.origin_id == "room:3:chest"
	_runner.assert_true(recovered, "Carta gasta na porta desfeita volta à mão")
	_runner.assert_true(not ExploreRunScript.complete_treasure(), "Baú aberto não paga de novo")
	_runner.assert_true(ExploreRunScript.chapter_map.room_data(3)["cleared"], "Baú persistente também conclui a sala")
	ProfileScript._shared_instance = _memory_profile


func test_failed_save_keeps_previous_run_and_displays_error_in_pause() -> void:
	_remove_run_save_test_file()
	var balance: BalanceScript = BalanceScript.new()
	var source: ProfileScript = ProfileScript.new_default(balance)
	ProfileScript._shared_instance = source
	ExploreRunScript.start(balance)
	_runner.assert_eq(ExploreRunScript.save_book_run(RUN_SAVE_TEST_PATH), OK, "Cria um slot anterior valido")
	var saved: ProfileScript = ProfileScript.load(RUN_SAVE_TEST_PATH, balance)
	var failing: FailingProfile = FailingProfile.new()
	var copied: MemoryProfile = _copy_to_memory_profile(saved)
	failing.collection = copied.collection
	failing.deck = copied.deck
	failing.discovered_combos = copied.discovered_combos
	failing.level = copied.level
	failing.xp = copied.xp
	failing.hp_upgrades = copied.hp_upgrades
	failing.card_point_upgrades = copied.card_point_upgrades
	failing.damage_upgrades = copied.damage_upgrades
	failing.pending_levels = copied.pending_levels
	failing.ink_wallet = copied.ink_wallet
	failing.ink_puddle = copied.ink_puddle
	failing.domo_points = copied.domo_points
	failing.chapter1_done = copied.chapter1_done
	failing.book_run = saved.book_run.duplicate(true)
	var previous_run: Dictionary = failing.book_run.duplicate(true)
	ProfileScript._shared_instance = failing
	var explore: Control = ExploreScene.instantiate() as Control
	_runner.root.add_child(explore)
	explore.call("_open_pause_panel")
	explore.call("_save_and_exit")
	_runner.assert_eq(failing.book_run, previous_run, "Falha não troca o último save valido")
	_runner.assert_true(not str(explore.get("_pause_status").text).is_empty(), "Painel exibe a falha sem procurar um nó inexistente")
	_runner.assert_true(ExploreRunScript.active, "Falha mantém o jogador na exploração")
	explore.free()
	_remove_run_save_test_file()
	ProfileScript._shared_instance = _memory_profile
	ExploreRunScript.active = false


func test_unique_last_enemy_drop_does_not_return_after_checkpoint_retry() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	var initial_hand: int = ExploreRunScript.door_hand.size()
	_complete_battle_room(80.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), initial_hand + 1, "Primeira queda concede uma carta")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), initial_hand, "Mão volta ao checkpoint")
	_complete_battle_room(80.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), initial_hand, "Id único da queda impede carta repetida")


func _remove_run_save_test_file() -> void:
	if FileAccess.file_exists(RUN_SAVE_TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_TEST_PATH))


func _restore_rooms_for_route_test(room_ids: Array[int]) -> void:
	for room_id: int in room_ids:
		var room: Dictionary = ExploreRunScript.chapter_map.rooms[room_id]
		room["cleared"] = true
		ExploreRunScript.chapter_map.rooms[room_id] = room

func _complete_battle_room(hp_after_battle: float) -> void:
	for enemy_id: int in range(ExploreRunScript.enemy_total):
		ExploreRunScript.begin_battle(enemy_id)
		ExploreRunScript.finish_battle(true, hp_after_battle)


func _enter_room(room_type: int) -> void:
	for neighbor_id: int in ExploreRunScript.chapter_map.neighbors(ExploreRunScript.chapter_map.current_room_id):
		var room: Dictionary = ExploreRunScript.chapter_map.room_data(neighbor_id)
		if int(room["state"]) == ChapterMapScript.State.DARK:
			_enter_map_room_by_id(neighbor_id, room_type)
			return
	for neighbor_id: int in ExploreRunScript.chapter_map.neighbors(ExploreRunScript.chapter_map.current_room_id):
		var room: Dictionary = ExploreRunScript.chapter_map.room_data(neighbor_id)
		if int(room["room_type"]) == room_type and int(room["state"]) == ChapterMapScript.State.VISITED:
			ExploreRunScript.enter_visited_room(neighbor_id)
			return
	_runner.assert_true(false, "Ha uma sala vizinha para a transicao solicitada")


func _enter_map_room_by_id(room_id: int, room_type: int) -> bool:
	var card: DoorCardScript = _find_card(room_type)
	if card == null:
		card = DoorCardScript.new(room_type)
		ExploreRunScript.door_hand.add(card)
	var is_boss: bool = bool(ExploreRunScript.chapter_map.room_data(room_id).get("is_boss", false))
	var door: DoorScript = DoorScript.new(ExploreRunScript.door_hand)
	var destination: Variant = door.confirm(card, is_boss)
	_runner.assert_true(destination is Dictionary, "Carta confirma o destino escolhido")
	if destination is not Dictionary:
		return false
	return ExploreRunScript.enter_revealed_room(room_id, int(destination["room_type"]), "", card.origin_id)

func _enter_next_map_room_using_available_card(room_id: int) -> bool:
	var cards: Array[DoorCardScript] = ExploreRunScript.door_hand.cards()
	if cards.is_empty():
		return false
	var card: DoorCardScript = cards[0]
	var is_boss: bool = bool(ExploreRunScript.chapter_map.room_data(room_id).get("is_boss", false))
	var destination: Variant = DoorScript.new(ExploreRunScript.door_hand).confirm(card, is_boss)
	if destination is not Dictionary:
		return false
	return ExploreRunScript.enter_revealed_room(room_id, int(destination["room_type"]))


func _find_card(room_type: int) -> DoorCardScript:
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.room_type == room_type:
			return card
	return null
