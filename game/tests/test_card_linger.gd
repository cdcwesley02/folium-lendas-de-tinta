extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const CardLingerScript = preload("res://scripts/rules/card_linger.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_start_activates_and_preserves_cards_until_duration_expires() -> void:
	var linger: CardLinger = CardLingerScript.new()
	var cards: Array[CardScript] = [CardScript.new(3)]
	linger.start(cards, 0.25)
	_runner.assert_true(linger.is_active(), "start deve ativar a permanência")
	_runner.assert_eq(linger.cards().size(), 1, "A carta deve ficar retida")
	linger.tick(0.24)
	_runner.assert_true(linger.is_active(), "A carta deve permanecer antes do fim")
	linger.tick(0.01)
	_runner.assert_true(not linger.is_active(), "A permanência deve terminar ao zerar")
	_runner.assert_eq(linger.cards().size(), 0, "O fim deve limpar as cartas")


func test_cancel_deactivates_and_clears_cards_immediately() -> void:
	var linger: CardLinger = CardLingerScript.new()
	linger.start([CardScript.new(4)], 1.0)
	linger.cancel()
	_runner.assert_true(not linger.is_active(), "cancel deve desativar imediatamente")
	_runner.assert_eq(linger.cards().size(), 0, "cancel deve limpar as cartas")


func test_start_replaces_cards_and_resets_duration() -> void:
	var linger: CardLinger = CardLingerScript.new()
	linger.start([CardScript.new(2)], 0.1)
	linger.tick(0.05)
	linger.start([CardScript.new(8), CardScript.new(9)], 0.2)
	_runner.assert_true(linger.is_active(), "Novo start deve reativar a permanência")
	_runner.assert_eq(linger.cards().size(), 2, "Novo start deve substituir as cartas")
	linger.tick(0.15)
	_runner.assert_true(linger.is_active(), "Novo start deve reiniciar a duração")
	linger.tick(0.05)
	_runner.assert_true(not linger.is_active(), "Nova duração deve terminar ao zerar")


func test_balance_linger_duration_outlasts_strike_animation() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var linger: CardLinger = CardLingerScript.new()
	var duration: float = float(balance.get_value("timing.card_linger_seconds"))
	_runner.assert_eq(duration, 0.6, "PermanÃªncia definida no balance")
	linger.start([CardScript.new(6)], duration)
	linger.tick(0.25)
	_runner.assert_true(linger.is_active(), "Carta continua apÃ³s a animaÃ§Ã£o do golpe")
	linger.tick(0.34)
	_runner.assert_true(linger.is_active(), "Carta permanece antes de 0,6 s")
	linger.tick(0.01)
	_runner.assert_true(not linger.is_active(), "Carta some ao completar 0,6 s")


func test_tick_never_makes_remaining_duration_negative() -> void:
	var linger: CardLinger = CardLingerScript.new()
	linger.start([CardScript.new(1)], 0.1)
	linger.tick(1.0)
	linger.tick(-5.0)
	_runner.assert_true(not linger.is_active(), "Duração expirada deve continuar inativa")
	_runner.assert_eq(linger.cards().size(), 0, "Tick além do fim deve limpar cartas")
