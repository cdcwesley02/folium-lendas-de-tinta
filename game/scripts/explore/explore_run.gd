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


static func start(balance: BalanceScript, reset_defeats: bool = true) -> void:
	_balance = balance
	active = true
	defeat_recorded = false
	chapter_map = ChapterMapScript.new()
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


static func enter_revealed_room(room_id: int, destination_type: int, card_name: String = "") -> bool:
	return _enter_map_room(room_id, destination_type, true, card_name)


static func enter_visited_room(room_id: int) -> bool:
	if chapter_map == null:
		return false
	var destination: Dictionary = chapter_map.room_data(room_id)
	if destination.is_empty() or int(destination["state"]) != ChapterMapScript.State.VISITED:
		return false
	return _enter_map_room(room_id, int(destination["room_type"]), false)


static func _enter_map_room(room_id: int, destination_type: int, reveal: bool, card_name: String = "") -> bool:
	if not active or chapter_map == null or not _can_open_doors() or reward_complete:
		return false
	var destination: Dictionary = chapter_map.room_data(room_id)
	if destination.is_empty():
		return false
	if reveal:
		if int(destination["state"]) != ChapterMapScript.State.DARK or not chapter_map.reveal(room_id, destination_type):
			return false
	elif int(destination["state"]) != ChapterMapScript.State.VISITED:
		return false
	var old_room_id: int = chapter_map.current_room_id
	if not chapter_map.move_to(room_id):
		return false
	previous_room_id = old_room_id
	_load_current_room()
	_record_current_room()
	if reveal and route_log != null:
		var hp_max: float = ProfileScript.shared().max_hp(_balance) if boss_room else -1.0
		route_log.record(room_id, room_type, boss_room, card_name, player_hp if boss_room else -1.0, hp_max)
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
		var balance: BalanceScript = _balance
		var next_defeat_count: int = defeats + 1
		start(balance, false)
		defeats = next_defeat_count
		notice = "Derrota. Partida reiniciada na sala 1."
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
		else:
			var dropped: DoorCardScript = door_hand.drop_for_room(room_number == 1, initial_card, _rng)
			run_cards.append("Porta %s" % dropped.room_name())
			_complete_room("Batalha")
			notice = "Sala concluida. Nova carta: %s." % dropped.room_name()
	elif enemies_remaining > 0:
		notice = "Inimigo derrotado."
	ensure_not_stuck()
	if boss_defeated and route_log != null and chapter_map != null:
		last_summary = route_log.snapshot("victory", chapter_map.current_room_id)


static func register_defeat() -> void:
	if not active or defeat_recorded:
		return
	defeat_recorded = true
	InkScript.apply_loss(ProfileScript.shared(), _balance, chapter_map.current_room_id, battle_position)
	var save_error: Error = ProfileScript.shared().save()
	if save_error != OK:
		push_warning("Não foi possível gravar a poça de Tinta: %s." % error_string(save_error))


static func ensure_not_stuck() -> bool:
	var has_free_exit: bool = false
	var has_dark_exit: bool = false
	if chapter_map != null:
		for neighbor_id: int in chapter_map.neighbors(chapter_map.current_room_id):
			var neighbor: Dictionary = chapter_map.room_data(neighbor_id)
			if int(neighbor["state"]) == ChapterMapScript.State.VISITED:
				has_free_exit = true
			else:
				has_dark_exit = true
	var exit_blocked: bool = room_complete and not reward_complete and not has_free_exit and has_dark_exit
	if _emergency_granted_this_room:
		return false
	var granted: bool = DoorScript.ensure_not_stuck(door_hand, exit_blocked)
	if granted:
		_emergency_granted_this_room = true
	return granted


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
