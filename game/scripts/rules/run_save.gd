class_name RunSave
extends RefCounted

const VERSION: int = 1
const BookProgressScript = preload("res://scripts/rules/book_progress.gd")


static func make_block(state: Dictionary) -> Dictionary:
	var block: Dictionary = state.duplicate(true)
	block["version"] = VERSION
	return block if validate(block) else {}


static func validate(value: Variant) -> bool:
	if not value is Dictionary or not _is_whole_number(value.get("version")) or int(value["version"]) != VERSION:
		return false
	for key: String in ["room_id", "room_type", "rooms", "hand", "unique_collected", "chest_cards", "checkpoint", "route_history", "route_entries", "run_cards", "shop_by_room", "player_hp", "defeats", "run_xp", "run_ink", "run_dp"]:
		if not value.has(key):
			return false
	if not _is_whole_number(value["room_id"]) or int(value["room_id"]) < 1:
		return false
	if not value["rooms"] is Dictionary or not value["hand"] is Array:
		return false
	if not value["unique_collected"] is Array or not value["chest_cards"] is Array:
		return false
	if value.has("legacy_open_parts"):
		if not value["legacy_open_parts"] is Array:
			return false
		var seen_legacy_parts: Dictionary = {}
		for part_id: Variant in value["legacy_open_parts"]:
			if not part_id is String or not BookProgressScript.KNOWN_PARTS.has(part_id) or seen_legacy_parts.has(part_id):
				return false
			seen_legacy_parts[part_id] = true
	if not value["checkpoint"] is Dictionary or not value["route_history"] is Array or not value["route_entries"] is Array or not value["shop_by_room"] is Dictionary:
		return false
	for key: String in ["run_xp", "run_ink", "run_dp", "defeats"]:
		if not _is_whole_number(value.get(key, 0)) or int(value.get(key, 0)) < 0:
			return false
	if not value["run_cards"] is Array or not (value["player_hp"] is float or value["player_hp"] is int):
		return false
	if not is_finite(float(value.get("player_hp", -1.0))) or float(value.get("player_hp", -1.0)) < 0.0:
		return false
	if not _valid_rooms(value["rooms"]) or not _valid_cards(value["hand"]):
		return false
	if not value.get("initial_card") is Dictionary or not _valid_cards([value["initial_card"]]):
		return false
	if not _is_whole_number(value.get("room_type")) or int(value["room_type"]) < 0 or int(value["room_type"]) > 3:
		return false
	if not _valid_checkpoint(value["checkpoint"]):
		return false
	for chest_card: Variant in value["chest_cards"]:
		if not chest_card is Dictionary or not _valid_cards([chest_card]):
			return false
	for item: Variant in value["unique_collected"]:
		if not item is String:
			return false
	for item: Variant in value["run_cards"]:
		if not item is String:
			return false
	for item: Variant in value["route_history"]:
		if not item is String:
			return false
	for item: Variant in value["route_entries"]:
		if not item is Dictionary or not _valid_route_entry(item):
			return false
	if not value["rooms"].has(str(int(value["room_id"]))) and not value["rooms"].has(int(value["room_id"])):
		return false
	var current_room: Dictionary = value["rooms"].get(str(int(value["room_id"])), value["rooms"].get(int(value["room_id"]), {}))
	if current_room.is_empty() or current_room.get("room_type") == null or not _is_whole_number(current_room.get("room_type")):
		return false
	if int(current_room["room_type"]) != int(value["room_type"]):
		return false
	for room_key: Variant in value["shop_by_room"]:
		if not str(room_key).is_valid_int() or not value["shop_by_room"][room_key] is Array:
			return false
		for number: Variant in value["shop_by_room"][room_key]:
			if not _is_whole_number(number) or int(number) < 0 or int(number) > 9:
				return false
	return true


static func decode(value: Variant) -> Dictionary:
	return value.duplicate(true) if validate(value) else {}


