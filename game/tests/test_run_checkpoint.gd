extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const RunCheckpointScript = preload("res://scripts/rules/run_checkpoint.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_restore_reverts_profile_map_and_hand_but_keeps_dp_and_collection() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.xp = 120
	profile.level = 2
	profile.hp_upgrades = 1
	profile.ink_wallet = 50
	profile.domo_points = 30
	var map: ChapterMapScript = ChapterMapScript.new()
	var hand: DoorHandScript = DoorHandScript.new(balance)
	hand.cards()[0].origin_id = "initial"
	var state: Dictionary = {"player_hp": 70.0, "run_xp": 5, "run_ink": 4, "run_dp": 2, "run_cards": [], "route_history": []}
	var snapshot: Dictionary = RunCheckpointScript.capture("Origem", 1, map, hand, profile, state)
	profile.xp = 300
	profile.level = 4
	profile.hp_upgrades = 3
	profile.ink_wallet = 12
	profile.domo_points = 90
	profile.add_card(4)
	map.set_room_content(1, {"cleared": true})
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.TREASURE))
	state["player_hp"] = 8.0
	state["run_xp"] = 99
	RunCheckpointScript.restore(snapshot, map, hand, profile, state)
	_runner.assert_eq(profile.xp, 120, "XP volta ao checkpoint")
	_runner.assert_eq(profile.level, 2, "Nivel volta junto")
	_runner.assert_eq(profile.hp_upgrades, 1, "Melhoria volta junto")
	_runner.assert_eq(profile.ink_wallet, 50, "Carteira volta ao checkpoint")
	_runner.assert_eq(profile.domo_points, 90, "DP permanente nao volta")
	_runner.assert_eq(profile.collection.size(), 26, "Colecao permanente nao volta")
	_runner.assert_eq(map.room_data(1)["cleared"], false, "Sala posterior ao checkpoint volta")
	_runner.assert_eq(hand.size(), 1, "Mao volta ao checkpoint")
	_runner.assert_eq(state["player_hp"], 70.0, "Vida volta ao checkpoint")
	_runner.assert_eq(state["run_xp"], 5, "Contador temporario volta")


func test_chest_card_rollback_distinguishes_held_undone_and_preserved_doors() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	var card_record: Dictionary = {"origin_id": "room:2:chest", "room_type": 0, "spent_room": 2}
	var checkpoint_hand: Array[Dictionary] = [{"room_type": 0, "origin_id": "room:2:chest"}]
	var current_record: Array[Dictionary] = [card_record]
	var undone: Dictionary = RunCheckpointScript.merge_chest_cards([], current_record, [], [], map)
	_runner.assert_eq(undone["return_cards"].size(), 1, "Carta gasta numa porta desfeita volta")
	map.reveal(2, DoorCardScript.RoomType.BATTLE)
	var preserved: Dictionary = RunCheckpointScript.merge_chest_cards([], current_record, checkpoint_hand, [], map)
	_runner.assert_true(preserved["return_cards"].is_empty(), "Carta gasta numa porta preservada nao volta")
	_runner.assert_eq(preserved["remove_origins"], ["room:2:chest"], "Carta do checkpoint consumida na porta preservada sai da mao")
	var held: Dictionary = RunCheckpointScript.merge_chest_cards([], [{"origin_id": "room:3:chest", "room_type": 2, "spent_room": -1}], [], [{"origin_id": "room:3:chest"}], map)
	_runner.assert_eq(held["return_cards"].size(), 1, "Carta do baú ainda na mão fica")
	var returned_to_checkpoint_hand: Dictionary = RunCheckpointScript.merge_chest_cards(
		[{"origin_id": "room:2:chest", "room_type": 0, "spent_room": -1}],
		[{"origin_id": "room:2:chest", "room_type": 0, "spent_room": 6}],
		[{"room_type": 0, "origin_id": "room:2:chest"}], [], map
	)
	_runner.assert_true(returned_to_checkpoint_hand["return_cards"].is_empty(), "Mão do checkpoint já repõe a carta")
	_runner.assert_eq(returned_to_checkpoint_hand["records"][0]["spent_room"], -1, "Reposição pela mão limpa spent_room")
