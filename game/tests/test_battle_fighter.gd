extends RefCounted

const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const CardScript = preload("res://scripts/rules/card.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_airborne_progress_follows_card_time_and_clears_on_cancel() -> void:
	var attacker: FighterScript = FighterScript.new(10.0)
	var target: FighterScript = FighterScript.new(10.0)
	var card_seconds: float = 0.5
	attacker.play(CardScript.new(5), target, card_seconds, 1.0)
	_runner.assert_eq(attacker.airborne_progress(card_seconds), 0.0, "Carta começa no slot")
	attacker.advance(0.25, target, true, 1.0)
	_runner.assert_eq(attacker.airborne_progress(card_seconds), 0.5, "Meio do tempo, meio do trajeto")
	_runner.assert_eq(target.hp, 10.0, "Consultar o progresso não aplica dano")
	target.play(CardScript.new(5), attacker, card_seconds, 1.0)
	_runner.assert_eq(attacker.airborne_progress(card_seconds), 0.0, "Carta anulada perde o progresso")


func test_winning_incoming_card_expires_and_damages() -> void:
	var active: FighterScript = FighterScript.new(10.0)
	var incoming: FighterScript = FighterScript.new(10.0)
	active.play(CardScript.new(3), incoming, 0.5, 1.0)
	incoming.play(CardScript.new(7), active, 0.5, 1.0)
	_runner.assert_true(active.is_stunned() and not active.can_play(), "Perdedor atordoado")
	_runner.assert_eq(active.airborne_card, null, "Carta perdedora anulada")
	incoming.advance(0.25, active, true, 2.0)
	_runner.assert_eq(active.hp, 10.0, "Carta no ar antes de causar dano")
	incoming.advance(0.25, active, true, 2.0)
	_runner.assert_eq(active.hp, 0.0, "Dano do vencedor multiplicado e HP limitado a zero")
	_runner.assert_eq(incoming.airborne_card, null, "Carta expirada sai do ar")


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


func test_expiration_out_of_reach_does_no_damage() -> void:
	var attacker: FighterScript = FighterScript.new(10.0)
	var target: FighterScript = FighterScript.new(10.0)
	attacker.play(CardScript.new(9), target, 0.5, 1.0)
	attacker.advance(0.5, target, false, 1.0)
	_runner.assert_eq(target.hp, 10.0, "Alvo fora de alcance não toma dano")
	_runner.assert_true(attacker.can_play(), "A carta expira mesmo sem atingir o alvo")