static func _valid_checkpoint(value: Dictionary) -> bool:
	if not value.get("part_id") is String or not _is_whole_number(value.get("entry_room")):
		return false
	if not value.get("rooms") is Dictionary or not value.get("profile") is Dictionary:
		return false
	if not _valid_rooms(value["rooms"]):
		return false
	if not value["rooms"].has(str(int(value["entry_room"]))) and not value["rooms"].has(int(value["entry_room"])):
		return false
	var entry_room: Dictionary = value["rooms"].get(str(int(value["entry_room"])), value["rooms"].get(int(value["entry_room"]), {}))
	if entry_room.is_empty() or not _is_whole_number(entry_room.get("state")):
		return false
	if int(entry_room["state"]) != 1 or entry_room.get("room_type") == null:
		return false
	if not value.get("hand") is Array or not _valid_cards(value["hand"]):
		return false
	for key: String in ["player_hp", "run_xp", "run_ink", "run_dp", "rooms_completed"]:
		var number: Variant = value.get(key)
		if not _is_whole_number(number) and not (key == "player_hp" and number is float and is_finite(float(number)) and float(number) >= 0.0):
			return false
	for key: String in ["run_cards", "route_history", "route_entries", "chest_cards", "unique_collected"]:
		if not value.get(key) is Array:
			return false
	for item: Variant in value["run_cards"]:
		if not item is String:
			return false
	for item: Variant in value["route_history"]:
		if not item is String:
			return false
	for item: Variant in value["route_entries"]:
		if not item is Dictionary:
			return false
		if not _valid_route_entry(item):
			return false
	for item: Variant in value["unique_collected"]:
		if not item is String:
			return false
	for item: Variant in value["chest_cards"]:
		if not item is Dictionary or not _valid_cards([item]):
			return false
	if not value.get("initial_card") is Dictionary or not _valid_cards([value["initial_card"]]):
		return false
	for key: String in ["player_hp", "run_xp", "run_ink", "run_dp", "rooms_completed"]:
		if not _is_whole_number(value.get(key)) and not (key == "player_hp" and value.get(key) is float and is_finite(float(value[key]))):
			return false
	for key: String in ["level", "xp", "hp_upgrades", "card_point_upgrades", "damage_upgrades", "pending_levels", "ink_wallet"]:
		if not _is_whole_number(value["profile"].get(key)):
			return false
	if not value["profile"].get("ink_puddle") is Dictionary:
		return false
	if not _valid_puddle(value["profile"]["ink_puddle"]):
		return false
	return _valid_rooms(value["rooms"])


static func _valid_puddle(value: Dictionary) -> bool:
	if value.is_empty():
		return true
	for key: String in ["room", "amount", "x", "y"]:
		if not value.has(key) or not (value[key] is int or value[key] is float) or not is_finite(float(value[key])):
			return false
	return int(value["room"]) >= 1 and int(value["amount"]) >= 1


static func _valid_cards(cards: Array) -> bool:
	for item: Variant in cards:
		if not item is Dictionary or not _is_whole_number(item.get("room_type")):
			return false
		if int(item["room_type"]) < 0 or int(item["room_type"]) > 3:
			return false
		if not item.get("origin_id", "") is String:
			return false
	return true


static func _valid_rooms(rooms: Dictionary) -> bool:
	if rooms.size() != 9:
		return false
	var seen_room_ids: Dictionary = {}
	for room_key: Variant in rooms:
		if not str(room_key).is_valid_int() or not (rooms[room_key] is Dictionary):
			return false
		var room: Dictionary = rooms[room_key]
		var room_id: int = int(str(room_key))
		if room_id < 1 or room_id > 9 or seen_room_ids.has(room_id):
			return false
		seen_room_ids[room_id] = true
		for key: String in ["id", "x", "y", "state", "room_type", "is_boss", "defeated_enemy_ids", "chest_opened", "chest_color", "boxes_remaining", "rest_used", "cleared"]:
			if not room.has(key):
				return false
		if not _is_whole_number(room["id"]) or int(room["id"]) != room_id or not _is_whole_number(room["state"]) or int(room["state"]) < 0 or int(room["state"]) > 1:
			return false
		if not room["is_boss"] is bool or not room["defeated_enemy_ids"] is Array:
			return false
		if not (room["x"] is int or room["x"] is float) or not (room["y"] is int or room["y"] is float):
			return false
		if not is_finite(float(room["x"])) or not is_finite(float(room["y"])):
			return false
		if not room["chest_opened"] is bool or not room["rest_used"] is bool or not room["cleared"] is bool:
			return false
		if not _is_whole_number(room["chest_color"]) or int(room["chest_color"]) < -1 or int(room["chest_color"]) > 2:
			return false
		if not _is_whole_number(room["boxes_remaining"]) or int(room["boxes_remaining"]) < -1:
			return false
		var room_type: Variant = room.get("room_type")
		if room_type != null and (not _is_whole_number(room_type) or int(room_type) < 0 or int(room_type) > 3):
			return false
		for enemy_id: Variant in room["defeated_enemy_ids"]:
			if not _is_whole_number(enemy_id) or int(enemy_id) < 0:
				return false
	return seen_room_ids.size() == 9


static func _valid_route_entry(value: Dictionary) -> bool:
	return (
		_is_whole_number(value.get("order"))
		and _is_whole_number(value.get("room_id"))
		and _is_whole_number(value.get("room_type"))
		and value.get("is_boss") is bool
		and value.get("card_name") is String
	)


static func _is_whole_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))
