extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_treasure_route_reward() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_finish_first_room()
	var card: DoorCardScript = _find_card(DoorCardScript.RoomType.TREASURE)
	var door: DoorScript = DoorScript.new(ExploreRunScript.door_hand)
	var destination: Dictionary = door.confirm(card)
	ExploreRunScript.enter_second_room(int(destination["room_type"]))
	_runner.assert_true(ExploreRunScript.complete_treasure(), "Baú da rota Tesouro abre uma vez")
	_runner.assert_eq(ExploreRunScript.reward_points, 30, "Recompensa Tesouro")
	_runner.assert_eq(ExploreRunScript.route_name, "Tesouro", "Resumo identifica rota Tesouro")


func test_battle_route_reward() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_finish_first_room()
	var card: DoorCardScript = _find_card(DoorCardScript.RoomType.BATTLE)
	var destination: Dictionary = DoorScript.new(ExploreRunScript.door_hand).confirm(card)
	ExploreRunScript.enter_second_room(int(destination["room_type"]))
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true)
	_runner.assert_eq(ExploreRunScript.reward_points, 60, "Recompensa Batalha")
	_runner.assert_true(ExploreRunScript.reward_complete, "VitÃ³ria conclui a rota Batalha")


func test_defeat_restarts_run_without_reward() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.reward_points = 30
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(false)
	_runner.assert_eq(ExploreRunScript.defeats, 1, "Derrota incrementa contagem")
	_runner.assert_eq(ExploreRunScript.reward_points, 0, "Derrota limpa recompensa")
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Derrota reinicia na sala 1")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Derrota restaura mÃ£o inicial")
	_runner.assert_eq(ExploreRunScript.enemies_remaining, 2, "Derrota restaura inimigos iniciais")
	_runner.assert_eq(ExploreRunScript.defeats, 1, "Contagem permanece durante a nova tentativa")


func test_replay_starts_clean() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	ExploreRunScript.defeats = 2
	_finish_first_room()
	ExploreRunScript.start(balance)
	_runner.assert_eq(ExploreRunScript.room_number, 1, "Replay volta à sala 1")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "Replay restaura mão inicial")
	_runner.assert_eq(ExploreRunScript.reward_points, 0, "Replay limpa recompensa")
	_runner.assert_eq(ExploreRunScript.defeats, 0, "Replay limpa derrotas")


func test_emergency_card_is_granted_once() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_finish_first_room()
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		ExploreRunScript.door_hand.remove(card)
	_runner.assert_true(ExploreRunScript.ensure_not_stuck(), "MÃ£o vazia recebe carta de emergÃªncia")
	_runner.assert_eq(ExploreRunScript.door_hand.size(), 1, "EmergÃªncia concede uma carta")
	_runner.assert_true(not ExploreRunScript.ensure_not_stuck(), "EmergÃªncia nÃ£o Ã© repetida na sala")


func _finish_first_room() -> void:
	for enemy_id: int in range(ExploreRunScript.enemy_total):
		ExploreRunScript.begin_battle(enemy_id)
		ExploreRunScript.finish_battle(true)


func _find_card(room_type: int) -> DoorCardScript:
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		if card.room_type == room_type:
			return card
	return null
