class_name ChapterMap
extends RefCounted

const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DEFAULT_PATH: String = "res://data/chapter1_map.json"

enum State { DARK, VISITED }

var rooms: Dictionary = {}
var connections: Array[Array] = []
var current_room_id: int = 1
var start_room_id: int = 1
var boss_room_id: int = -1
var last_error: String = ""


func _init(path: String = DEFAULT_PATH) -> void:
	load_map(path)


func load_map(path: String = DEFAULT_PATH) -> bool:
	rooms.clear()
	connections.clear()
	current_room_id = 1
	start_room_id = 1
	boss_room_id = -1
	last_error = ""
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("Não foi possível abrir o mapa '%s'." % path)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return _fail("O mapa '%s' não contém um objeto JSON válido." % path)
	if not _load_data(parsed):
		rooms.clear()
		connections.clear()
		return false
	reset()
	return true


func _load_data(data: Dictionary) -> bool:
	var room_list: Variant = data.get("rooms")
	var connection_list: Variant = data.get("connections")
	var start_value: Variant = data.get("start_room")
	var boss_value: Variant = data.get("boss_room")
	if not room_list is Array or room_list.is_empty():
		return _fail("O mapa precisa conter uma lista de salas não vazia.")
	if not _is_whole_number(start_value) or not _is_whole_number(boss_value):
		return _fail("O mapa precisa indicar start_room e boss_room como inteiros.")
	if not connection_list is Array:
		return _fail("O mapa precisa conter uma lista de ligações.")
	start_room_id = int(start_value)
	boss_room_id = int(boss_value)
	for item: Variant in room_list:
		if not item is Dictionary:
			return _fail("Cada sala do mapa precisa ser um objeto.")
		var id: Variant = item.get("id")
		var x: Variant = item.get("x")
		var y: Variant = item.get("y")
		if not _is_whole_number(id) or int(id) < 1:
			return _fail("Cada sala precisa ter um id inteiro positivo.")
		if rooms.has(int(id)):
			return _fail("O id de sala %d está duplicado." % int(id))
		if not _is_coordinate(x) or not _is_coordinate(y):
			return _fail("A sala %d precisa ter coordenadas x e y numéricas." % int(id))
		rooms[int(id)] = {
			"id": int(id),
			"x": float(x),
			"y": float(y),
			"state": State.DARK,
			"is_boss": int(id) == boss_room_id,
			"room_type": DoorCardScript.RoomType.BATTLE if int(id) == boss_room_id else null,
			"defeated_enemy_ids": [],
			"chest_opened": false,
			"chest_color": -1,
			"boxes_remaining": -1,
			"rest_used": false,
			"cleared": false,
		}
	if not rooms.has(start_room_id):
		return _fail("A sala de entrada %d não existe." % start_room_id)
	if not rooms.has(boss_room_id):
		return _fail("A sala do chefe %d não existe." % boss_room_id)
	if start_room_id == boss_room_id:
		return _fail("A entrada não pode ser também a sala do chefe.")
	var unique_edges: Dictionary = {}
	for item: Variant in connection_list:
		if not item is Array or item.size() != 2 or not _is_whole_number(item[0]) or not _is_whole_number(item[1]):
			return _fail("Cada ligação precisa conter exatamente dois ids inteiros.")
		var first: int = int(item[0])
		var second: int = int(item[1])
		if not rooms.has(first) or not rooms.has(second):
			return _fail("A ligação %d-%d aponta para uma sala inexistente." % [first, second])
		if first == second:
			return _fail("Uma sala não pode ter uma ligação consigo mesma (%d)." % first)
		var edge_key: String = "%d:%d" % [mini(first, second), maxi(first, second)]
		if unique_edges.has(edge_key):
			return _fail("A ligação %d-%d está duplicada." % [first, second])
		unique_edges[edge_key] = true
		connections.append([first, second])
	if not _has_connection(boss_room_id):
		return _fail("A sala do chefe %d não tem ligações." % boss_room_id)
	for room_id: int in rooms:
		if not _has_connection(room_id):
			return _fail("A sala %d está isolada." % room_id)
	if not _is_connected():
		return _fail("Há salas que não podem ser alcançadas a partir da entrada.")
	return true


func reset() -> void:
	current_room_id = start_room_id
	for room_id: int in rooms:
		var room_data: Dictionary = rooms[room_id]
		room_data["state"] = State.DARK
		room_data["room_type"] = DoorCardScript.RoomType.BATTLE if bool(room_data["is_boss"]) else null
		room_data["defeated_enemy_ids"] = []
		room_data["chest_opened"] = false
		room_data["chest_color"] = -1
		room_data["boxes_remaining"] = -1
		room_data["rest_used"] = false
		room_data["cleared"] = false
	var start_data: Dictionary = rooms.get(start_room_id, {})
	if not start_data.is_empty():
		start_data["state"] = State.VISITED
		start_data["room_type"] = DoorCardScript.RoomType.BATTLE


