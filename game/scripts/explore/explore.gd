extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const EnemyWanderScript = preload("res://scripts/explore/enemy_wander.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const InkScript = preload("res://scripts/rules/ink.gd")
const LootScript = preload("res://scripts/rules/loot.gd")
const DeckBuilderScript = preload("res://scripts/rules/deck_builder.gd")
const DeckMenuScript = preload("res://scripts/ui/deck_menu.gd")
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"
const DoorPanelScene: PackedScene = preload("res://scenes/explore/door_panel.tscn")
const BoxScene: PackedScene = preload("res://scenes/explore/box.tscn")
const ChestScene: PackedScene = preload("res://scenes/explore/chest.tscn")
const ShopPanelScene: PackedScene = preload("res://scenes/explore/shop_panel.tscn")
const MapPanelScene: PackedScene = preload("res://scenes/explore/map_panel.tscn")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const DoorGestureScript = preload("res://scripts/explore/door_gesture.gd")
const BATTLE_SCENE: PackedScene = preload("res://scenes/battle/battle.tscn")
const BATTLE_SCENE_PATH: String = "res://scenes/battle/battle.tscn"
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const SUMMARY_SCENE_PATH: String = "res://scenes/explore/summary.tscn"
const DIALOGUE_SCENE_PATH: String = "res://scenes/story/dialogue.tscn"
const PLAYER_SIZE: Vector2 = Vector2(30, 36)
const ENEMY_SIZE: Vector2 = Vector2(42, 42)

@onready var _world: Control = $World
@onready var _header: Label = $Header
@onready var _status: Label = $Status
@onready var _notice: Label = $Notice

var _balance: BalanceScript
var _player: ColorRect
var _floor_rect: Rect2
var _enemy_markers: Dictionary = {}
var _enemy_wanderers: Dictionary = {}
var _world_objects: Array[Control] = []
var _door_markers: Dictionary = {}
var _chest_marker: ColorRect
var _rest_marker: ColorRect
var _shop_marker: ColorRect
var _puddle_marker: Polygon2D
var _box_markers: Array[ColorRect] = []
var _door_panel: DoorPanel
var _door_gesture: DoorGestureScript
var _shop_panel: Control
var _map_panel: Control
var _pause_panel: Control
var _pause_status: Label
var _chapter_map: ChapterMapScript
var _selected_map_room_id: int = -1
var _door_skip_triggered: bool = false
var _move_speed: float
var _enemy_sight: float
var _enemy_wander_speed: float
var _enemy_chase_speed: float
var _enemy_wander_min_seconds: float
var _enemy_wander_max_seconds: float
var _enemy_pause_seconds: float
var _boss_chase_speed: float
var _grace_seconds: float
var _grace_remaining: float = 0.0
var _enemy_rng: RandomNumberGenerator


static func position_after_room_rebuild(
	reset_player_position: bool,
	previous_position: Vector2,
	entry_position: Vector2,
	floor_rect: Rect2,
	player_size: Vector2
) -> Vector2:
	if reset_player_position:
		return entry_position
	return previous_position.clamp(floor_rect.position, floor_rect.end - player_size)


func _ready() -> void:
	_balance = BalanceScript.new()
	if not ExploreRunScript.active:
		ExploreRunScript.start(_balance)
	_chapter_map = ExploreRunScript.chapter_map
	if ExploreRunScript.reward_complete:
		if ExploreRunScript.boss_defeated and not ExploreRunScript.ending_dialogue_started:
			ExploreRunScript.ending_dialogue_started = true
			var dialogue_script: Script = load("res://scripts/story/dialogue.gd")
			dialogue_script.call("configure", ["mother_trace"], SUMMARY_SCENE_PATH, true)
			get_tree().change_scene_to_file(DIALOGUE_SCENE_PATH)
			return
		get_tree().change_scene_to_file(SUMMARY_SCENE_PATH)
		return
	_move_speed = float(_balance.get_value("player.move_speed"))
	_enemy_sight = float(_balance.get_value("explore.enemy_sight"))
	_enemy_wander_speed = float(_balance.get_value("explore.enemy_speed"))
	_enemy_chase_speed = float(_balance.get_value("explore.enemy_chase_speed"))
	_enemy_wander_min_seconds = float(_balance.get_value("explore.enemy_wander_min_seconds"))
	_enemy_wander_max_seconds = float(_balance.get_value("explore.enemy_wander_max_seconds"))
	_enemy_pause_seconds = float(_balance.get_value("explore.enemy_pause_seconds"))
	_boss_chase_speed = float(_balance.get_value("explore.boss_chase_speed"))
	_grace_seconds = float(_balance.get_value("explore.grace_seconds"))
	_enemy_rng = RandomNumberGenerator.new()
	_enemy_rng.randomize()
	var viewport_size: Vector2 = get_viewport_rect().size
	_floor_rect = Rect2(Vector2(40, 104), Vector2(viewport_size.x - 80, viewport_size.y - 160))
	_create_floor()
	_door_gesture = DoorGestureScript.new()
	_door_gesture.configure(_balance)
	add_child(_door_gesture)
	_build_room()
	_apply_door_protection()
	_update_hud()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_door_gesture) or not _door_gesture.is_active():
		return
	if event.is_action_released("attack"):
		_door_gesture.attack_released()
	elif event.is_action_pressed("attack", false) and not AttackGuard.is_blocked() and _door_gesture.attack_pressed():
		_door_skip_triggered = true


