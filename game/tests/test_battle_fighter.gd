extends RefCounted

const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_airborne_progress_follows_card_time_and_clears_on_cancel() -> void:
	var attacker: FighterScript = FighterScript.new(10.0)
	var target: FighterScript = FighterScript.new(10.0)
	var card_seconds: float = 0.5
	attacker.play(CardScript.new(5), target, card_seconds, 1.0)
	_runner.assert_eq(attacker.airborne_progress(), 0.0, "Carta começa no slot")
	attacker.advance(0.25, target, true, 1.0)
	_runner.assert_eq(attacker.airborne_progress(), 0.5, "Meio do tempo, meio do trajeto")
	_runner.assert_eq(target.hp, 10.0, "Consultar o progresso não aplica dano")
	target.play(CardScript.new(5), attacker, card_seconds, 1.0)
	_runner.assert_eq(attacker.airborne_progress(), 0.0, "Carta anulada perde o progresso")


func test_winning_incoming_card_expires_and_damages() -> void:
	var active: FighterScript = FighterScript.new(10.0)
	var incoming: FighterScript = FighterScript.new(10.0)
	active.play(CardScript.new(3), incoming, 0.5, 1.0)
	incoming.play(CardScript.new(7), active, 0.5, 1.0)
	_runner.assert_true(active.is_stunned() and not active.can_play(), "Perdedor atordoado")
	_runner.assert_true(active.airborne_cards.is_empty(), "Carta perdedora anulada")
	incoming.advance(0.25, active, true, 2.0)
	_runner.assert_eq(active.hp, 10.0, "Carta no ar antes de causar dano")
	incoming.advance(0.25, active, true, 2.0)
	_runner.assert_eq(active.hp, 0.0, "Dano do vencedor multiplicado e HP limitado a zero")
	_runner.assert_true(incoming.airborne_cards.is_empty(), "Carta expirada sai do ar")


func test_active_winner_keeps_elapsed_time() -> void:
	var active: FighterScript = FighterScript.new(10.0)
	var incoming: FighterScript = FighterScript.new(10.0)
	active.play(CardScript.new(8), incoming, 0.5, 1.0)
	active.advance(0.25, incoming, false, 1.0)
	incoming.play(CardScript.new(2), active, 0.5, 1.0)
	_runner.assert_true(incoming.is_stunned(), "A carta que entrou perde e atordoa seu dono")
	active.advance(0.25, incoming, true, 1.0)
	_runner.assert_eq(incoming.hp, 2.0, "O choque não reinicia o tempo da carta que já estava no ar")
	incoming.advance(1.0, active, true, 1.0)
	_runner.assert_true(incoming.can_play(), "O jogador volta a agir ao acabar o atordoamento")


func test_tie_cancels_both_cards() -> void:
	var active: FighterScript = FighterScript.new(10.0)
	var incoming: FighterScript = FighterScript.new(10.0)
	active.play(CardScript.new(5), incoming, 0.5, 1.0)
	incoming.play(CardScript.new(5), active, 0.5, 1.0)
	_runner.assert_true(active.can_play() and incoming.can_play(), "Empate anula as duas sem atordoar")


func test_struck_reports_card_and_hit_only_at_arrival() -> void:
	var attacker: FighterScript = FighterScript.new(10.0)
	var target: FighterScript = FighterScript.new(10.0)
	var received_cards: Array[CardScript] = []
	var received_hits: Array[bool] = []
	attacker.struck.connect(func(cards: Array[CardScript], hit: bool) -> void:
		received_cards.append_array(cards)
		received_hits.append(hit)
	)

	var in_reach: CardScript = CardScript.new(3)
	attacker.play(in_reach, target, 0.5, 1.0)
	attacker.advance(0.25, target, true, 1.0)
	_runner.assert_true(received_cards.is_empty(), "A subida ainda não dispara o golpe")
	attacker.advance(0.25, target, true, 1.0)

	var out_of_reach: CardScript = CardScript.new(7)
	attacker.play(out_of_reach, target, 0.5, 1.0)
	attacker.advance(0.5, target, false, 1.0)
	attacker.advance(0.5, target, true, 1.0)

	_runner.assert_eq(received_cards, [in_reach, out_of_reach], "Golpe único para cada carta intacta")
	_runner.assert_eq(received_hits, [true, false], "Golpe indica se o alvo estava em alcance")
	_runner.assert_eq(target.hp, 7.0, "Só a carta em alcance causa dano")


