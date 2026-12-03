extends RefCounted

const BattleDecksScript = preload("res://scripts/rules/battle_decks.gd")
const CardScript = preload("res://scripts/rules/card.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_starting_deck_expands_card_counts() -> void:
	var cards: Array[CardScript] = BattleDecksScript.starting(["a1", "a2", "c"], [{"id": "a1", "number": 0}, {"id": "a2", "number": 0}, {"id": "b", "number": 1}, {"id": "c", "number": 7}])
	var numbers: Array[int] = []
	for card: CardScript in cards:
		numbers.append(card.number)
	_runner.assert_eq(numbers, [0, 0, 7], "Deck inicial respeita a contagem de cada número")


func test_enemy_deck_uses_configured_ranges() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	for index: int in range(20):
		var cards: Array[CardScript] = BattleDecksScript.common_enemy(rng, 6, 10, 0, 6)
		_runner.assert_true(cards.size() >= 6 and cards.size() <= 10, "Tamanho do deck inimigo")
		for card: CardScript in cards:
			_runner.assert_true(card.number >= 0 and card.number <= 6, "Número da carta inimiga")


func test_equal_bounds_generate_fixed_deck() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var cards: Array[CardScript] = BattleDecksScript.common_enemy(rng, 2, 2, 4, 4)
	_runner.assert_eq(cards.size(), 2, "Tamanho fixo")
	for card: CardScript in cards:
		_runner.assert_eq(card.number, 4, "Número fixo")
