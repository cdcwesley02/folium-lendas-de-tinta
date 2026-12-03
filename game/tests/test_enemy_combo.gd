extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")
const EnemyScript = preload("res://scripts/battle/enemy.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_guaranteed_combo_uses_three_top_cards() -> void:
	var cards: Array[CardScript] = _make_cards([4, 1, 6, 2])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 1.0, 2.0, 1.5, 1.0)

	_runner.assert_eq(ai.take_play(deck), cards.slice(0, 3), "Chance 1 joga as três cartas do topo")
	_runner.assert_eq(deck.size(), 1, "Combo consome três cartas")
	_runner.assert_eq(deck.top(), cards[3], "Quarta carta vira o topo")
	deck.use_top()
	deck.reload()
	_runner.assert_eq(deck.size(), 4, "Cartas do combo entram na recarga como usadas")
	_runner.assert_eq(deck.top(), cards[0], "As usadas retornam pela ordem de consumo")


func test_zero_chance_uses_single_card() -> void:
	var cards: Array[CardScript] = _make_cards([4, 1, 6])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 1.0, 2.0, 1.5, 0.0)
	_runner.assert_eq(ai.take_play(deck), [cards[0]], "Chance zero joga apenas o topo")
	_runner.assert_eq(deck.size(), 2, "Jogada simples consome uma carta")


func test_short_deck_uses_single_card_without_rolling() -> void:
	var cards: Array[CardScript] = _make_cards([4, 1])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var rng: RandomNumberGenerator = _seeded_rng()
	var ai: EnemyAIScript = EnemyAIScript.new(rng, 1.0, 2.0, 1.5, 1.0)
	var state_before: int = rng.state
	_runner.assert_eq(ai.take_play(deck), [cards[0]], "Duas cartas permitem apenas jogada simples")
	_runner.assert_eq(rng.state, state_before, "Deck sem três cartas dispensa sorteio")


func test_probability_uses_injected_random_generator() -> void:
	var rng: RandomNumberGenerator = _seeded_rng()
	var expected_rng: RandomNumberGenerator = _seeded_rng()
	var chance: float = 0.25
	var ai: EnemyAIScript = EnemyAIScript.new(rng, 1.0, 2.0, 1.5, chance)
	expected_rng.randf_range(1.0, 2.0)
	var cards: Array[CardScript] = _make_cards([4, 1, 6])
	for index: int in range(12):
		var deck: DeckScript = DeckScript.new(cards, 2, 5)
		var expected_count: int = 3 if expected_rng.randf() < chance else 1
		_runner.assert_eq(ai.take_play(deck).size(), expected_count, "Usa a sequência do RNG injetado")


func test_enemy_step_returns_no_cards_until_pause_ends() -> void:
	var enemy: EnemyScript = EnemyScript.new()
	var cards: Array[CardScript] = _make_cards([4, 1, 6])
	enemy.deck = DeckScript.new(cards, 2, 5)
	enemy.ai = EnemyAIScript.new(_seeded_rng(), 1.0, 1.0, 1.5, 1.0)
	var stun: StunScript = StunScript.new()

	var waiting: Array[CardScript] = enemy.step(0.5, Vector2.ZERO, stun, true)
	_runner.assert_true(waiting.is_empty(), "Inimigo espera antes de tirar cartas")
	_runner.assert_eq(enemy.deck.size(), 3, "Espera preserva o deck")
	var played: Array[CardScript] = enemy.step(0.5, Vector2.ZERO, stun, true)
	_runner.assert_eq(played, cards, "Fim da pausa lança o combo")
	_runner.assert_true(enemy.deck.is_empty_slot(), "Combo consome as três cartas")
	enemy.free()


func _seeded_rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	return rng


func _make_cards(numbers: Array[int]) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for number: int in numbers:
		cards.append(CardScript.new(number))
	return cards
