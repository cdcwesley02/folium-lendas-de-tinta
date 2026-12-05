class_name RunCheckpoint
extends RefCounted

const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const PartMapScript = preload("res://scripts/rules/part_map.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")


static func capture(part_id: String, entry: int, chapter_map: Variant, hand: DoorHandScript, profile: Variant, state: Dictionary) -> Dictionary:
	var cards: Array[Dictionary] = hand.to_array()
	var profile_state: Dictionary = {}
	for key: String in ["level", "xp", "hp_upgrades", "card_point_upgrades", "damage_upgrades", "pending_levels", "ink_wallet", "ink_puddle"]:
		profile_state[key] = profile.get(key).duplicate(true) if profile.get(key) is Dictionary else profile.get(key)
	return {
		"part_id": part_id, "entry_room": entry,
		"rooms": chapter_map.rooms.duplicate(true),
		"current_room_id": chapter_map.current_room_id,
		"hand": cards, "profile": profile_state,
		"player_hp": float(state.get("player_hp", 0.0)),
		"run_xp": int(state.get("run_xp", 0)), "run_ink": int(state.get("run_ink", 0)),
		"run_dp": int(state.get("run_dp", 0)), "run_cards": state.get("run_cards", []).duplicate(),
		"route_history": state.get("route_history", []).duplicate(),
		"route_entries": state.get("route_entries", []).duplicate(true),
		"chest_cards": state.get("chest_cards", []).duplicate(true),
		"unique_collected": state.get("unique_collected", []).duplicate(),
		"initial_card": state.get("initial_card", {}).duplicate(true),
		"rooms_completed": int(state.get("rooms_completed", 0)),
	}


static func restore(snapshot: Dictionary, chapter_map: Variant, hand: DoorHandScript, profile: Variant, state: Dictionary) -> Dictionary:
	if snapshot.is_empty() or not snapshot.get("rooms") is Dictionary:
		return {}
	var restored_rooms: Dictionary = _rooms_with_integer_keys(snapshot["rooms"])
	for key: Variant in restored_rooms:
		var room_id: int = int(key)
		var checkpoint_room: Dictionary = restored_rooms[key]
		var current_room: Dictionary = chapter_map.rooms.get(room_id, chapter_map.rooms.get(str(room_id), {}))
		if current_room.is_empty():
			continue
		if bool(current_room.get("chest_opened", false)):
			checkpoint_room["chest_opened"] = true
			checkpoint_room["cleared"] = true
		if int(current_room.get("boxes_remaining", -1)) >= 0:
			var checkpoint_boxes: int = int(checkpoint_room.get("boxes_remaining", -1))
			checkpoint_room["boxes_remaining"] = int(current_room["boxes_remaining"]) if checkpoint_boxes < 0 else mini(checkpoint_boxes, int(current_room["boxes_remaining"]))
			checkpoint_room["cleared"] = bool(checkpoint_room.get("cleared", false))
	chapter_map.rooms = restored_rooms
	chapter_map.current_room_id = int(snapshot["entry_room"])
	if chapter_map.rooms.has(chapter_map.current_room_id):
		var entry_data: Dictionary = chapter_map.rooms[chapter_map.current_room_id]
		entry_data["state"] = ChapterMapScript.State.VISITED
		if entry_data.get("room_type") == null:
			entry_data["room_type"] = DoorCardScript.RoomType.BATTLE
	var profile_state: Dictionary = snapshot.get("profile", {})
	for key: String in profile_state:
		profile.set(key, profile_state[key].duplicate(true) if profile_state[key] is Dictionary else profile_state[key])
	hand.clear()
	for card_data: Variant in snapshot.get("hand", []):
		var card: DoorCardScript = DoorCardScript.new(int(card_data.get("room_type", DoorCardScript.RoomType.BATTLE)))
		card.origin_id = str(card_data.get("origin_id", ""))
		hand.add(card)
	state["player_hp"] = float(snapshot.get("player_hp", state.get("player_hp", 0.0)))
	for key: String in ["run_xp", "run_ink", "run_dp", "run_cards", "route_history", "route_entries", "rooms_completed"]:
		if snapshot.has(key):
			state[key] = snapshot[key].duplicate(true) if snapshot[key] is Array else snapshot[key]
	state["unique_collected"] = snapshot.get("unique_collected", []).duplicate()
	state["chest_cards"] = snapshot.get("chest_cards", []).duplicate(true)
	return {"part_id": str(snapshot.get("part_id", "")), "entry_room": int(snapshot["entry_room"])}


static func _rooms_with_integer_keys(rooms: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in rooms:
		if str(key).is_valid_int():
			if not rooms[key] is Dictionary:
				continue
			var room: Dictionary = rooms[key].duplicate(true)
			room["id"] = int(room["id"])
			room["x"] = float(room["x"])
			room["y"] = float(room["y"])
			room["state"] = int(room["state"])
			room["is_boss"] = bool(room["is_boss"])
			if room.get("room_type") != null:
				room["room_type"] = int(room["room_type"])
			var defeated: Array[int] = []
			for enemy_id: Variant in room["defeated_enemy_ids"]:
				defeated.append(int(enemy_id))
			room["defeated_enemy_ids"] = defeated
			room["chest_opened"] = bool(room["chest_opened"])
			room["chest_color"] = int(room["chest_color"])
			room["boxes_remaining"] = int(room["boxes_remaining"])
			room["rest_used"] = bool(room["rest_used"])
			room["cleared"] = bool(room["cleared"])
			result[int(key)] = room
	return result


static func merge_chest_cards(
	checkpoint_records: Array, current_records: Array, checkpoint_hand: Array, current_hand: Array, restored_map: Variant
) -> Dictionary:
	var records: Array[Dictionary] = []
	for item: Variant in checkpoint_records:
		if item is Dictionary:
			records.append(item.duplicate(true))
	for item: Variant in current_records:
		if not item is Dictionary:
			continue
		var origin: String = str(item.get("origin_id", ""))
		var index: int = -1
		for record_index: int in range(records.size()):
			if str(records[record_index].get("origin_id", "")) == origin:
				index = record_index
				break
		if index < 0:
			records.append(item.duplicate(true))
		else:
			records[index] = item.duplicate(true)
	var return_cards: Array[Dictionary] = []
	var remove_origins: Array[String] = []
	for record: Dictionary in records:
		var origin: String = str(record.get("origin_id", ""))
		var spent_room: int = int(record.get("spent_room", -1))
		var room: Dictionary = restored_map.room_data(spent_room) if spent_room >= 0 else {}
		var door_survives: bool = not room.is_empty() and int(room.get("state", 0)) == ChapterMapScript.State.VISITED
		var in_current_hand: bool = _hand_has_origin(current_hand, origin)
		if door_survives:
			if _hand_has_origin(checkpoint_hand, origin):
				remove_origins.append(origin)
			continue
		if not (in_current_hand or spent_room >= 0):
			continue
		if _hand_has_origin(checkpoint_hand, origin):
			record["spent_room"] = -1
			continue
		record["spent_room"] = -1
		return_cards.append({"room_type": int(record.get("room_type", DoorCardScript.RoomType.BATTLE)), "origin_id": origin})
	return {"records": records, "return_cards": return_cards, "remove_origins": remove_origins}


static func _hand_has_origin(hand: Array, origin: String) -> bool:
	for item: Variant in hand:
		if item is Dictionary and str(item.get("origin_id", "")) == origin:
			return true
	return false
