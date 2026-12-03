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
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_four_room_reward_combinations_finish_at_summary() -> void:
	var combinations: Array = [
		[DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.TREASURE],
		[DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.BATTLE],
		[DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.TREASURE],
		[DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.BATTLE],
		[DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.TREASURE],
		[DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.BATTLE],
		[DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.TREASURE],
		[DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.BATTLE, DoorCardScript.RoomType.BATTLE],
	]
	for index: int in range(combinations.size()):
		var balance: BalanceScript = BalanceScript.new()
		ExploreRunScript.start(balance)
		_runner.assert_eq(ExploreRunScript.total_rooms, 4, "Run usa a sala inicial e tres salas escolhidas")
		_complete_battle_room(80.0)
		for room_type: int in combinations[index]:
			_enter_room(room_type)
			if room_type == DoorCardScript.RoomType.TREASURE:
				_runner.assert_true(ExploreRunScript.complete_treasure(), "Tesouro pode ser concluido")
			else:
				_complete_battle_room(80.0)
		_runner.assert_true(ExploreRunScript.is_boss_door(), "Ultima sala escolhida abre a porta do chefe")
		_runner.assert_true(not ExploreRunScript.reward_complete, "Resumo aguarda a vitoria do chefe")
		_runner.assert_true(ExploreRunScript.enter_boss_room(), "Porta leva ao chefe")
		_runner.assert_eq(ExploreRunScript.enemy_total, 1, "Sala do chefe tem um inimigo")
		ExploreRunScript.begin_battle(0)
		ExploreRunScript.finish_battle(true, 80.0)
		_runner.assert_eq(ExploreRunScript.rooms_completed, 5, "Resumo conta o chefe")
		_runner.assert_true(ExploreRunScript.reward_complete, "Vitoria do chefe encerra a partida")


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


func test_boss_defeat_restarts_run_with_full_health() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.rooms_completed = ExploreRunScript.total_rooms
	ExploreRunScript.room_complete = true
	ExploreRunScript.run_dp = 240
	ExploreRunScript.player_hp = 9.0
	_runner.assert_true(ExploreRunScript.enter_boss_room(), "Partida entra no chefe")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Derrota do chefe volta a sala 1")
	_runner.assert_eq(ExploreRunScript.player_hp, 80.0, "Derrota do chefe restaura vida cheia")
	_runner.assert_eq(ExploreRunScript.run_dp, 0, "Derrota do chefe zera DP ganho")
	_runner.assert_true(not ExploreRunScript.boss_room, "Reinicio limpa estado de chefe")


func test_every_room_completion_has_a_door_or_final_summary() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_complete_battle_room(80.0)
	_runner.assert_true(ExploreRunScript.room_complete, "Primeira sala conclui")
	_runner.assert_true(not ExploreRunScript.reward_complete, "Primeira sala abre porta, nao resumo")
	_runner.assert_true(not ExploreRunScript.door_hand.is_empty(), "Batalha deixa carta de saida")
	_enter_room(DoorCardScript.RoomType.TREASURE)
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(card)
	ExploreRunScript.complete_treasure()
	_runner.assert_true(not ExploreRunScript.door_hand.is_empty(), "Tesouro deixa carta para proxima porta")
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(80.0)
	_enter_room(DoorCardScript.RoomType.TREASURE)
	ExploreRunScript.complete_treasure()
	_runner.assert_true(ExploreRunScript.is_boss_door(), "Ultima sala abre a porta do chefe")
	ExploreRunScript.enter_boss_room()
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 50.0)
	_runner.assert_true(ExploreRunScript.reward_complete, "Vitoria do chefe conclui a partida")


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


func test_route_history_preserves_room_order_through_boss() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.defeats = 2
	_complete_battle_room(20.0)
	_enter_room(DoorCardScript.RoomType.TREASURE)
	ExploreRunScript.complete_treasure()
	_enter_room(DoorCardScript.RoomType.REST)
	ExploreRunScript.complete_rest()
	_enter_room(DoorCardScript.RoomType.BATTLE)
	_complete_battle_room(25.0)
	_runner.assert_true(ExploreRunScript.enter_boss_room(), "Rota avanca ao chefe")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 18.0)
	_runner.assert_eq(
		ExploreRunScript.route_history,
		["Batalha", "Tesouro", "Descanso", "Batalha", "Chefe"],
		"Rota registra as salas na ordem concluida"
	)
	_runner.assert_eq(
		ExploreRunScript.route_name,
		"Batalha -> Tesouro -> Descanso -> Batalha -> Chefe",
		"Resumo recebe a rota completa"
	)
	_runner.assert_eq(ExploreRunScript.run_xp, 0, "Resumo separa XP efetivamente registrado")
	_runner.assert_eq(ExploreRunScript.defeats, 2, "Resumo conserva derrotas anteriores desta partida")
	_runner.assert_eq(ExploreRunScript.player_hp, 18.0, "Vida final vem da luta contra o chefe")


func _complete_battle_room(hp_after_battle: float) -> void:
	for enemy_id: int in range(ExploreRunScript.enemy_total):
		ExploreRunScript.begin_battle(enemy_id)
		ExploreRunScript.finish_battle(true, hp_after_battle)


func _enter_room(room_type: int) -> void:
	var card: DoorCardScript = _find_card(room_type)
	if card == null:
		card = DoorCardScript.new(room_type)
		ExploreRunScript.door_hand.add(card)
	var door: DoorScript = DoorScript.new(ExploreRunScript.door_hand)
	var destination: Variant = door.confirm(card)
	_runner.assert_true(destination is Dictionary, "Porta confirma o destino escolhido")
	if destination is Dictionary:
		_runner.assert_true(
			ExploreRunScript.enter_next_room(int(destination["room_type"])),
			"Partida avanca para a sala seguinte"
		)


func _find_card(room_type: int) -> DoorCardScript:
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.room_type == room_type:
			return card
	return null
