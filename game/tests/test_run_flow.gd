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
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"


class MemoryProfile extends ProfileScript:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return OK

var _runner: SceneTree
var _memory_profile: MemoryProfile


func _init(runner: SceneTree) -> void:
	_runner = runner
	_memory_profile = _new_memory_profile(BalanceScript.new())
	ProfileScript._shared_instance = _memory_profile


func _new_memory_profile(balance: BalanceScript) -> MemoryProfile:
	var source: ProfileScript = ProfileScript.new_default(balance)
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
	return profile


func test_fixed_map_path_to_boss_is_five_doors_and_finishes_the_chapter() -> void:
	ExploreRunScript.start(BalanceScript.new())
	_complete_battle_room(80.0)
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
	for step: Array in [[2, DoorCardScript.RoomType.BATTLE], [3, DoorCardScript.RoomType.BATTLE], [5, DoorCardScript.RoomType.BATTLE], [8, DoorCardScript.RoomType.BATTLE], [9, DoorCardScript.RoomType.BATTLE]]:
		_runner.assert_true(_enter_map_room_by_id(int(step[0]), int(step[1])), "Avanca ate sala %d" % int(step[0]))
		if int(step[0]) < 9:
			_complete_battle_room(80.0)
	ExploreRunScript.run_dp = 240
	ExploreRunScript.player_hp = 9.0
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Derrota do chefe volta a sala 1")
	_runner.assert_eq(ExploreRunScript.player_hp, 80.0, "Derrota do chefe restaura vida cheia")
	_runner.assert_eq(ExploreRunScript.run_dp, 0, "Reinicio limpa ganhos temporarios da partida")
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 1, "Mapa reinicia na entrada")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(2)["state"], ChapterMapScript.State.DARK, "Mapa inteiro volta a escuro")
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
	_enter_map_room_by_id(2, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(3, DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_map_room_by_id(5, DoorCardScript.RoomType.BATTLE)
	ExploreRunScript.begin_battle(0, Vector2(140.0, 220.0))
	ExploreRunScript.register_defeat()
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.chapter_map.current_room_id, 1, "Derrota reinicia na sala 1")
	_runner.assert_eq(ExploreRunScript.chapter_map.room_data(2)["state"], ChapterMapScript.State.DARK, "Mapa volta todo ao escuro")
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
	return ExploreRunScript.enter_revealed_room(room_id, int(destination["room_type"]))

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