func test_cancelled_cards_do_not_emit_struck() -> void:
	for incoming_number: int in [5, 7]:
		var active: FighterScript = FighterScript.new(10.0)
		var incoming: FighterScript = FighterScript.new(10.0)
		var active_strikes: Array[CardScript] = []
		active.struck.connect(func(cards: Array[CardScript], _hit: bool) -> void:
			active_strikes.append_array(cards)
		)
		active.play(CardScript.new(5), incoming, 0.5, 1.0)
		incoming.play(CardScript.new(incoming_number), active, 0.5, 1.0)
		active.advance(0.5, incoming, true, 1.0)
		_runner.assert_true(active_strikes.is_empty(), "Carta anulada ou quebrada não emite golpe")


func test_combo_uses_sum_in_clash_and_arrives_as_one_strike() -> void:
	var weaker: FighterScript = FighterScript.new(80.0)
	var stronger: FighterScript = FighterScript.new(80.0)
	_play_combo(weaker, stronger, [3, 4, 4])
	_play_combo(stronger, weaker, [2, 4, 9])
	_runner.assert_true(weaker.airborne_cards.is_empty() and weaker.is_stunned(), "Soma 15 quebra soma 11")
	_runner.assert_eq(weaker.airborne_combo, null, "O combo derrotado some inteiro")
	_runner.assert_eq(stronger.airborne_cards.size(), 3, "Vencedor segue com as três cartas")

	var strikes: Array[int] = []
	stronger.struck.connect(func(cards: Array[CardScript], _hit: bool) -> void: strikes.append(cards.size()))
	stronger.advance(0.75, weaker, true, 1.0)
	_runner.assert_eq(stronger.airborne_progress(), 0.75, "Progresso usa duração do combo")
	_runner.assert_eq(weaker.hp, 80.0, "Nenhum dano antes da chegada")
	stronger.advance(0.25, weaker, true, 1.0)
	_runner.assert_eq(weaker.hp, 50.0, "Combo de soma 15 causa 30")
	_runner.assert_eq(strikes, [3], "As três cartas emitem um golpe só")


func test_equal_combos_negate_without_stun() -> void:
	var active: FighterScript = FighterScript.new(80.0)
	var incoming: FighterScript = FighterScript.new(80.0)
	_play_combo(active, incoming, [3, 4, 4])
	_play_combo(incoming, active, [2, 4, 5])
	_runner.assert_true(active.can_play() and incoming.can_play(), "Combos de soma igual se anulam sem atordoar")


func test_single_card_wins_against_lower_combo_and_active_vacuum() -> void:
	for numbers: Array in [[1, 1, 1], [0, 0, 0]]:
		var active: FighterScript = FighterScript.new(80.0)
		var incoming: FighterScript = FighterScript.new(80.0)
		var typed_numbers: Array[int] = []
		typed_numbers.assign(numbers)
		_play_combo(active, incoming, typed_numbers)
		incoming.play(CardScript.new(9), active, 0.5, 1.0)
		_runner.assert_true(active.is_stunned() and active.airborne_cards.is_empty(), "Carta 9 quebra o combo inteiro")
		_runner.assert_eq(incoming.airborne_cards.size(), 1, "Carta numerada segue no ar")


func test_expiration_out_of_reach_does_no_damage() -> void:
	var attacker: FighterScript = FighterScript.new(10.0)
	var target: FighterScript = FighterScript.new(10.0)
	attacker.play(CardScript.new(9), target, 0.5, 1.0)
	attacker.advance(0.5, target, false, 1.0)
	_runner.assert_eq(target.hp, 10.0, "Alvo fora de alcance não toma dano")
	_runner.assert_true(attacker.can_play(), "A carta expira mesmo sem atingir o alvo")


func _play_combo(attacker: FighterScript, target: FighterScript, numbers: Array[int]) -> void:
	var cards: Array[CardScript] = []
	for number: int in numbers:
		cards.append(CardScript.new(number))
	var bands: Dictionary = {"vacuum": [0, 0], "folium": [1, 9], "atramentum": [10, 20]}
	var combo: ComboScript.Result = ComboScript.evaluate(cards, bands, 2.0, 1.5, 18.0)
	attacker.play_combo(cards, combo, target, 1.0, 1.0)