func _physics_process(delta: float) -> void:
	if is_instance_valid(_pause_panel):
		return
	if _door_skip_triggered:
		_door_skip_triggered = false
		return
	if is_instance_valid(_door_panel) or is_instance_valid(_shop_panel) or is_instance_valid(_map_panel):
		return
	if is_instance_valid(_door_gesture) and _door_gesture.is_active():
		if not AttackGuard.is_pressed():
			_door_gesture.attack_released()
		if AttackGuard.just_pressed() and AttackGuard.is_pressed():
			if _door_gesture.attack_pressed():
				return
		return
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		_player.position += direction * _move_speed * delta
		_player.position = _player.position.clamp(_floor_rect.position, _floor_rect.end - _player.size)
	var grace_active: bool = _grace_remaining > 0.0
	if grace_active:
		_grace_remaining = maxf(_grace_remaining - delta, 0.0)
	if _move_enemies(delta, grace_active):
		return
	_recover_puddle()
	if AttackGuard.just_pressed():
		_interact()
	_update_hud()


func _create_floor() -> void:
	var floor: ColorRect = ColorRect.new()
	floor.name = "MapFloor"
	floor.position = _floor_rect.position
	floor.size = _floor_rect.size
	floor.color = Color(0.11, 0.14, 0.16, 1.0)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(floor)


