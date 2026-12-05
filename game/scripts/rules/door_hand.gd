class_name DoorHand
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")

var _cards: Array[DoorCardScript] = []


func _init(balance: BalanceScript = null) -> void:
	var source: BalanceScript = balance if balance != null else BalanceScript.new()
	var starting_card: DoorCardScript = DoorCardScript.from_name(str(source.get_value("run.start_door_card")))
	assert(starting_card != null, "run.start_door_card deve identificar uma carta de porta válida.")
	_cards.append(starting_card)


func cards() -> Array[DoorCardScript]:
	return _cards.duplicate()


func count(room_type: int) -> int:
	var total: int = 0
	for card: DoorCardScript in _cards:
		if card.room_type == room_type:
			total += 1
	return total


func first_of(room_type: int) -> DoorCardScript:
	for card: DoorCardScript in _cards:
		if card.room_type == room_type:
			return card
	return null


func size() -> int:
	return _cards.size()


func is_empty() -> bool:
	return _cards.is_empty()


func contains(card: DoorCardScript) -> bool:
	return card != null and _cards.has(card)


func add(card: DoorCardScript) -> bool:
	if card == null:
		return false
	_cards.append(card)
	return true


func remove(card: DoorCardScript) -> bool:
	var index: int = _cards.find(card)
	if index < 0:
		return false
	_cards.remove_at(index)
	return true


func drop_for_room(
	first_room: bool, initial_card: DoorCardScript, rng: RandomNumberGenerator
) -> DoorCardScript:
	assert(initial_card != null, "A carta inicial é necessária para determinar a primeira queda.")
	var destination: DoorCardScript.RoomType
	if first_room:
		destination = initial_card.opposite_room_type()
	else:
		assert(rng != null, "O sorteio de portas exige um RandomNumberGenerator injetado.")
		destination = rng.randi_range(DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.SHOP)
	var card: DoorCardScript = DoorCardScript.new(destination)
	add(card)
	return card