func neighbors(room_id: int) -> Array[int]:
	var result: Array[int] = []
	for edge: Array in connections:
		var first: int = int(edge[0])
		var second: int = int(edge[1])
		if first == room_id:
			result.append(second)
		elif second == room_id:
			result.append(first)
	return result


func reveal(room_id: int, room_type: int) -> bool:
	if not rooms.has(room_id):
		return false
	var room_data: Dictionary = rooms[room_id]
	if int(room_data["state"]) != State.DARK or not neighbors(current_room_id).has(room_id):
		return false
	if bool(room_data["is_boss"]):
		room_data["room_type"] = DoorCardScript.RoomType.BATTLE
	else:
		if not _is_room_type(room_type):
			return false
		room_data["room_type"] = room_type
	room_data["state"] = State.VISITED
	return true


func can_move_to(room_id: int) -> bool:
	if not rooms.has(room_id) or not neighbors(current_room_id).has(room_id):
		return false
	return int(rooms[room_id]["state"]) == State.VISITED


func move_to(room_id: int) -> bool:
	if not can_move_to(room_id):
		return false
	current_room_id = room_id
	return true


func room_data(room_id: int) -> Dictionary:
	if not rooms.has(room_id):
		return {}
	return (rooms[room_id] as Dictionary).duplicate(true)


func set_room_content(room_id: int, content: Dictionary) -> bool:
	if not rooms.has(room_id):
		return false
	var defeated: Variant = content.get("defeated_enemy_ids", rooms[room_id]["defeated_enemy_ids"])
	var chest_opened: Variant = content.get("chest_opened", rooms[room_id]["chest_opened"])
	var chest_color: Variant = content.get("chest_color", rooms[room_id]["chest_color"])
	var boxes_remaining: Variant = content.get("boxes_remaining", rooms[room_id]["boxes_remaining"])
	var rest_used: Variant = content.get("rest_used", rooms[room_id]["rest_used"])
	var cleared: Variant = content.get("cleared", rooms[room_id]["cleared"])
	if not defeated is Array or not chest_opened is bool or not chest_color is int or int(chest_color) < -1 or int(chest_color) > 2 or not boxes_remaining is int or int(boxes_remaining) < -1:
		return false
	if not rest_used is bool or not cleared is bool:
		return false
	var defeated_ids: Array[int] = []
	for enemy_id: Variant in defeated:
		if not enemy_id is int or int(enemy_id) < 0 or defeated_ids.has(int(enemy_id)):
			return false
		defeated_ids.append(int(enemy_id))
	var room: Dictionary = rooms[room_id]
	room["defeated_enemy_ids"] = defeated_ids
	room["chest_opened"] = chest_opened
	room["chest_color"] = chest_color
	room["boxes_remaining"] = boxes_remaining
	room["rest_used"] = rest_used
	room["cleared"] = cleared
	return true


func room_content(room_id: int) -> Dictionary:
	var room: Dictionary = room_data(room_id)
	if room.is_empty():
		return {}
	return {
		"defeated_enemy_ids": room["defeated_enemy_ids"],
		"chest_opened": room["chest_opened"],
		"chest_color": room["chest_color"],
		"boxes_remaining": room["boxes_remaining"],
		"rest_used": room["rest_used"],
		"cleared": room["cleared"],
	}


func _has_connection(room_id: int) -> bool:
	return not neighbors(room_id).is_empty()


func _is_connected() -> bool:
	var reached: Dictionary = {start_room_id: true}
	var pending: Array[int] = [start_room_id]
	while not pending.is_empty():
		var next_room: int = pending.pop_front()
		for neighbor: int in neighbors(next_room):
			if not reached.has(neighbor):
				reached[neighbor] = true
				pending.append(neighbor)
	return reached.size() == rooms.size()


func _is_room_type(room_type: int) -> bool:
	return (
		room_type == DoorCardScript.RoomType.BATTLE
		or room_type == DoorCardScript.RoomType.TREASURE
		or room_type == DoorCardScript.RoomType.REST
		or room_type == DoorCardScript.RoomType.SHOP
	)


func _is_coordinate(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _is_whole_number(value: Variant) -> bool:
	if not _is_coordinate(value):
		return false
	return float(value) == floorf(float(value))


func _fail(message: String) -> bool:
	last_error = message
	return false
