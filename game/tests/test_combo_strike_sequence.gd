extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const SequenceScript = preload("res://scripts/rules/combo_strike_sequence.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_three_strikes_start_in_card_order_and_finish_at_linger_duration() -> void:
	var cards: Array[CardScript] = [CardScript.new(7), CardScript.new(2), CardScript.new(9)]
	var sequence: SequenceScript = SequenceScript.new()
	sequence.configure(0.6 / 3.0)
	_runner.assert_true(sequence.start(cards), "Três cartas iniciam a sequência")
	_runner.assert_true(sequence.is_running(), "Sequência fica ativa antes do primeiro evento")
	_runner.assert_eq(sequence.current_index(), 0, "O primeiro golpe atual é o índice zero")
	var events: Array[Dictionary] = sequence.advance(0.0)
	_runner.assert_eq(events.size(), 1, "Chegada emite o primeiro golpe imediatamente")
	_runner.assert_eq(events[0]["index"], 0, "Primeiro evento tem índice zero")
	_runner.assert_eq(events[0]["card"], cards[0], "Golpe zero usa a primeira carta")
	_runner.assert_eq(sequence.advance(0.199).size(), 0, "Golpe zero dura antes do limite de 0,2 s")
	var second: Array[Dictionary] = sequence.advance(0.001)
	_runner.assert_eq(second.size(), 1, "Segundo golpe começa ao completar 0,2 s")
	_runner.assert_eq(second[0]["index"], 1, "Segundo evento tem índice um")
	_runner.assert_eq(second[0]["card"], cards[1], "Golpe um usa a segunda carta")
	var third: Array[Dictionary] = sequence.advance(0.2)
	_runner.assert_eq(third.size(), 1, "Terceiro golpe começa ao completar 0,4 s")
	_runner.assert_eq(third[0]["index"], 2, "Terceiro evento tem índice dois")
	_runner.assert_eq(third[0]["card"], cards[2], "Golpe dois usa a terceira carta")
	var finished: Array[Dictionary] = sequence.advance(0.2)
	_runner.assert_eq(finished, [{"type": "finished"}], "Sequência termina exatamente em 0,6 s")
	_runner.assert_true(not sequence.is_running(), "Fim limpa o estado ativo")
	_runner.assert_eq(sequence.current_index(), 2, "Índice final permanece no terceiro golpe")


func test_cancel_stops_future_strikes_and_new_sequence_can_start() -> void:
	var first_cards: Array[CardScript] = [CardScript.new(1), CardScript.new(2), CardScript.new(3)]
	var second_cards: Array[CardScript] = [CardScript.new(8), CardScript.new(5), CardScript.new(4)]
	var sequence: SequenceScript = SequenceScript.new()
	sequence.configure(0.2)
	sequence.start(first_cards)
	sequence.advance(0.0)
	sequence.advance(0.2)
	_runner.assert_eq(sequence.current_index(), 1, "Segundo golpe está ativo antes do cancelamento")
	sequence.cancel()
	_runner.assert_true(not sequence.is_running(), "Cancelamento interrompe imediatamente")
	_runner.assert_eq(sequence.advance(1.0).size(), 0, "Cancelamento não deixa golpes pendentes")
	_runner.assert_true(sequence.start(second_cards), "Fila aceita uma nova sequência após cancelamento")
	var started: Array[Dictionary] = sequence.advance(0.0)
	_runner.assert_eq(started[0]["card"], second_cards[0], "Nova sequência começa pela primeira carta nova")


func test_invalid_card_count_and_duration_do_not_start() -> void:
	var sequence: SequenceScript = SequenceScript.new()
	_runner.assert_true(not sequence.start([CardScript.new(1)]), "Carta única não inicia sequência tripla")
	sequence.configure(0.0)
	_runner.assert_true(not sequence.start([CardScript.new(1), CardScript.new(2), CardScript.new(3)]), "Duração zero não inicia sequência")
	_runner.assert_true(not sequence.is_running(), "Entradas inválidas deixam a fila inativa")