func _build_room(reset_player_position: bool = true) -> void:
	var had_player: bool = is_instance_valid(_player)
	var previous_player_position: Vector2 = _player.position if had_player else Vector2.ZERO
	if is_instance_valid(_puddle_marker):
		_puddle_marker.queue_free()
	_puddle_marker = null
	for item: Control in _world_objects:
		if is_instance_valid(item):
			_world.remove_child(item)
			item.queue_free()
	_world_objects.clear()
	_enemy_markers.clear()
	_enemy_wanderers.clear()
	_grace_remaining = _grace_seconds
	_door_markers.clear()
	_chest_marker = null
	_rest_marker = null
	_shop_marker = null
	_box_markers.clear()
	_player = _make_marker("VOCÊ", PLAYER_SIZE, Color(0.33, 0.75, 0.96, 1.0))
	_player.position = position_after_room_rebuild(
		reset_player_position or not had_player,
		previous_player_position,
		_entry_position(),
		_floor_rect,
		_player.size
	)
	_add_world_object(_player)
	var room_title: String = "Sala %d" % ExploreRunScript.room_number
	if ExploreRunScript.boss_room:
		room_title = "Sala do Chefe"
	elif ExploreRunScript.room_number == 1:
		room_title += " — Batalha"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.TREASURE:
		room_title += " — Tesouro"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.REST:
		room_title += " — Descanso"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.SHOP:
		room_title += " ? Loja"
	else:
		room_title += " — Batalha"
	_header.text = "Exploração · %s" % room_title
	if ExploreRunScript.room_type == DoorCardScript.RoomType.BATTLE and not ExploreRunScript.boss_room:
		for box_index: int in range(ExploreRunScript.boxes_remaining):
			var box: ColorRect = BoxScene.instantiate() as ColorRect
			_world.add_child(box)
			box.position = Vector2(_floor_rect.position.x + _floor_rect.size.x * (0.38 + 0.14 * float(box_index)), _floor_rect.position.y + _floor_rect.size.y * _enemy_rng.randf_range(0.25, 0.75))
			_world_objects.append(box)
			_box_markers.append(box)
	if ExploreRunScript.enemies_remaining > 0:
		for enemy_id: int in range(ExploreRunScript.enemy_total):
			if ExploreRunScript.defeated_enemy_ids.has(enemy_id):
				continue
			var enemy_marker_text: String = "CURUPIRA" if ExploreRunScript.boss_room else "E%d" % (enemy_id + 1)
			var marker: ColorRect = _make_marker(enemy_marker_text, ENEMY_SIZE, Color(0.91, 0.31, 0.28, 1.0))
			var fraction: float = float(enemy_id + 1) / float(ExploreRunScript.enemy_total + 1)
			marker.position = Vector2(
				_floor_rect.position.x + _floor_rect.size.x * 0.68 - ENEMY_SIZE.x * 0.5,
				_floor_rect.position.y + _floor_rect.size.y * fraction - ENEMY_SIZE.y * 0.5
			)
			_enemy_markers[enemy_id] = marker
			_enemy_wanderers[enemy_id] = EnemyWanderScript.new(_enemy_rng, ExploreRunScript.boss_room)
			_add_world_object(marker)
	_build_doors()
	if ExploreRunScript.room_type == DoorCardScript.RoomType.TREASURE and not ExploreRunScript.chest_opened:
		_chest_marker = ChestScene.instantiate() as ColorRect
		_world.add_child(_chest_marker)
		_chest_marker.position = Vector2(_floor_rect.position.x + _floor_rect.size.x * 0.67, _floor_rect.get_center().y - _chest_marker.size.y * 0.5)
		_chest_marker.call("set_chest_color", ExploreRunScript.chest_color)
		_world_objects.append(_chest_marker)
	if ExploreRunScript.room_type == DoorCardScript.RoomType.REST and not ExploreRunScript.rest_used:
		_rest_marker = _make_marker("DESCANSO", Vector2(94, 54), Color(0.53, 0.73, 0.55, 1.0))
		_rest_marker.position = Vector2(
			_floor_rect.position.x + _floor_rect.size.x * 0.67,
			_floor_rect.get_center().y - _rest_marker.size.y * 0.5
		)
		_add_world_object(_rest_marker)
	if ExploreRunScript.room_type == DoorCardScript.RoomType.SHOP:
		_shop_marker = _make_marker("LOJA", Vector2(100, 58), Color(0.68, 0.42, 0.82, 1.0))
		_shop_marker.position = Vector2(_floor_rect.position.x + _floor_rect.size.x * 0.67, _floor_rect.get_center().y - _shop_marker.size.y * 0.5)
		_add_world_object(_shop_marker)
	var puddle: Dictionary = ProfileScript.shared().ink_puddle
	if not puddle.is_empty() and int(puddle.get("room", -1)) == ExploreRunScript.room_number:
		var marker: Polygon2D = Polygon2D.new()
		var points: PackedVector2Array = []
		for i: int in range(24):
			var angle: float = TAU * float(i) / 24.0
			points.append(Vector2(cos(angle), sin(angle)) * 20.0)
		marker.polygon = points
		marker.color = Color(0.04, 0.035, 0.08, 1.0)
		marker.position = Vector2(float(puddle["x"]), float(puddle["y"]))
		_puddle_marker = marker
		var label: Label = Label.new()
		label.text = str(puddle["amount"])
		label.position = Vector2(-12, -12)
		marker.add_child(label)
		_world.add_child(marker)


