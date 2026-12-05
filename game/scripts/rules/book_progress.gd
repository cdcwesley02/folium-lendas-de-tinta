class_name BookProgress
extends RefCounted

const PartMapScript = preload("res://scripts/rules/part_map.gd")
const ORIGIN: String = "Origem"
const MEMORY: String = "Memoria"
const PATH: String = "Caminho"
const DESTINATION: String = "Destino"
const KNOWN_PARTS: Array[String] = [ORIGIN, MEMORY, PATH, DESTINATION]


static func is_part_open(part_id: String, chapter_map: Variant, part_map: PartMapScript, legacy_open_parts: Array = []) -> bool:
	if part_id == ORIGIN or legacy_open_parts.has(part_id):
		return true
	if part_id == MEMORY or part_id == PATH:
		return part_map.is_restored(ORIGIN, chapter_map)
	if part_id == DESTINATION:
		return part_map.is_restored(MEMORY, chapter_map) and part_map.is_restored(PATH, chapter_map)
	return false


static func door_block_reason(from_room_id: int, to_room_id: int, chapter_map: Variant, part_map: PartMapScript, legacy_open_parts: Array = []) -> String:
	var from_part: String = part_map.part_of(from_room_id)
	var to_part: String = part_map.part_of(to_room_id)
	if from_part.is_empty() or to_part.is_empty() or from_part == to_part or is_part_open(to_part, chapter_map, part_map, legacy_open_parts):
		return ""
	return reason_for_part(to_part, chapter_map, part_map)


static func reason_for_part(part_id: String, chapter_map: Variant, part_map: PartMapScript) -> String:
	if part_id == MEMORY or part_id == PATH:
		return "Memória/Caminho ainda fechada. Falta restaurar: Origem."
	if part_id == DESTINATION:
		var missing: PackedStringArray = []
		if not part_map.is_restored(MEMORY, chapter_map):
			missing.append("Memória")
		if not part_map.is_restored(PATH, chapter_map):
			missing.append(PATH)
		if missing.size() == 2:
			return "Destino ainda fechado. Falta restaurar: Memória e Caminho."
		if missing.size() == 1:
			return "Destino ainda fechado. Falta restaurar: %s." % missing[0]
	return ""


static func legacy_parts_for_map(chapter_map: Variant, part_map: PartMapScript) -> Array[String]:
	var result: Array[String] = []
	for part_id: String in [MEMORY, PATH, DESTINATION]:
		if not _requirements_met(part_id, chapter_map, part_map) and _has_visited_room(part_id, chapter_map, part_map):
			result.append(part_id)
	return result


static func _requirements_met(part_id: String, chapter_map: Variant, part_map: PartMapScript) -> bool:
	if part_id == MEMORY or part_id == PATH:
		return part_map.is_restored(ORIGIN, chapter_map)
	if part_id == DESTINATION:
		return part_map.is_restored(MEMORY, chapter_map) and part_map.is_restored(PATH, chapter_map)
	return true


static func _has_visited_room(part_id: String, chapter_map: Variant, part_map: PartMapScript) -> bool:
	for room_id: int in part_map.rooms_of(part_id):
		if int(chapter_map.room_data(room_id).get("state", 0)) == 1:
			return true
	return false
