extends RefCounted

const LootScript = preload("res://scripts/rules/loot.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
var _runner: SceneTree

func _init(runner: SceneTree) -> void:
	_runner = runner

func test_box_drops_dp_and_independent_optional_cards_reproducibly() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	var hand: DoorHandScript = DoorHandScript.new(balance)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3201
	var no_cards_balance: BalanceScript = BalanceScript.new()
	no_cards_balance._data["box"]["door_card_chance"] = 0.0
	no_cards_balance._data["box"]["combat_card_chance"] = 0.0
	var no_cards_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	no_cards_rng.seed = 3201
	var no_cards_profile: ProfileScript = ProfileScript.new_default(no_cards_balance)
	var no_cards_hand: DoorHandScript = DoorHandScript.new(no_cards_balance)
	var no_cards: Dictionary = LootScript.open_box(no_cards_rng, no_cards_balance, no_cards_profile, no_cards_hand)
	_runner.assert_true(int(no_cards["dp"]) >= 5 and int(no_cards["dp"]) <= 10, "Caixa sempre da de 5 a 10 DP")
	_runner.assert_eq(no_cards_hand.size(), 1, "Chance zero nao da carta de porta")
	_runner.assert_eq(no_cards["combat_number"], -1, "Chance zero nao da carta de combate")
	_runner.assert_eq(no_cards_profile.collection.size(), 25, "Sem carta nao altera colecao")

	var door_only_balance: BalanceScript = BalanceScript.new()
	door_only_balance._data["box"]["door_card_chance"] = 1.0
	door_only_balance._data["box"]["combat_card_chance"] = 0.0
	var door_only_profile: ProfileScript = ProfileScript.new_default(door_only_balance)
	var door_only_hand: DoorHandScript = DoorHandScript.new(door_only_balance)
	var door_only: Dictionary = LootScript.open_box(rng, door_only_balance, door_only_profile, door_only_hand)
	_runner.assert_eq(door_only_hand.size(), 2, "Chance um sempre adiciona carta de porta")
	_runner.assert_eq(door_only["combat_number"], -1, "Sorteio da carta de combate e independente")
	var replay_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	replay_rng.seed = 3201
	var replay_profile: ProfileScript = ProfileScript.new_default(door_only_balance)
	var replay_hand: DoorHandScript = DoorHandScript.new(door_only_balance)
	var replay: Dictionary = LootScript.open_box(replay_rng, door_only_balance, replay_profile, replay_hand)
	_runner.assert_eq(replay["dp"], door_only["dp"], "DP da caixa e reproduzivel")
	_runner.assert_eq(replay["door_card"].room_type, door_only["door_card"].room_type, "Carta de porta e reproduzivel")

	var combat_only_balance: BalanceScript = BalanceScript.new()
	combat_only_balance._data["box"]["door_card_chance"] = 0.0
	combat_only_balance._data["box"]["combat_card_chance"] = 1.0
	combat_only_balance._data["box"]["combat_card_min"] = 4
	combat_only_balance._data["box"]["combat_card_max"] = 4
	var combat_only_profile: ProfileScript = ProfileScript.new_default(combat_only_balance)
	var combat_only_hand: DoorHandScript = DoorHandScript.new(combat_only_balance)
	var combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	combat_rng.seed = 3201
	var combat_only: Dictionary = LootScript.open_box(combat_rng, combat_only_balance, combat_only_profile, combat_only_hand)
	_runner.assert_eq(combat_only_hand.size(), 1, "Chance zero mantem mao de portas")
	_runner.assert_eq(combat_only["combat_number"], 4, "Caixa usa faixa configurada da carta de combate")
	_runner.assert_eq(combat_only_profile.collection.size(), 26, "Carta de combate entra na colecao")
	var combat_replay_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	combat_replay_rng.seed = 3201
	var combat_replay_profile: ProfileScript = ProfileScript.new_default(combat_only_balance)
	var combat_replay_hand: DoorHandScript = DoorHandScript.new(combat_only_balance)
	var combat_replay: Dictionary = LootScript.open_box(combat_replay_rng, combat_only_balance, combat_replay_profile, combat_replay_hand)
	_runner.assert_eq(combat_replay["combat_number"], combat_only["combat_number"], "Carta de combate e reproduzivel")

func test_chest_color_effects_and_seeded_color_roll() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 991
	var color_a: int = LootScript.roll_chest_color(rng, balance)
	var other_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	other_rng.seed = 991
	_runner.assert_eq(color_a, LootScript.roll_chest_color(other_rng, balance), "Cor do bau e reproduzivel")
	var red: Dictionary = LootScript.open_chest(rng, balance, profile, 80.0, 80.0, LootScript.ChestColor.RED)
	_runner.assert_true(int(red["dp"]) >= 50 and int(red["dp"]) <= 100, "Bau vermelho da 50 a 100 DP")
	var green: Dictionary = LootScript.open_chest(rng, balance, profile, 75.0, 80.0, LootScript.ChestColor.GREEN)
	_runner.assert_eq(green["healing"], 5.0, "Bau verde limita a cura ao maximo")
	var full_green: Dictionary = LootScript.open_chest(rng, balance, profile, 80.0, 80.0, LootScript.ChestColor.GREEN)
	_runner.assert_eq(full_green["healing"], 0.0, "Bau verde nao ultrapassa vida maxima")
	var green_room: Dictionary = LootScript.open_chest(rng, balance, profile, 40.0, 100.0, LootScript.ChestColor.GREEN)
	_runner.assert_eq(green_room["healing"], 30.0, "Bau verde cura 30 quando ha espaco")
	var count_before: int = profile.collection.size()
	balance._data["chest"]["combat_card_min"] = 2
	balance._data["chest"]["combat_card_max"] = 2
	var yellow: Dictionary = LootScript.open_chest(rng, balance, profile, 80.0, 80.0, LootScript.ChestColor.YELLOW)
	_runner.assert_eq(yellow["combat_number"], 2, "Bau amarelo usa faixa configurada da carta")
	_runner.assert_eq(profile.collection.size(), count_before + 1, "Bau amarelo adiciona carta a colecao")

func test_box_door_card_drop_can_include_shop() -> void:
	var balance: BalanceScript = BalanceScript.new()
	balance._data["box"]["door_card_chance"] = 1.0
	balance._data["box"]["combat_card_chance"] = 0.0
	var profile: ProfileScript = ProfileScript.new_default(balance)
	var hand: DoorHandScript = DoorHandScript.new(balance)
	var seen: Dictionary = {}
	for seed: int in range(128):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed
		var result: Dictionary = LootScript.open_box(rng, balance, profile, hand)
		seen[result["door_card"].room_type] = true
	_runner.assert_eq(seen.size(), 4, "Caixas podem sortear todos os quatro tipos de porta")