func _make_marker(text: String, marker_size: Vector2, marker_color: Color) -> ColorRect:
	var marker: ColorRect = ColorRect.new()
	marker.size = marker_size
	marker.color = marker_color
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = text
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.035, 0.055, 0.075, 1.0))
	label.add_theme_font_size_override("font_size", 12 if marker_size.x < 50 else 14)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(label)
	return marker


func _entry_position() -> Vector2:
	var default_position: Vector2 = Vector2(_floor_rect.position.x + 24.0, _floor_rect.get_center().y - PLAYER_SIZE.y * 0.5)
	if _chapter_map == null or ExploreRunScript.previous_room_id < 0:
		return default_position
	var current: Dictionary = _chapter_map.room_data(_chapter_map.current_room_id)
	var previous: Dictionary = _chapter_map.room_data(ExploreRunScript.previous_room_id)
	if current.is_empty() or previous.is_empty():
		return default_position
	var geometry: Dictionary = _door_geometry(ExploreRunScript.previous_room_id)
	if geometry.is_empty():
		return default_position
	var direction: String = str(geometry["direction"])
	var marker_position: Vector2 = _door_position(direction, Vector2(124.0, 66.0), int(geometry["slot"]), int(geometry["count"]))
	var marker_center: Vector2 = marker_position + Vector2(62.0, 33.0)
	match direction:
		"east":
			return Vector2(marker_center.x - PLAYER_SIZE.x - 12.0, marker_center.y - PLAYER_SIZE.y * 0.5)
		"west":
			return Vector2(marker_center.x + 12.0, marker_center.y - PLAYER_SIZE.y * 0.5)
		"north":
			return Vector2(marker_center.x - PLAYER_SIZE.x * 0.5, marker_center.y + 12.0)
		_:
			return Vector2(marker_center.x - PLAYER_SIZE.x * 0.5, marker_center.y - PLAYER_SIZE.y - 12.0)


func _build_doors() -> void:
	if _chapter_map == null:
		return
	var current: Dictionary = _chapter_map.room_data(_chapter_map.current_room_id)
	var grouped: Dictionary = {"east": [], "west": [], "north": [], "south": []}
	for neighbor_id: int in _chapter_map.neighbors(_chapter_map.current_room_id):
		var neighbor: Dictionary = _chapter_map.room_data(neighbor_id)
		var geometry: Dictionary = _door_geometry(neighbor_id)
		if not geometry.is_empty():
			grouped[str(geometry["direction"])].append(neighbor_id)
	for direction: String in grouped:
		var ids: Array = grouped[direction]
		for slot: int in range(ids.size()):
			var neighbor_id: int = int(ids[slot])
			var neighbor: Dictionary = _chapter_map.room_data(neighbor_id)
			var visited: bool = int(neighbor["state"]) == ChapterMapScript.State.VISITED
			var label: String = "Sala %d" % neighbor_id
			if visited:
				label += "\n%s" % _room_type_name(neighbor)
			var block_reason: String = ExploreRunScript.door_block_reason(neighbor_id)
			if not block_reason.is_empty():
				label += "\nBLOQUEADA"
			elif not _can_open_doors():
				label += "\nTRANCADA"
			var color: Color = Color("#79494f") if not block_reason.is_empty() else Color("#3b4652") if not _can_open_doors() else Color("#428563") if visited else Color("#565a62")
			var marker: ColorRect = _make_marker(label, Vector2(124.0, 66.0), color)
			marker.position = _door_position(direction, marker.size, slot, ids.size())
			marker.name = "DoorToRoom%d" % neighbor_id
			_door_markers[neighbor_id] = marker
			_add_world_object(marker)


