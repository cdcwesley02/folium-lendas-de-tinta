class_name PartMap
extends RefCounted

const DATA_PATH: String = "res://data/chapter1_parts.json"
var _room_to_part: Dictionary = {}
var _parts: Dictionary = {}


func _init(path: String = DATA_PATH) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not bool(data.get("provisional", false)) or not (data.get("parts") is Array):
		return
	for item: Variant in data["parts"]:
		if not item is Dictionary:
			continue
		var part_id: String = str(item.get("id", ""))
		var rooms: Variant = item.get("rooms")
		var entry: Variant = item.get("entry_room")
		if part_id.is_empty() or not (rooms is Array) or not _is_whole_number(entry):
			continue
		var entry_found: bool = false
		for room_id: Variant in rooms:
			entry_found = entry_found or (_is_whole_number(room_id) and int(room_id) == int(entry))
		if not entry_found:
			continue
		_parts[part_id] = {"entry_room": int(entry), "rooms": rooms.duplicate()}
		for room_id: Variant in rooms:
			if _is_whole_number(room_id):
				_room_to_part[int(room_id)] = part_id


func part_of(room_id: int) -> String:
	return str(_room_to_part.get(room_id, ""))


func entry_room(part_id: String) -> int:
	return int(_parts.get(part_id, {}).get("entry_room", -1))


func rooms_of(part_id: String) -> Array[int]:
	var result: Array[int] = []
	for room_id: Variant in _parts.get(part_id, {}).get("rooms", []):
		result.append(int(room_id))
	return result


func is_restored(part_id: String, chapter_map: Variant) -> bool:
	var part_rooms: Array[int] = rooms_of(part_id)
	if part_rooms.is_empty() or chapter_map == null:
		return false
	for room_id: int in part_rooms:
		if not bool(chapter_map.room_data(room_id).get("cleared", false)):
			return false
	return true


func _is_whole_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))
