class_name DoorCard
extends RefCounted

enum RoomType { TREASURE, BATTLE, REST, SHOP }

var room_type: RoomType
var origin_id: String = ""


func _init(destination: RoomType) -> void:
	room_type = destination


func room_name() -> String:
	match room_type:
		RoomType.TREASURE:
			return "Tesouro"
		RoomType.REST:
			return "Descanso"
		RoomType.SHOP:
			return "Loja"
		_:
			return "Batalha"


func opposite_room_type() -> RoomType:
	return RoomType.BATTLE if room_type == RoomType.TREASURE else RoomType.TREASURE


static func from_name(value: String) -> DoorCard:
	match value.to_lower():
		"tesouro":
			return new(RoomType.TREASURE)
		"batalha":
			return new(RoomType.BATTLE)
		"descanso":
			return new(RoomType.REST)
		"loja":
			return new(RoomType.SHOP)
	return null