func _door_geometry(target_room_id: int) -> Dictionary:
	if _chapter_map == null:
		return {}
	var current: Dictionary = _chapter_map.room_data(_chapter_map.current_room_id)
	var target: Dictionary = _chapter_map.room_data(target_room_id)
	if current.is_empty() or target.is_empty():
		return {}
	var dx: float = float(target["x"]) - float(current["x"])
	var dy: float = float(target["y"]) - float(current["y"])
	var direction: String = "east" if dx > 0.0 else "west" if absf(dx) >= absf(dy) else "south" if dy > 0.0 else "north"
	if absf(dx) < absf(dy):
		direction = "south" if dy > 0.0 else "north"
	var grouped_ids: Array[int] = []
	var target_slot: int = -1
	for neighbor_id: int in _chapter_map.neighbors(_chapter_map.current_room_id):
		var neighbor: Dictionary = _chapter_map.room_data(neighbor_id)
		var neighbor_dx: float = float(neighbor["x"]) - float(current["x"])
		var neighbor_dy: float = float(neighbor["y"]) - float(current["y"])
		var neighbor_direction: String = "east" if neighbor_dx > 0.0 else "west" if absf(neighbor_dx) >= absf(neighbor_dy) else "south" if neighbor_dy > 0.0 else "north"
		if absf(neighbor_dx) < absf(neighbor_dy):
			neighbor_direction = "south" if neighbor_dy > 0.0 else "north"
		if neighbor_direction != direction:
			continue
		if neighbor_id == target_room_id:
			target_slot = grouped_ids.size()
		grouped_ids.append(neighbor_id)
	if target_slot < 0:
		return {}
	return {"direction": direction, "slot": target_slot, "count": grouped_ids.size()}


func _can_open_doors() -> bool:
	return ExploreRunScript.room_complete or ExploreRunScript.enemy_total == 0


func _door_position(direction: String, marker_size: Vector2, slot: int, count: int) -> Vector2:
	var separation: float = 82.0
	var offset: float = (float(slot) - float(count - 1) * 0.5) * separation
	match direction:
		"east":
			return Vector2(_floor_rect.end.x - marker_size.x - 12.0, _floor_rect.get_center().y - marker_size.y * 0.5 + offset)
		"west":
			return Vector2(_floor_rect.position.x + 12.0, _floor_rect.get_center().y - marker_size.y * 0.5 + offset)
		"north":
			return Vector2(_floor_rect.get_center().x - marker_size.x * 0.5 + offset, _floor_rect.position.y + 12.0)
		_:
			return Vector2(_floor_rect.get_center().x - marker_size.x * 0.5 + offset, _floor_rect.end.y - marker_size.y - 12.0)


func _room_type_name(room: Dictionary) -> String:
	if bool(room.get("is_boss", false)):
		return "Chefe"
	match int(room.get("room_type", DoorCardScript.RoomType.BATTLE)):
		DoorCardScript.RoomType.TREASURE:
			return "Tesouro"
		DoorCardScript.RoomType.REST:
			return "Descanso"
		DoorCardScript.RoomType.SHOP:
			return "Loja"
		_:
			return "Batalha"


func _add_world_object(item: Control) -> void:
	_world.add_child(item)
	_world_objects.append(item)


func _move_enemies(delta: float, grace_active: bool) -> bool:
	for enemy_id: int in _enemy_markers:
		var marker: ColorRect = _enemy_markers[enemy_id]
		var wanderer: EnemyWanderScript = _enemy_wanderers[enemy_id]
		var chase_speed: float = _boss_chase_speed if ExploreRunScript.boss_room else _enemy_chase_speed
		var bounds: Rect2 = Rect2(_floor_rect.position, _floor_rect.size - marker.size)
		var step: EnemyWanderScript.Step = wanderer.advance(
			marker.position,
			marker.size,
			_player.get_global_rect().get_center(),
			delta,
			bounds,
			_enemy_sight,
			_enemy_wander_speed,
			chase_speed,
			_enemy_wander_min_seconds,
			_enemy_wander_max_seconds,
			_enemy_pause_seconds,
			38.0,
			grace_active
		)
		marker.position = step.position
		if step.contact:
			if not _profile_deck_can_battle():
				DeckMenuScript.return_scene_path = EXPLORE_SCENE_PATH
				get_tree().change_scene_to_file("res://scenes/menu/deck_menu.tscn")
				return true
			ExploreRunScript.begin_battle(enemy_id, _player.get_global_rect().get_center())
			_open_battle()
			return true
	return false


