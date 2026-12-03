extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const CardSlotsScript = preload("res://scripts/rules/card_slots.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_slots_take_only_numbered_attack_cards() -> void:
	var slots: CardSlotsScript = CardSlotsScript.new()
	_runner.assert_true(not slots.store(null), "Posição vazia não é guardada")
	_runner.assert_true(not slots.store(CardScript.new(3, CardScript.Type.ITEM)), "Item não é guardado")
	_runner.assert_true(not slots.store(CardScript.new(3, CardScript.Type.MAGIC)), "Magia não é guardada")
	var zero: CardScript = CardScript.new(0)
	_runner.assert_true(slots.store(zero), "Zero de ataque é guardado")
	_runner.assert_eq(slots.peek(0), zero, "A carta conserva a identidade")
	_runner.assert_eq(slots.peek(1), null, "Slot seguinte vazio")


func test_full_slots_return_cards_in_order_then_clear() -> void:
	var slots: CardSlotsScript = CardSlotsScript.new()
	var cards: Array[CardScript] = [CardScript.new(7), CardScript.new(4), CardScript.new(1)]
	for card: CardScript in cards:
		_runner.assert_true(slots.store(card), "Guarda enquanto há espaço")
	_runner.assert_true(slots.is_full(), "Três cartas enchem os slots")
	_runner.assert_true(not slots.store(CardScript.new(2)), "Slot cheio recusa outra carta")
	var stored: Array[CardScript] = slots.take_all()
	_runner.assert_eq(stored, cards, "Combo recebe as cartas guardadas na ordem")
	_runner.assert_true(not slots.is_full(), "Esvaziar libera os slots")
	_runner.assert_eq(slots.peek(0), null, "Slots ficam vazios")
	slots.store(CardScript.new(9))
	_runner.assert_eq(stored, cards, "Guardar de novo não altera o combo já retirado")
