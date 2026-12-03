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


func test_scheduled_combo_uses_singles_before_ten_seconds_then_three_cards() -> void:
	var cards: Array[CardScript] = _make_cards([1, 2, 3, 4, 5, 6])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 0.0, 0.0, 1.5, 0.0, 10.0)
	var stun: StunScript = StunScript.new()

	_runner.assert_true(ai.ready_to_play(9.9, deck, true, stun), "Antes de 10 segundos o inimigo está pronto")
	_runner.assert_eq(ai.take_play(deck), [cards[0]], "Antes do intervalo joga uma carta")
	_runner.assert_true(ai.ready_to_play(0.1, deck, true, stun), "Ao completar 10 segundos joga no primeiro momento pronto")
	_runner.assert_eq(ai.take_play(deck), cards.slice(1, 4), "Combo programado consome as três cartas do topo")


func test_scheduled_combo_waits_for_ready_state_after_interval() -> void:
	var cards: Array[CardScript] = _make_cards([1, 2, 3, 4, 5, 6])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 0.0, 0.0, 1.5, 0.0, 10.0)
	var stun: StunScript = StunScript.new()
	_runner.assert_true(not ai.ready_to_play(10.0, deck, false, stun), "Combo vencido espera o inimigo poder jogar")
	_runner.assert_true(ai.ready_to_play(0.0, deck, true, stun), "Combo sai quando a ação fica pronta")
	_runner.assert_eq(ai.take_play(deck), cards.slice(0, 3), "Primeira jogada pronta usa o combo")


func test_scheduled_combo_timer_freezes_during_stun_and_reload() -> void:
	var cards: Array[CardScript] = _make_cards([1, 2, 3, 4, 5, 6])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 0.0, 0.0, 2.0, 0.0, 10.0)
	var stun: StunScript = StunScript.new()
	for index: int in range(6):
		deck.use_top()
	ai.ready_to_play(5.0, deck, true, stun)
	_runner.assert_eq(ai._timing._combo_elapsed, 0.0, "Recarga não conta para o combo programado")
	stun.apply(1.0)
	_runner.assert_true(not ai.ready_to_play(5.0, deck, true, stun), "Atordoamento impede a jogada")
	_runner.assert_eq(ai._timing._combo_elapsed, 0.0, "Atordoamento não conta para o combo programado")
	stun.tick(1.0)
	var ready: bool = ai.ready_to_play(9.9, deck, true, stun)
	_runner.assert_true(ready, "Depois de 9,9 segundos ativos está pronto para jogada simples")
	_runner.assert_eq(ai.take_play(deck).size(), 1, "Tempo parado não adianta o combo")
	_runner.assert_true(ai.ready_to_play(0.1, deck, true, stun), "10 segundos ativos completam o intervalo")
	_runner.assert_eq(ai.take_play(deck).size(), 3, "Após 10 segundos ativos o combo usa três cartas")


func test_scheduled_combo_stays_pending_until_three_cards_are_available() -> void:
	var cards: Array[CardScript] = _make_cards([1, 2, 3, 4, 5, 6])
	var deck: DeckScript = DeckScript.new(cards, 2, 5)
	for index: int in range(4):
		deck.use_top()
	_runner.assert_eq(deck.size(), 2, "Setup deixa duas cartas antes do combo programado")
	var ai: EnemyAIScript = EnemyAIScript.new(_seeded_rng(), 0.0, 0.0, 2.0, 0.0, 10.0)
	var stun: StunScript = StunScript.new()

	_runner.assert_true(ai.ready_to_play(10.0, deck, true, stun), "Intervalo vencido libera a jogada")
	_runner.assert_eq(ai.take_play(deck).size(), 1, "Duas cartas disponíveis produzem jogada simples")
	_runner.assert_true(ai._timing._combo_due, "Combo segue pendente após a jogada simples")
	_runner.assert_eq(ai._timing._combo_elapsed, 10.0, "Temporizador não reinicia antes do combo")
	_runner.assert_true(ai.ready_to_play(0.0, deck, true, stun), "A última carta também pode ser jogada")
	_runner.assert_eq(ai.take_play(deck).size(), 1, "Uma carta disponível produz jogada simples")
	_runner.assert_true(ai._timing._combo_due, "Combo continua pendente ao esvaziar o deck")

	_runner.assert_true(not ai.ready_to_play(0.5, deck, true, stun), "Inimigo começa recarga sem cartas")
	_runner.assert_true(not ai.ready_to_play(1.5, deck, true, stun), "Inimigo conclui a recarga sem jogar no mesmo passo")
	_runner.assert_true(ai.ready_to_play(0.0, deck, true, stun), "Combo fica disponível após a recarga")
	_runner.assert_eq(ai.take_play(deck).size(), 3, "Combo pendente usa três cartas após a recarga")
	_runner.assert_true(not ai._timing._combo_due, "Lançar o combo consome o agendamento")
	_runner.assert_eq(ai._timing._combo_elapsed, 0.0, "Intervalo reinicia ao lançar o combo")


func _seeded_rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	return rng


func _make_cards(numbers: Array[int]) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for number: int in numbers:
		cards.append(CardScript.new(number))
	return cards