func _profile_deck_can_battle() -> bool:
	var profile: ProfileScript = ProfileScript.shared()
	var builder: DeckBuilder = DeckBuilderScript.new(
		profile.collection,
		profile.deck,
		int(_balance.get_value("cards.zero_cost")),
		int(_balance.get_value("player.card_points_start")),
		float(_balance.get_value("deck.min_points_ratio")),
		profile.card_point_upgrades * int(_balance.get_value("player.card_points_per_level"))
	) as DeckBuilder
	return builder.can_battle()


func _recover_puddle() -> void:
	var puddle: Dictionary = ProfileScript.shared().ink_puddle
	if puddle.is_empty() or int(puddle.get("room", -1)) != ExploreRunScript.room_number:
		return
	var puddle_center: Vector2 = Vector2(float(puddle["x"]), float(puddle["y"]))
	var player_bounds: Rect2 = Rect2(_player.position, _player.size)
	var nearest_point: Vector2 = Vector2(
		clampf(puddle_center.x, player_bounds.position.x, player_bounds.end.x),
		clampf(puddle_center.y, player_bounds.position.y, player_bounds.end.y)
	)
	if nearest_point.distance_to(puddle_center) > 20.0:
		return
	var amount: int = InkScript.recover(ProfileScript.shared())
	ProfileScript.shared().save()
	ExploreRunScript.notice = "Poça recuperada: +%d Tinta." % amount
	if is_instance_valid(_puddle_marker):
		_puddle_marker.queue_free()
	_puddle_marker = null
	_update_hud()


func _interact() -> void:
	if _show_nearby_blocked_door_reason():
		return
	var nearest_door_id: int = -1
	var nearest_distance: float = INF
	for target_id: int in _door_markers:
		var door_marker: ColorRect = _door_markers[target_id]
		var distance: float = _player.get_global_rect().get_center().distance_to(door_marker.get_global_rect().get_center())
		if distance <= 88.0 and distance < nearest_distance:
			nearest_door_id = int(target_id)
			nearest_distance = distance
	if nearest_door_id >= 0:
		if not _can_open_doors():
			ExploreRunScript.notice = "A porta abre quando a sala estiver limpa."
			_update_hud()
			return
		var destination: Dictionary = _chapter_map.room_data(nearest_door_id)
		if int(destination["state"]) == ChapterMapScript.State.VISITED:
			_door_gesture.turn_page(Callable(self, "_complete_visited_door").bind(nearest_door_id))
			return
		_apply_door_protection()
		var dark_door: ColorRect = _door_markers[nearest_door_id]
		_door_gesture.play_touch(
			_player.get_global_rect().get_center(), dark_door.get_global_rect().get_center(),
			Callable(self, "_open_door_panel").bind(nearest_door_id)
		)
		return
	if _chest_marker != null and _near_marker(_chest_marker, 76.0):
		if ExploreRunScript.complete_treasure():
			_chest_marker.call("open")
			_chest_marker.hide()
			if ExploreRunScript.reward_complete:
				get_tree().change_scene_to_file(SUMMARY_SCENE_PATH)
			else:
				_build_room(false)
				_apply_door_protection()
	if _rest_marker != null and _near_marker(_rest_marker, 88.0):
		if ExploreRunScript.complete_rest():
			if ExploreRunScript.reward_complete:
				get_tree().change_scene_to_file(SUMMARY_SCENE_PATH)
			else:
				_build_room(false)
				_apply_door_protection()
	if _shop_marker != null and _near_marker(_shop_marker, 90.0):
		_open_shop_panel()
		return
	for box: ColorRect in _box_markers.duplicate():
		if is_instance_valid(box) and _near_marker(box, 70.0) and bool(box.call("break_box")):
			var loot: Dictionary = LootScript.open_box(_enemy_rng, _balance, ProfileScript.shared(), ExploreRunScript.door_hand)
			ExploreRunScript.notice = "Caixa: %s." % ExploreRunScript.record_box_loot(loot)
			ExploreRunScript.consume_box()
			_box_markers.erase(box)
			box.queue_free()
	_update_hud()


