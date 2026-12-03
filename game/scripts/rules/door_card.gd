class_name DoorCard
extends RefCounted

enum RoomType { TREASURE, BATTLE, REST }

var room_type: RoomType


func _init(destination: RoomType) -> void:
	room_type = destination


func room_name() -> String:
	match room_type:
		RoomType.TREASURE:
			return "Tesouro"
		RoomType.REST:
			return "Descanso"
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
	return null
