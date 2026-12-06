extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const ComboExecutionScript = preload("res://scripts/rules/combo_execution.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const LingerScript = preload("res://scripts/rules/card_linger.gd")
const SequenceScript = preload("res://scripts/rules/combo_strike_sequence.gd")
const PlayerScript = preload("res://scripts/battle/player.gd")

const COMBO_SECONDS: float = 1.0
const LINGER_SECONDS: float = 0.6
const STRIKE_SECONDS: float = 0.25
const COMBO_BANDS: Dictionary = {"vacuum": [0, 0], "folium": [1, 9], "atramentum": [10, 20]}

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_queue_blocks_k_during_ascent_arrival_and_linger_then_needs_new_press() -> void:
	var player: PlayerScript = _new_player()
	var attacker: FighterScript = FighterScript.new(80.0)
	var target: FighterScript = FighterScript.new(80.0)
	var linger: LingerScript = LingerScript.new()
	var sequence: SequenceScript = SequenceScript.new()
	sequence.configure(LINGER_SECONDS / float(ComboScript.CARD_COUNT))
	var strikes: Array[int] = []
	attacker.struck.connect(func(cards: Array[CardScript], _hit: bool, _damage_type: int) -> void:
		linger.start(cards, LINGER_SECONDS)
		if cards.size() == ComboScript.CARD_COUNT:
			strikes.append(cards.size())
			sequence.start(cards)
			sequence.advance(0.0)
	)

	_store_three(player)
	var first_cards: Array[CardScript] = player.store_or_play(true)
	var first_combo: ComboScript.Result = _combo_for(first_cards)
	attacker.play_combo(first_cards, first_combo, target, COMBO_SECONDS, 1.0)
	_runner.assert_true(_is_active(attacker, linger, null, sequence.is_running()), "Combo ocupa a fila desde o lançamento")
	_store_three(player)
	var ascent_k: Array[CardScript] = player.process_actions(0.0, attacker.can_play(), true, false, false, false)
	_runner.assert_true(ascent_k.is_empty(), "K na subida não lança combo")
	_runner.assert_true(player.card_slots.is_full(), "K na subida mantém as três cartas guardadas")

	attacker.advance(COMBO_SECONDS - 0.01, target, true, 1.0)
	_runner.assert_eq(target.hp, 80.0, "Subida não começa golpe nem causa dano")
	var arrival_k: Array[CardScript] = player.process_actions(0.0, attacker.can_play(), true, false, false, false)
	_runner.assert_true(arrival_k.is_empty(), "K no quadro da chegada não gasta o combo guardado")
	attacker.advance(0.02, target, true, 1.0)
	var first_damage: float = first_combo.damage
	_runner.assert_eq(target.hp, 80.0 - first_damage, "Dano do combo atual ocorre uma vez na chegada")
	_runner.assert_eq(strikes, [ComboScript.CARD_COUNT], "Chegada emite um golpe de combo")
	_runner.assert_true(linger.is_active(), "Permanência começa na chegada")
	_runner.assert_true(_is_active(attacker, linger, first_combo, sequence.is_running()), "Combo mantém a fila ocupada no quadro da chegada")
	var arrival_frame_k: Array[CardScript] = player.process_actions(0.0, attacker.can_play(), true, false, false, false)
	_runner.assert_true(arrival_frame_k.is_empty(), "K no instante da chegada não lança o próximo combo")
	_runner.assert_true(player.card_slots.is_full(), "As três cartas continuam nos slots")
	var during_linger_k: Array[CardScript] = player.process_actions(0.1, attacker.can_play(), true, false, false, false)
	_runner.assert_true(during_linger_k.is_empty(), "K durante a permanência não corta o combo atual")
	_runner.assert_true(linger.is_active(), "Cartas paradas permanecem durante a execução")
	_runner.assert_eq(strikes, [ComboScript.CARD_COUNT], "K repetido não dispara um golpe adicional")
	_runner.assert_eq(target.hp, 80.0 - first_damage, "K repetido não muda o dano já aplicado")
	_runner.assert_true(_is_active(attacker, linger, first_combo, sequence.is_running()), "Tween ou permanência mantém o bloqueio")
	sequence.advance(0.1)
	linger.tick(0.1)
	sequence.advance(0.49)
	linger.tick(0.49)
	_runner.assert_true(_is_active(attacker, linger, first_combo, sequence.is_running()), "A permanência ainda bloqueia após a animação")
	sequence.advance(0.02)
	linger.tick(0.02)
	_runner.assert_true(not _is_active(attacker, linger, first_combo, sequence.is_running()), "Fila libera quando permanência e Tween terminam")
	_runner.assert_true(player.card_slots.is_full(), "K bloqueados não ficam pendentes nem consomem slots")
	var released_k: Array[CardScript] = player.process_actions(0.0, attacker.can_play(), true, false, false, true)
	_runner.assert_eq(released_k.size(), ComboScript.CARD_COUNT, "Um novo K após o fim lança as três cartas juntas")
	var second_combo: ComboScript.Result = _combo_for(released_k)
	attacker.play_combo(released_k, second_combo, target, COMBO_SECONDS, 1.0)
	attacker.advance(COMBO_SECONDS + 0.01, target, true, 1.0)
	_runner.assert_eq(target.hp, 80.0 - first_damage - second_combo.damage, "Sequência sem K pendente conserva o dano total")
	_runner.assert_eq(strikes.size(), 2, "Cada combo completo causa exatamente um golpe")
	player.free()


func test_busy_k_does_not_mark_reserved_cards_used() -> void:
	var player: PlayerScript = _new_player()
	_store_three(player)
	player.store_or_play(true)
	_store_three(player)
	var blocked: Array[CardScript] = player.store_or_play(true, false)
	_runner.assert_true(blocked.is_empty(), "Combo ocupado não devolve cartas para lançar")
	_runner.assert_true(player.card_slots.is_full(), "Slots ficam cheios após K bloqueado")
	player.deck.restore_all()
	_runner.assert_eq(player.deck.size(), 6, "Cartas reservadas continuam fora das usadas pelo deck")
	player.free()


func test_combo_queue_unlocks_on_clash_interruptions_and_battle_end() -> void:
	for case_name: String in ["broken", "tie"]:
		var attacker: FighterScript = FighterScript.new(80.0)
		var opponent: FighterScript = FighterScript.new(80.0)
		var low: Array[CardScript] = _cards([1, 1, 1])
		var opponent_numbers: Array = [9, 9, 9] if case_name == "broken" else [1, 1, 1]
		var opponent_cards: Array[CardScript] = _cards(opponent_numbers)
		attacker.play_combo(low, _combo_for(low), opponent, COMBO_SECONDS, 1.0)
		opponent.play_combo(opponent_cards, _combo_for(opponent_cards), attacker, COMBO_SECONDS, 1.0)
		_runner.assert_true(not _is_active(attacker, LingerScript.new(), null, false), "%s libera fila ao cancelar o combo" % case_name)
		var player: PlayerScript = _new_player()
		_store_three(player)
		if attacker.is_stunned():
			attacker.stun.tick(2.0)
		var next_combo: Array[CardScript] = player.store_or_play(attacker.can_play(), not _is_active(attacker, LingerScript.new(), null, false))
		_runner.assert_eq(next_combo.size(), ComboScript.CARD_COUNT, "Novo K pode lançar após %s" % case_name)
		player.free()

	var ending: bool = ComboExecutionScript.is_active(true, true, true, false)
	_runner.assert_true(not ending, "Vitória, derrota e fim da batalha liberam a fila")


func test_miss_waits_for_execution_end_then_unlocks_and_single_card_is_unchanged() -> void:
	var player: PlayerScript = _new_player()
	var attacker: FighterScript = FighterScript.new(80.0)
	var target: FighterScript = FighterScript.new(80.0)
	var linger: LingerScript = LingerScript.new()
	var combo_cards: Array[CardScript] = _cards([1, 2, 3])
	attacker.struck.connect(func(cards: Array[CardScript], _hit: bool, _damage_type: int) -> void:
		linger.start(cards, LINGER_SECONDS)
	)
	attacker.play_combo(combo_cards, _combo_for(combo_cards), target, COMBO_SECONDS, 1.0)
	attacker.advance(COMBO_SECONDS + 0.01, target, false, 1.0)
	_runner.assert_eq(target.hp, 80.0, "Combo fora de alcance não causa dano")
	_runner.assert_true(_is_active(attacker, linger, _combo_for(combo_cards), true), "Permanência do golpe fora de alcance conclui normalmente")
	linger.tick(LINGER_SECONDS + 0.01)
	_runner.assert_true(not _is_active(attacker, linger, null, false), "Fim da execução fora de alcance libera fila")

	_store_three(player)
	var queue_cards: Array[CardScript] = [player.card_slots.peek(0), player.card_slots.peek(1), player.card_slots.peek(2)]
	var top_before: CardScript = player.deck.top()
	var single: Array[CardScript] = player.process_actions(0.0, true, false, false, true, false)
	_runner.assert_eq(single, [top_before], "Carta única J não é bloqueada pela trava de combos")
	_runner.assert_eq(
		[player.card_slots.peek(0), player.card_slots.peek(1), player.card_slots.peek(2)],
		queue_cards,
		"J não consome nem dispara o combo dos slots"
	)
	player.free()


func test_execution_release_requires_each_live_state_to_finish() -> void:
	_runner.assert_true(ComboExecutionScript.is_active(true, false, false), "Combo no ar bloqueia")
	_runner.assert_true(ComboExecutionScript.is_active(false, true, false), "Permanência bloqueia")
	_runner.assert_true(ComboExecutionScript.is_active(false, false, true), "Animação de golpe bloqueia")
	_runner.assert_true(not ComboExecutionScript.is_active(false, false, false), "Sem estados ativos a fila libera imediatamente")


func _new_player() -> PlayerScript:
	var player: PlayerScript = PlayerScript.new()
	var cards: Array[CardScript] = []
	for number: int in range(1, 10):
		cards.append(CardScript.new(number))
	player.deck = DeckScript.new(cards, 0, 1)
	return player


func _store_three(player: PlayerScript) -> void:
	for _index: int in range(ComboScript.CARD_COUNT):
		player.store_or_play(false)


func _cards(numbers: Array) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for number: Variant in numbers:
		cards.append(CardScript.new(int(number)))
	return cards


func _combo_for(cards: Array[CardScript]) -> ComboScript.Result:
	return ComboScript.evaluate(cards, COMBO_BANDS, 2.0, 1.5, 18.0)


func _is_active(
	attacker: FighterScript, linger: LingerScript, linger_combo: ComboScript.Result,
	strike_active: bool, battle_active: bool = true
) -> bool:
	return ComboExecutionScript.is_active(
		attacker.airborne_combo != null,
		linger_combo != null and linger.is_active(),
		strike_active,
		battle_active
	)
