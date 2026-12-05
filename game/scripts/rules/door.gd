class_name Door
extends RefCounted

const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")

var _hand: DoorHandScript


func _init(hand: DoorHandScript) -> void:
	_hand = hand


func preview(card: DoorCardScript, boss_route: bool = false) -> Variant:
	if _hand == null or not _hand.contains(card):
		return null
	if boss_route:
		return {"room_type": DoorCardScript.RoomType.BATTLE, "text": "Chefe", "boss": true}
	var destination_text: String
	match card.room_type:
		DoorCardScript.RoomType.TREASURE:
			destination_text = "Tesouro garantido"
		DoorCardScript.RoomType.REST:
			destination_text = "Descanso: recupera vida"
		DoorCardScript.RoomType.SHOP:
			destination_text = "Loja: compre e melhore cartas"
		_:
			destination_text = "Batalha, recompensa maior"
	return {"room_type": card.room_type, "text": destination_text}


func confirm(card: DoorCardScript, boss_route: bool = false) -> Variant:
	var destination: Variant = preview(card, boss_route)
	if destination == null or not _hand.remove(card):
		return null
	destination["origin_id"] = card.origin_id
	return destination


func cancel() -> void:
	pass


static func ensure_not_stuck(hand: DoorHandScript, em_sala_com_saida_fechada: bool) -> bool:
	if hand == null or not em_sala_com_saida_fechada or not hand.is_empty():
		return false
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.BATTLE))
	return true
