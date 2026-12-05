class_name ExploreRun
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const InkScript = preload("res://scripts/rules/ink.gd")
const LootScript = preload("res://scripts/rules/loot.gd")
const ShopScript = preload("res://scripts/rules/shop.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const RouteLogScript = preload("res://scripts/rules/route_log.gd")
const PartMapScript = preload("res://scripts/rules/part_map.gd")
const RunCheckpointScript = preload("res://scripts/rules/run_checkpoint.gd")
const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const BookProgressScript = preload("res://scripts/rules/book_progress.gd")

static var active: bool = false
static var room_number: int = 1
static var room_type: int = DoorCardScript.RoomType.BATTLE
static var boss_room: bool = false
static var boss_defeated: bool = false
static var rooms_completed: int = 0
static var room_complete: bool = false
static var enemy_total: int = 0
static var enemies_remaining: int = 0
static var defeated_enemy_ids: Array[int] = []
static var current_enemy_id: int = -1
static var battle_position: Vector2 = Vector2.ZERO
static var defeat_recorded: bool = false
static var reward_complete: bool = false
static var ending_dialogue_started: bool = false
static var chest_opened: bool = false
static var boxes_remaining: int = 0
static var rest_used: bool = false
static var run_xp: int = 0
static var run_ink: int = 0
static var run_dp: int = 0
static var run_cards: Array[String] = []
static var chest_color: int = LootScript.ChestColor.RED
static var shop: ShopScript
static var defeats: int = 0
static var player_hp: float = 0.0
static var route_name: String = ""
static var route_history: Array[String] = []
static var notice: String = ""
static var door_hand: DoorHandScript
static var initial_card: DoorCardScript
static var _balance: BalanceScript
static var _rng: RandomNumberGenerator
static var _emergency_granted_this_room: bool = false
static var chapter_map: ChapterMapScript
static var previous_room_id: int = -1
static var shop_by_room: Dictionary = {}
static var route_log: RouteLogScript
static var last_summary: Dictionary = {}
static var defeat_summary_pending: bool = false
static var part_map: PartMapScript
static var checkpoint: Dictionary = {}
static var unique_collected: Array[String] = []
static var chest_cards: Array[Dictionary] = []
static var _pending_defeat: Dictionary = {}
static var legacy_open_parts: Array[String] = []


static func start(balance: BalanceScript, reset_defeats: bool = true) -> void:
	_balance = balance
	active = true
	defeat_recorded = false
	chapter_map = ChapterMapScript.new()
	part_map = PartMapScript.new()
	legacy_open_parts.clear()
	checkpoint = {}
	unique_collected.clear()
	chest_cards.clear()
	_pending_defeat.clear()
	route_log = RouteLogScript.new()
	if not chapter_map.last_error.is_empty():
		push_error("Chapter 1 map could not load: %s" % chapter_map.last_error)
	room_number = chapter_map.current_room_id
	room_type = DoorCardScript.RoomType.BATTLE
	boss_room = false
	boss_defeated = false
	rooms_completed = 0
	room_complete = false
	door_hand = DoorHandScript.new(balance)
	initial_card = door_hand.cards()[0]
	_rng = RandomNumberGenerator.new()
	_rng.randomize()
	boxes_remaining = -1
	enemy_total = 0
	enemies_remaining = 0
	player_hp = ProfileScript.shared().max_hp(balance)
	defeated_enemy_ids.clear()
	current_enemy_id = -1
	reward_complete = false
	ending_dialogue_started = false
	chest_opened = false
	rest_used = false
	run_xp = 0
	run_ink = 0
	run_dp = 0
	run_cards.clear()
	route_name = ""
	route_history.clear()
	_emergency_granted_this_room = false
	previous_room_id = -1
	shop_by_room.clear()
	if reset_defeats:
		defeats = 0
		defeat_summary_pending = false
	notice = ""
	_load_current_room()
	_record_current_room()
	if chapter_map.current_room_id == chapter_map.start_room_id:
		route_log.record(chapter_map.start_room_id, room_type, false, "")
	_capture_checkpoint("Origem", chapter_map.start_room_id)


static func enter_revealed_room(room_id: int, destination_type: int, card_name: String = "", origin_id: String = "") -> bool:
	return _enter_map_room(room_id, destination_type, true, card_name, origin_id)


static func enter_visited_room(room_id: int) -> bool:
	if chapter_map == null:
		return false
	var destination: Dictionary = chapter_map.room_data(room_id)
	if destination.is_empty() or int(destination["state"]) != ChapterMapScript.State.VISITED:
		return false
	return _enter_map_room(room_id, int(destination["room_type"]), false)


static func door_block_reason(room_id: int) -> String:
	if chapter_map == null or part_map == null:
		return ""
	return BookProgressScript.door_block_reason(chapter_map.current_room_id, room_id, chapter_map, part_map, legacy_open_parts)


static func _enter_map_room(room_id: int, destination_type: int, reveal: bool, card_name: String = "", origin_id: String = "") -> bool:
	if not active or chapter_map == null or not _can_open_doors() or reward_complete:
		return false
	var destination: Dictionary = chapter_map.room_data(room_id)
	if destination.is_empty():
		return false
	if not door_block_reason(room_id).is_empty():
		return false
	if reveal:
		if int(destination["state"]) != ChapterMapScript.State.DARK or not chapter_map.reveal(room_id, destination_type):
			return false
	elif int(destination["state"]) != ChapterMapScript.State.VISITED:
		return false
	var old_room_id: int = chapter_map.current_room_id
	var old_part: String = part_map.part_of(old_room_id)
	if reveal and not origin_id.is_empty():
		for card_record: Dictionary in chest_cards:
			if str(card_record.get("origin_id", "")) == origin_id:
				card_record["spent_room"] = room_id
	if not chapter_map.move_to(room_id):
		return false
	previous_room_id = old_room_id
	_load_current_room()
	_record_current_room()
	if reveal and route_log != null:
		var hp_max: float = ProfileScript.shared().max_hp(_balance) if boss_room else -1.0
		route_log.record(room_id, room_type, boss_room, card_name, player_hp if boss_room else -1.0, hp_max)
	var new_part: String = part_map.part_of(room_id)
	if not new_part.is_empty() and new_part != old_part:
		_capture_checkpoint(new_part, part_map.entry_room(new_part))
	return true


static func _can_open_doors() -> bool:
	return room_complete or enemy_total == 0


static func _load_current_room() -> void:
	var room: Dictionary = chapter_map.room_data(chapter_map.current_room_id)
	room_number = int(room["id"])
	room_type = int(room["room_type"])
	boss_room = bool(room["is_boss"])
	var content: Dictionary = chapter_map.room_content(room_number)
	defeated_enemy_ids.clear()
	for enemy_id: Variant in content["defeated_enemy_ids"]:
		defeated_enemy_ids.append(int(enemy_id))
	chest_opened = bool(content["chest_opened"])
	chest_color = int(content.get("chest_color", -1))
	boxes_remaining = int(content["boxes_remaining"])
	rest_used = bool(content["rest_used"])
	room_complete = bool(content["cleared"])
	current_enemy_id = -1
	if boss_room:
		enemy_total = 1
	elif room_type == DoorCardScript.RoomType.BATTLE:
		enemy_total = int(_balance.get_value("run.first_room_enemies")) if room_number == chapter_map.start_room_id else int(_balance.get_value("run.chosen_room_enemies"))
	else:
		enemy_total = 0
	enemies_remaining = maxi(enemy_total - defeated_enemy_ids.size(), 0)
	if room_complete:
		enemies_remaining = 0
	if boxes_remaining < 0:
		boxes_remaining = _rng.randi_range(int(_balance.get_value("box.min_per_room")), int(_balance.get_value("box.max_per_room"))) if room_type == DoorCardScript.RoomType.BATTLE and not boss_room else 0
		content["boxes_remaining"] = boxes_remaining
		chapter_map.set_room_content(room_number, content)
	if room_type == DoorCardScript.RoomType.TREASURE and not chest_opened:
		if chest_color < 0:
			chest_color = LootScript.roll_chest_color(_rng, _balance)
			content["chest_color"] = chest_color
			chapter_map.set_room_content(room_number, content)
	if room_type == DoorCardScript.RoomType.SHOP:
		if not shop_by_room.has(room_number):
			shop_by_room[room_number] = ShopScript.new(_rng, _balance)
			var shop_door: DoorCardScript = door_hand.drop_for_room(false, initial_card, _rng)
			run_cards.append("Porta %s" % shop_door.room_name())
		shop = shop_by_room[room_number]
	reward_complete = boss_defeated
	_emergency_granted_this_room = false
	notice = ""
	if room_complete:
		ensure_not_stuck()


static func _record_current_room() -> void:
	var room: Dictionary = chapter_map.room_data(chapter_map.current_room_id)
	var label: String = "Chefe" if bool(room["is_boss"]) else _room_type_name(int(room["room_type"]))
	route_history.append("Sala %d %s" % [int(room["id"]), label])
	route_name = ", ".join(route_history)


static func _room_type_name(destination_type: int) -> String:
	match destination_type:
		DoorCardScript.RoomType.TREASURE:
			return "Tesouro"
		DoorCardScript.RoomType.REST:
			return "Descanso"
		DoorCardScript.RoomType.SHOP:
			return "Loja"
		_:
			return "Batalha"


static func is_boss_door() -> bool:
	if not room_complete or chapter_map == null:
		return false
	for neighbor_id: int in chapter_map.neighbors(chapter_map.current_room_id):
		if bool(chapter_map.room_data(neighbor_id).get("is_boss", false)):
			return true
	return false


static func enter_boss_room() -> bool:
	if not is_boss_door() or chapter_map == null:
		return false
	return enter_revealed_room(chapter_map.boss_room_id, DoorCardScript.RoomType.BATTLE)


static func complete_treasure() -> bool:
	if room_type != DoorCardScript.RoomType.TREASURE or room_complete or chest_opened:
		return false
	chest_opened = true
	var profile: ProfileScript = ProfileScript.shared()
	var loot: Dictionary = LootScript.open_chest(
		_rng, _balance, profile, player_hp, profile.max_hp(_balance), chest_color
	)
	player_hp += float(loot["healing"])
	run_dp += int(loot["dp"])
	_persist_current_room()
	if int(loot["dp"]) > 0:
		profile.save()
	if int(loot["combat_number"]) > 0:
		run_cards.append("Combate %d" % int(loot["combat_number"]))
		profile.save()
	var dropped: DoorCardScript = door_hand.drop_for_room(false, initial_card, _rng)
	dropped.origin_id = "room:%d:chest" % room_number
	unique_collected.append(dropped.origin_id)
	chest_cards.append({"origin_id": dropped.origin_id, "room_type": int(dropped.room_type), "spent_room": -1})
	run_cards.append("Porta %s" % dropped.room_name())
	_complete_room("Tesouro")
	notice = _treasure_notice(loot, dropped)
	ensure_not_stuck()
	return true


static func complete_rest() -> bool:
	if room_type != DoorCardScript.RoomType.REST or room_complete or rest_used:
		return false
	rest_used = true
	var max_hp: float = ProfileScript.shared().max_hp(_balance)
	var heal_amount: float = max_hp * float(_balance.get_value("rest.heal_ratio"))
	player_hp = minf(player_hp + heal_amount, max_hp)
	_persist_current_room()
	var dropped: DoorCardScript = door_hand.drop_for_room(false, initial_card, _rng)
	run_cards.append("Porta %s" % dropped.room_name())
	_complete_room("Descanso")
	notice = "Vida recuperada. Nova carta: %s." % dropped.room_name()
	ensure_not_stuck()
	return true


static func complete_shop() -> bool:
	if room_type != DoorCardScript.RoomType.SHOP or room_complete:
		return false
	_complete_room("Loja")
	notice = "Loja concluida. Escolha uma porta para continuar."
	ensure_not_stuck()
	return true


static func record_shop_purchase(number: int) -> void:
	run_cards.append("Combate %d" % number)


static func record_shop_upgrade(previous: int, upgraded: int) -> void:
	run_cards.append("Melhoria %d para %d" % [previous, upgraded])


static func begin_battle(enemy_id: int, position: Vector2 = Vector2.ZERO) -> void:
	current_enemy_id = enemy_id
	battle_position = position


static func finish_battle(victory: bool, remaining_player_hp: float = -1.0) -> void:
	if not active:
		return
	if not victory:
		if route_log != null and chapter_map != null:
			last_summary = route_log.snapshot("defeat", chapter_map.current_room_id)
		defeat_summary_pending = true
		var next_defeat_count: int = defeats + 1
		_rollback_to_checkpoint()
		defeats = next_defeat_count
		notice = "Derrota. Voltou à entrada de %s." % str(checkpoint.get("part_id", "Origem"))
		ensure_not_stuck()
		return
	if remaining_player_hp >= 0.0:
		player_hp = minf(remaining_player_hp, ProfileScript.shared().max_hp(_balance))
	if current_enemy_id < 0 or defeated_enemy_ids.has(current_enemy_id):
		return
	defeated_enemy_ids.append(current_enemy_id)
	current_enemy_id = -1
	enemies_remaining = maxi(enemy_total - defeated_enemy_ids.size(), 0)
	_persist_current_room()
	if enemies_remaining == 0 and not room_complete:
		if boss_room:
			_complete_room("Chefe")
			notice = "Guardiao derrotado. Capitulo concluido."
			var profile: ProfileScript = ProfileScript.shared()
			profile.chapter1_done = true
			profile.book_run.clear()
			profile.save()
		else:
			var drop_id: String = "room:%d:drop" % room_number
			var drop_name: String = ""
			if not unique_collected.has(drop_id):
				var dropped: DoorCardScript = door_hand.drop_for_room(room_number == 1, initial_card, _rng)
				dropped.origin_id = drop_id
				unique_collected.append(drop_id)
				drop_name = dropped.room_name()
				run_cards.append("Porta %s" % dropped.room_name())
			_complete_room("Batalha")
			notice = "Sala concluida. Nova carta: %s." % drop_name if not drop_name.is_empty() else "Sala concluida."
	elif enemies_remaining > 0:
		notice = "Inimigo derrotado."
	ensure_not_stuck()
	if boss_defeated and route_log != null and chapter_map != null:
		last_summary = route_log.snapshot("victory", chapter_map.current_room_id)


static func register_defeat() -> void:
	if not active or defeat_recorded:
		return
	defeat_recorded = true
	_pending_defeat = {"room": chapter_map.current_room_id, "position": battle_position}


static func ensure_not_stuck() -> bool:
	var exit_blocked: bool = room_complete and not reward_complete and _has_reachable_open_dark_exit()
	if _emergency_granted_this_room:
		return false
	var granted: bool = DoorScript.ensure_not_stuck(door_hand, exit_blocked)
	if granted:
		_emergency_granted_this_room = true
	return granted


static func _has_reachable_open_dark_exit() -> bool:
	if chapter_map == null or part_map == null:
		return false
	var visited_queue: Array[int] = [chapter_map.current_room_id]
	var visited_ids: Dictionary = {chapter_map.current_room_id: true}
	var index: int = 0
	while index < visited_queue.size():
		var source_room_id: int = visited_queue[index]
		index += 1
		for neighbor_id: int in chapter_map.neighbors(source_room_id):
			if not door_block_reason_for_pair(source_room_id, neighbor_id).is_empty():
				continue
			var neighbor: Dictionary = chapter_map.room_data(neighbor_id)
			if int(neighbor["state"]) == ChapterMapScript.State.DARK:
				return true
			if not visited_ids.has(neighbor_id):
				visited_ids[neighbor_id] = true
				visited_queue.append(neighbor_id)
	return false


static func door_block_reason_for_pair(from_room_id: int, to_room_id: int) -> String:
	if chapter_map == null or part_map == null:
		return ""
	return BookProgressScript.door_block_reason(from_room_id, to_room_id, chapter_map, part_map, legacy_open_parts)


static func _complete_room(_route: String) -> void:
	if room_complete:
		return
	room_complete = true
	rooms_completed += 1
	_persist_current_room()
	if boss_room:
		boss_defeated = true
		reward_complete = true
	else:
		reward_complete = false


static func _persist_current_room() -> void:
	if chapter_map == null:
		return
	chapter_map.set_room_content(chapter_map.current_room_id, {
		"defeated_enemy_ids": defeated_enemy_ids,
		"chest_opened": chest_opened,
		"chest_color": chest_color,
		"boxes_remaining": boxes_remaining,
		"rest_used": rest_used,
		"cleared": room_complete,
	})


static func record_battle_rewards(xp: int, ink: int) -> void:
	run_xp += xp
	run_ink += ink


static func consume_box() -> void:
	boxes_remaining = maxi(boxes_remaining - 1, 0)
	_persist_current_room()


static func record_box_loot(loot: Dictionary) -> String:
	var profile: ProfileScript = ProfileScript.shared()
	var parts: PackedStringArray = ["+%d DP" % int(loot["dp"])]
	run_dp += int(loot["dp"])
	if loot["door_card"] != null:
		var door_card: DoorCardScript = loot["door_card"]
		run_cards.append("Porta %s" % door_card.room_name())
		parts.append("Nova carta de porta: %s" % door_card.room_name())
	if int(loot["combat_number"]) > 0:
		run_cards.append("Combate %d" % int(loot["combat_number"]))
		parts.append("Carta de combate %d" % int(loot["combat_number"]))
	var save_error: Error = profile.save()
	if save_error != OK:
		push_warning("Nao foi possivel gravar os ganhos da caixa: %s." % error_string(save_error))
	return "; ".join(parts)


static func _treasure_notice(loot: Dictionary, door_card: DoorCardScript) -> String:
	var color_name: String = ["vermelho", "verde", "amarelo"][int(loot["color"])]
	var parts: PackedStringArray = ["Bau %s" % color_name]
	if int(loot["dp"]) > 0:
		parts.append("+%d DP" % int(loot["dp"]))
	if float(loot["healing"]) > 0.0:
		parts.append("+%d HP" % int(loot["healing"]))
	if int(loot["combat_number"]) > 0:
		parts.append("Carta de combate %d" % int(loot["combat_number"]))
	parts.append("Nova carta de porta: %s" % door_card.room_name())
	return "; ".join(parts)


static func _capture_checkpoint(part_id: String, entry_room: int) -> void:
	if chapter_map == null or door_hand == null or part_map == null:
		return
	var snapshot: Dictionary = RunCheckpointScript.capture(
		part_id, entry_room, chapter_map, door_hand, ProfileScript.shared(), _checkpoint_state()
	)
	if snapshot["rooms"].has(entry_room):
		var entry_data: Dictionary = snapshot["rooms"][entry_room]
		entry_data["state"] = ChapterMapScript.State.VISITED
		if entry_data.get("room_type") == null:
			entry_data["room_type"] = DoorCardScript.RoomType.BATTLE
	checkpoint = snapshot


static func _checkpoint_state() -> Dictionary:
	var initial: Dictionary = {}
	if initial_card != null:
		initial = {"room_type": int(initial_card.room_type), "origin_id": initial_card.origin_id}
	return {
		"player_hp": player_hp, "run_xp": run_xp, "run_ink": run_ink, "run_dp": run_dp,
		"run_cards": run_cards, "route_history": route_history,
		"route_entries": route_log.entries if route_log != null else [],
		"chest_cards": chest_cards, "unique_collected": unique_collected,
		"initial_card": initial,
		"rooms_completed": rooms_completed,
	}


static func _rollback_to_checkpoint() -> void:
	if checkpoint.is_empty():
		_capture_checkpoint("Origem", chapter_map.start_room_id)
	var old_unique: Array[String] = unique_collected.duplicate()
	var old_chest_cards: Array[Dictionary] = chest_cards.duplicate(true)
	var cards_before: Array[Dictionary] = door_hand.to_array()
	var death: Dictionary = _pending_defeat.duplicate(true)
	if death.is_empty():
		death = {"room": chapter_map.current_room_id, "position": battle_position}
	var restored_state: Dictionary = _checkpoint_state()
	var restored: Dictionary = RunCheckpointScript.restore(
		checkpoint, chapter_map, door_hand, ProfileScript.shared(), restored_state
	)
	player_hp = float(restored_state.get("player_hp", player_hp))
	run_xp = int(restored_state.get("run_xp", 0))
	run_ink = int(restored_state.get("run_ink", 0))
	run_dp = int(restored_state.get("run_dp", 0))
	run_cards.assign(restored_state.get("run_cards", []))
	route_history.assign(restored_state.get("route_history", []))
	unique_collected.assign(restored_state.get("unique_collected", []))
	chest_cards.assign(restored_state.get("chest_cards", []))
	rooms_completed = int(restored_state.get("rooms_completed", 0))
	var checkpoint_unique: Array[String] = unique_collected.duplicate()
	for unique_id: String in old_unique:
		if not checkpoint_unique.has(unique_id):
			checkpoint_unique.append(unique_id)
	unique_collected = checkpoint_unique
	var chest_restore: Dictionary = RunCheckpointScript.merge_chest_cards(
		checkpoint.get("chest_cards", []), old_chest_cards, checkpoint.get("hand", []), cards_before, chapter_map
	)
	chest_cards.assign(chest_restore["records"])
	for origin: String in chest_restore["remove_origins"]:
		for held_card: DoorCardScript in door_hand.cards():
			if held_card.origin_id == origin:
				door_hand.remove(held_card)
	for card_data: Dictionary in chest_restore["return_cards"]:
		var recovered: DoorCardScript = DoorCardScript.new(int(card_data["room_type"]))
		recovered.origin_id = str(card_data["origin_id"])
		door_hand.add(recovered)
	if not restored.is_empty():
		chapter_map.current_room_id = int(restored["entry_room"])
		part_map = PartMapScript.new()
	var initial_data: Dictionary = checkpoint.get("initial_card", {})
	if not initial_data.is_empty():
		initial_card = DoorCardScript.new(int(initial_data.get("room_type", DoorCardScript.RoomType.BATTLE)))
		initial_card.origin_id = str(initial_data.get("origin_id", ""))
	route_history.assign(checkpoint.get("route_history", []))
	route_name = ", ".join(route_history)
	route_log = RouteLogScript.new()
	route_log.entries.assign(checkpoint.get("route_entries", []).duplicate(true))
	defeated_enemy_ids.clear()
	defeat_recorded = false
	_pending_defeat.clear()
	_load_current_room()
	if int(death.get("room", -1)) >= 1:
		var profile: ProfileScript = ProfileScript.shared()
		var loss: int = floori(float(profile.ink_wallet) * float(_balance.get_value("ink.lost_on_death")))
		if loss > 0:
			InkScript.apply_loss(profile, _balance, int(death["room"]), death.get("position", Vector2.ZERO))
	var save_error: Error = ProfileScript.shared().save()
	if save_error != OK:
		push_warning("Falha ao gravar poça após derrota: %s" % error_string(save_error))


static func save_book_run(path: String = ProfileScript.DEFAULT_PATH) -> Error:
	if not active or chapter_map == null:
		return ERR_UNCONFIGURED
	_persist_current_room()
	var shop_data: Dictionary = {}
	for room_id: Variant in shop_by_room:
		var room_shop: Variant = shop_by_room[room_id]
		shop_data[str(room_id)] = room_shop.stock.duplicate() if room_shop != null else []
	var initial: Dictionary = {"room_type": int(initial_card.room_type), "origin_id": initial_card.origin_id}
	var payload: Dictionary = {
		"room_id": chapter_map.current_room_id, "room_type": room_type,
		"rooms": chapter_map.rooms.duplicate(true), "hand": door_hand.to_array(),
		"initial_card": initial, "unique_collected": unique_collected.duplicate(),
		"chest_cards": chest_cards.duplicate(true), "checkpoint": checkpoint.duplicate(true),
		"run_xp": run_xp, "run_ink": run_ink, "run_dp": run_dp, "run_cards": run_cards.duplicate(),
		"defeats": defeats, "route_history": route_history.duplicate(),
		"route_entries": route_log.entries.duplicate(true) if route_log != null else [],
		"player_hp": player_hp, "chest_color": chest_color, "shop_by_room": shop_data,
		"boss_defeated": boss_defeated, "rooms_completed": rooms_completed,
		"previous_room_id": previous_room_id,
		"legacy_open_parts": legacy_open_parts.duplicate(),
	}
	var encoded: Dictionary = RunSaveScript.make_block(payload)
	if encoded.is_empty():
		return ERR_INVALID_DATA
	var profile: ProfileScript = ProfileScript.shared()
	var previous_run: Dictionary = profile.book_run.duplicate(true)
	profile.book_run = encoded
	var save_error: Error = profile.save(path)
	if save_error != OK:
		profile.book_run = previous_run
	return save_error


static func restore_book_run(balance: BalanceScript) -> bool:
	var profile: ProfileScript = ProfileScript.shared()
	var payload: Dictionary = RunSaveScript.decode(profile.book_run)
	if payload.is_empty():
		profile.book_run.clear()
		return false
	start(balance, false)
	chapter_map.rooms = _rooms_with_integer_keys(payload["rooms"])
	chapter_map.current_room_id = int(payload["room_id"])
	if payload.has("legacy_open_parts"):
		legacy_open_parts.assign(payload["legacy_open_parts"])
	else:
		legacy_open_parts = BookProgressScript.legacy_parts_for_map(chapter_map, part_map)
		profile.book_run["legacy_open_parts"] = legacy_open_parts.duplicate()
	if not door_hand.load_array(payload["hand"]):
		active = false
		return false
	var initial_data: Dictionary = payload.get("initial_card", {})
	initial_card = DoorCardScript.new(int(initial_data.get("room_type", DoorCardScript.RoomType.BATTLE)))
	initial_card.origin_id = str(initial_data.get("origin_id", ""))
	unique_collected.assign(payload.get("unique_collected", []))
	chest_cards.assign(payload.get("chest_cards", []))
	checkpoint = payload["checkpoint"].duplicate(true)
	run_xp = int(payload["run_xp"])
	run_ink = int(payload["run_ink"])
	run_dp = int(payload["run_dp"])
	run_cards.assign(payload.get("run_cards", []))
	defeats = int(payload["defeats"])
	room_number = chapter_map.current_room_id
	room_type = int(payload.get("room_type", DoorCardScript.RoomType.BATTLE))
	boss_defeated = bool(payload.get("boss_defeated", false))
	rooms_completed = int(payload.get("rooms_completed", 0))
	previous_room_id = int(payload.get("previous_room_id", -1))
	player_hp = float(payload.get("player_hp", profile.max_hp(balance)))
	chest_color = int(payload.get("chest_color", -1))
	route_history.assign(payload.get("route_history", []))
	route_name = ", ".join(route_history)
	route_log = RouteLogScript.new()
	route_log.entries.assign(payload.get("route_entries", []).duplicate(true))
	shop_by_room.clear()
	for room_key: Variant in payload.get("shop_by_room", {}):
		var saved_shop: ShopScript = ShopScript.new(_rng, balance)
		saved_shop.stock.assign(payload["shop_by_room"][room_key])
		shop_by_room[int(room_key)] = saved_shop
	_load_current_room()
	player_hp = float(payload.get("player_hp", profile.max_hp(balance)))
	defeat_recorded = false
	defeat_summary_pending = false
	_pending_defeat.clear()
	return true


static func _rooms_with_integer_keys(source: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in source:
		if str(key).is_valid_int() and source[key] is Dictionary:
			var room: Dictionary = source[key].duplicate(true)
			room["id"] = int(room["id"])
			room["x"] = float(room["x"])
			room["y"] = float(room["y"])
			room["state"] = int(room["state"])
			room["is_boss"] = bool(room["is_boss"])
			if room.get("room_type") != null:
				room["room_type"] = int(room["room_type"])
			var defeated_ids: Array[int] = []
			for enemy_id: Variant in room["defeated_enemy_ids"]:
				defeated_ids.append(int(enemy_id))
			room["defeated_enemy_ids"] = defeated_ids
			room["chest_opened"] = bool(room["chest_opened"])
			room["chest_color"] = int(room["chest_color"])
			room["boxes_remaining"] = int(room["boxes_remaining"])
			room["rest_used"] = bool(room["rest_used"])
			room["cleared"] = bool(room["cleared"])
			result[int(key)] = room
	return result