func _show_nearby_blocked_door_reason() -> bool:
	var nearest_door_id: int = -1
	var nearest_distance: float = INF
	for target_id: int in _door_markers:
		var marker: ColorRect = _door_markers[target_id]
		var distance: float = _player.get_global_rect().get_center().distance_to(marker.get_global_rect().get_center())
		if distance <= 88.0 and distance < nearest_distance:
			nearest_door_id = int(target_id)
			nearest_distance = distance
	if nearest_door_id < 0:
		return false
	var reason: String = ExploreRunScript.door_block_reason(nearest_door_id)
	if reason.is_empty():
		return false
	ExploreRunScript.notice = reason
	_update_hud()
	return true


func _near_marker(marker: Control, radius: float) -> bool:
	return _player.get_global_rect().get_center().distance_to(marker.get_global_rect().get_center()) <= radius


func _open_battle() -> void:
	var battle: Node = BATTLE_SCENE.instantiate()
	battle.set("return_scene_path", EXPLORE_SCENE_PATH)
	if ExploreRunScript.boss_room:
		battle.call(
			"configure_enemy",
			float(_balance.get_value("enemy.curupira.hp")),
			int(_balance.get_value("enemy.curupira.deck_size")),
			int(_balance.get_value("enemy.curupira.number_min")),
			int(_balance.get_value("enemy.curupira.number_max")),
			float(_balance.get_value("enemy.curupira.combo_every_seconds")),
			float(_balance.get_value("enemy.curupira.damage")),
			"Curupira"
		)
	var tree: SceneTree = get_tree()
	var old_scene: Node = tree.current_scene
	tree.root.add_child(battle)
	tree.current_scene = battle
	old_scene.queue_free()


func _open_door_panel(target_room_id: int) -> void:
	var block_reason: String = ExploreRunScript.door_block_reason(target_room_id)
	if not block_reason.is_empty():
		ExploreRunScript.notice = block_reason
		_update_hud()
		return
	_selected_map_room_id = target_room_id
	var panel: DoorPanel = DoorPanelScene.instantiate() as DoorPanel
	var target: Dictionary = _chapter_map.room_data(target_room_id)
	panel.configure(ExploreRunScript.door_hand, bool(target["is_boss"]))
	panel.confirmed.connect(_confirm_door)
	panel.tree_exited.connect(_on_door_panel_closed)
	_door_panel = panel
	add_child(panel)


func _open_shop_panel() -> void:
	var panel: Control = ShopPanelScene.instantiate() as Control
	panel.call("configure", ExploreRunScript.shop, ProfileScript.shared(), _balance)
	panel.connect("exited", _on_shop_exited)
	_shop_panel = panel
	add_child(panel)


func _on_shop_exited() -> void:
	_shop_panel = null
	ExploreRunScript.complete_shop()
	_build_room(false)
	_update_hud()


func _confirm_door(destination: Dictionary) -> void:
	_door_panel = null
	var target_room_id: int = _selected_map_room_id
	_selected_map_room_id = -1
	var target_marker: ColorRect = _door_markers.get(target_room_id)
	var door_position: Vector2 = target_marker.get_global_rect().get_center() if is_instance_valid(target_marker) else _player.get_global_rect().get_center()
	var card_name: String = str(destination.get("card_name", destination.get("text", "Batalha")))
	var written_text: String = card_name
	if str(destination["text"]) == "Chefe" and card_name != "Chefe":
		written_text = "%s → Chefe" % card_name
	_door_gesture.write_and_turn(
		written_text, door_position,
		Callable(self, "_complete_revealed_door").bind(target_room_id, destination)
	)


func _complete_revealed_door(target_room_id: int, destination: Dictionary) -> void:
	if not ExploreRunScript.enter_revealed_room(
		target_room_id, int(destination["room_type"]), str(destination.get("card_name", "")), str(destination.get("origin_id", ""))
	):
		ExploreRunScript.notice = "NÃ£o foi possÃ­vel entrar na sala escolhida."
	_build_room()
	_apply_door_protection()
	_update_hud()


