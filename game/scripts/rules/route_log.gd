class_name RouteLog
extends RefCounted

var entries: Array[Dictionary] = []


func record(
	room_id: int,
	room_type: int,
	is_boss: bool,
	card_name: String,
	hp_at_boss: float = -1.0,
	hp_max_at_boss: float = -1.0
) -> bool:
	for entry: Dictionary in entries:
		if int(entry["room_id"]) == room_id:
			return false
	var item: Dictionary = {
		"order": entries.size() + 1,
		"room_id": room_id,
		"room_type": room_type,
		"is_boss": is_boss,
		"card_name": card_name,
	}
	if is_boss and hp_at_boss >= 0.0:
		item["hp_at_boss"] = hp_at_boss
		item["hp_max_at_boss"] = hp_max_at_boss
	entries.append(item)
	return true


func snapshot(outcome: String, end_room_id: int) -> Dictionary:
	var copied: Array[Dictionary] = []
	for entry: Dictionary in entries:
		copied.append(entry.duplicate(true))
	return {"entries": copied, "outcome": outcome, "end_room_id": end_room_id}