func _complete_visited_door(target_room_id: int) -> void:
	if ExploreRunScript.enter_visited_room(target_room_id):
		_build_room()
		_apply_door_protection()
		_update_hud()


func _on_door_panel_closed() -> void:
	_door_panel = null
	_selected_map_room_id = -1


func _apply_door_protection() -> void:
	if ExploreRunScript.ensure_not_stuck():
		ExploreRunScript.notice = "Carta de emergência: Batalha."


func _update_hud() -> void:
	var door_names: PackedStringArray = []
	for card: DoorCardScript in ExploreRunScript.door_hand.cards():
		door_names.append(card.room_name())
	var room_detail: String = "Batalha"
	if ExploreRunScript.boss_room:
		room_detail = "Chefe"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.TREASURE:
		room_detail = "Tesouro"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.REST:
		room_detail = "Descanso"
	elif ExploreRunScript.room_type == DoorCardScript.RoomType.SHOP:
		room_detail = "Loja"
	var room_text: String = "Sala %d — %s" % [ExploreRunScript.room_number, room_detail]
	_status.text = "%s    Portas: %s    Inimigos: %d" % [
		room_text, ", ".join(door_names), ExploreRunScript.enemies_remaining,
	]
	_notice.text = ExploreRunScript.notice
	_notice.visible = not _notice.text.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		if is_instance_valid(_door_gesture) and _door_gesture.is_active():
			var gesture_viewport: Viewport = get_viewport()
			if gesture_viewport != null:
				gesture_viewport.set_input_as_handled()
			return
		if is_instance_valid(_door_panel) or is_instance_valid(_shop_panel):
			return
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		if is_instance_valid(_map_panel):
			_map_panel.queue_free()
			_map_panel = null
		else:
			_map_panel = MapPanelScene.instantiate() as Control
			_map_panel.call("configure", _chapter_map)
			add_child(_map_panel)
		return
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_map_panel):
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_map_panel.queue_free()
		_map_panel = null
		return
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_pause_panel):
		_close_pause_panel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_door_panel):
		_door_panel._cancel_selection()
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_shop_panel) or is_instance_valid(_door_panel) or is_instance_valid(_map_panel):
			return
		if is_instance_valid(_door_gesture) and _door_gesture.is_active():
			return
		if ExploreRunScript.active and not ExploreRunScript.defeat_summary_pending:
			get_viewport().set_input_as_handled()
			_open_pause_panel()
	if event.is_action_pressed("ui_accept", false):
		if is_instance_valid(_shop_panel) or is_instance_valid(_door_panel) or is_instance_valid(_map_panel) or is_instance_valid(_pause_panel):
			return
		if is_instance_valid(_door_gesture) and _door_gesture.is_active():
			return
		if _show_nearby_blocked_door_reason():
			var viewport: Viewport = get_viewport()
			if viewport != null:
				viewport.set_input_as_handled()
			return


func _open_pause_panel() -> void:
	if is_instance_valid(_pause_panel):
		return
	var overlay: ColorRect = ColorRect.new()
	overlay.name = "PausePanel"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.7)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -180.0
	panel.offset_top = -90.0
	panel.offset_right = 180.0
	panel.offset_bottom = 90.0
	overlay.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var heading: Label = Label.new()
	heading.text = "Pausa"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var continue_button: Button = Button.new()
	continue_button.text = "Continuar"
	continue_button.pressed.connect(_close_pause_panel)
	content.add_child(continue_button)
	var save_button: Button = Button.new()
	save_button.text = "Salvar e sair"
	save_button.pressed.connect(_save_and_exit)
	content.add_child(save_button)
	_pause_status = Label.new()
	_pause_status.name = "SaveStatus"
	_pause_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_pause_status)
	_pause_panel = overlay
	continue_button.call_deferred("grab_focus")


func _close_pause_panel() -> void:
	if is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null


func _save_and_exit() -> void:
	var error: Error = ExploreRunScript.save_book_run()
	if error != OK:
		if is_instance_valid(_pause_status):
			_pause_status.text = "Não foi possível salvar. Tente novamente."
		return
	ExploreRunScript.active = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
