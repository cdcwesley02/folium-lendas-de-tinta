extends Control

const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const DARK_FILL: Color = Color("#17191f")
const DARK_BORDER: Color = Color("#454851")
const BOSS_PURPLE: Color = Color("#b779da")

var _chapter_map: ChapterMapScript
var _blink_time: float = 0.0
var _route_mode: bool = false
var _route_entries: Array[Dictionary] = []
var _route_end_room: int = -1
var _route_outcome: String = ""


static func style_for_room(room: Dictionary) -> Dictionary:
	var fill: Color = DARK_FILL
	var border: Color = DARK_BORDER
	var letter: String = ""
	var text_color: Color = Color.WHITE
	if int(room.get("state", ChapterMapScript.State.DARK)) == ChapterMapScript.State.DARK:
		if bool(room.get("is_boss", false)):
			letter = "?"
			text_color = BOSS_PURPLE
		return {"fill": fill, "border": border, "letter": letter, "text_color": text_color}
	if bool(room.get("is_boss", false)):
		fill = Color("#78449a")
		letter = "C"
		text_color = Color.WHITE
	else:
		match int(room.get("room_type", -1)):
			ChapterMapScript.DoorCardScript.RoomType.BATTLE:
				fill = Color("#c64d49")
				letter = "B"
			ChapterMapScript.DoorCardScript.RoomType.TREASURE:
				fill = Color("#d1a83f")
				letter = "T"
			ChapterMapScript.DoorCardScript.RoomType.REST:
				fill = Color("#4e9b68")
				letter = "D"
			ChapterMapScript.DoorCardScript.RoomType.SHOP:
				fill = Color("#4e7fc2")
				letter = "L"
	if bool(room.get("cleared", false)):
		fill = fill.lightened(0.32)
	return {"fill": fill, "border": Color("#cbd3de"), "letter": letter, "text_color": text_color}


func configure(chapter_map: ChapterMapScript) -> void:
	_chapter_map = chapter_map
	_route_mode = false
	queue_redraw()


func configure_route(chapter_map: ChapterMapScript, route: Dictionary) -> void:
	_chapter_map = chapter_map
	_route_mode = true
	_route_entries.clear()
	for entry: Variant in route.get("entries", []):
		if entry is Dictionary:
			_route_entries.append(entry.duplicate(true))
	_route_end_room = int(route.get("end_room_id", -1))
	_route_outcome = str(route.get("outcome", ""))
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_blink_time += delta
	queue_redraw()


func _draw() -> void:
	if _chapter_map == null:
		return
	if _route_mode:
		_draw_route()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.03, 0.82))
	var panel_rect: Rect2 = Rect2(size * 0.08, size * 0.84)
	draw_rect(panel_rect, Color("#202630"))
	draw_rect(panel_rect, Color("#748092"), false, 2.0)
	var font: Font = ThemeDB.fallback_font
	var title_y: float = panel_rect.position.y + 42.0
	draw_string(font, Vector2(panel_rect.position.x, title_y), "Mapa do Capítulo 1", HORIZONTAL_ALIGNMENT_CENTER, panel_rect.size.x, 28, Color("#b0e6f5"))
	var board_origin: Vector2 = panel_rect.position + Vector2(62.0, 90.0)
	var board_size: Vector2 = panel_rect.size - Vector2(124.0, 190.0)
	var coordinate_bounds: Rect2 = _coordinate_bounds(_chapter_map)
	for edge: Array in _chapter_map.connections:
		var first: Dictionary = _chapter_map.room_data(int(edge[0]))
		var second: Dictionary = _chapter_map.room_data(int(edge[1]))
		var first_position: Vector2 = _room_position(first, board_origin, board_size, coordinate_bounds)
		var second_position: Vector2 = _room_position(second, board_origin, board_size, coordinate_bounds)
		var both_visited: bool = int(first["state"]) == ChapterMapScript.State.VISITED and int(second["state"]) == ChapterMapScript.State.VISITED
		var line_color: Color = Color("#8291a3") if both_visited else Color(0.38, 0.42, 0.48, 0.3)
		draw_line(first_position, second_position, line_color, 4.0 if both_visited else 2.0)
	for room_id: int in _chapter_map.rooms:
		var room: Dictionary = _chapter_map.room_data(room_id)
		var room_position: Vector2 = _room_position(room, board_origin, board_size, coordinate_bounds)
		var room_rect: Rect2 = Rect2(room_position - Vector2(27.0, 27.0), Vector2(54.0, 54.0))
		var style: Dictionary = style_for_room(room)
		draw_rect(room_rect, style["fill"])
		draw_rect(room_rect, style["border"], false, 2.0)
		var letter: String = str(style["letter"])
		if not letter.is_empty():
			draw_string(font, Vector2(room_rect.position.x, room_rect.position.y + 36.0), letter, HORIZONTAL_ALIGNMENT_CENTER, room_rect.size.x, 25, style["text_color"])
		if room_id == _chapter_map.current_room_id:
			var pulse: float = 0.65 + absf(sin(_blink_time * 4.0)) * 0.35
			draw_rect(room_rect.grow(5.0), Color(1.0, 1.0, 1.0, pulse), false, 3.0)
	_draw_legend(font, panel_rect)


func _draw_route() -> void:
	var font: Font = ThemeDB.fallback_font
	var board_origin: Vector2 = Vector2(46.0, 42.0)
	var board_size: Vector2 = size - Vector2(92.0, 116.0)
	var bounds: Rect2 = _coordinate_bounds(_chapter_map)
	var order_by_room: Dictionary = {}
	var card_by_room: Dictionary = {}
	for entry: Dictionary in _route_entries:
		var room_id: int = int(entry["room_id"])
		order_by_room[room_id] = int(entry["order"])
		card_by_room[room_id] = str(entry.get("card_name", ""))
	for edge: Array in _chapter_map.connections:
		var first: Dictionary = _chapter_map.room_data(int(edge[0]))
		var second: Dictionary = _chapter_map.room_data(int(edge[1]))
		var visited: bool = order_by_room.has(int(edge[0])) and order_by_room.has(int(edge[1]))
		draw_line(_room_position(first, board_origin, board_size, bounds), _room_position(second, board_origin, board_size, bounds), Color("#8291a3") if visited else Color(0.38, 0.42, 0.48, 0.3), 3.0 if visited else 1.5)
	for room_id: int in _chapter_map.rooms:
		var room: Dictionary = _chapter_map.room_data(room_id)
		var pos: Vector2 = _room_position(room, board_origin, board_size, bounds)
		var rect: Rect2 = Rect2(pos - Vector2(24.0, 24.0), Vector2(48.0, 48.0))
		var style: Dictionary = style_for_room(room)
		draw_rect(rect, style["fill"])
		draw_rect(rect, style["border"], false, 2.0)
		var letter: String = str(style["letter"])
		if not letter.is_empty():
			draw_string(font, Vector2(rect.position.x, rect.position.y + 32.0), letter, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, style["text_color"])
		if order_by_room.has(room_id):
			draw_string(font, Vector2(pos.x - 16.0, rect.position.y - 8.0), str(order_by_room[room_id]), HORIZONTAL_ALIGNMENT_CENTER, 32.0, 17, Color.WHITE)
			var card: String = str(card_by_room.get(room_id, ""))
			if not card.is_empty():
				draw_string(font, Vector2(pos.x - 50.0, rect.end.y + 18.0), card, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 13, Color("#e0e5ec"))
		if room_id == _route_end_room:
			var end_color: Color = Color("#d7c35b") if _route_outcome == "victory" else Color("#e15b5b")
			draw_rect(rect.grow(5.0), end_color, false, 3.0)
			draw_string(font, Vector2(pos.x - 35.0, rect.end.y + 38.0), "Fim", HORIZONTAL_ALIGNMENT_CENTER, 70.0, 15, end_color)



static func _coordinate_bounds(chapter_map: ChapterMapScript) -> Rect2:
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	for room_id: int in chapter_map.rooms:
		var room: Dictionary = chapter_map.room_data(room_id)
		min_x = minf(min_x, float(room["x"]))
		min_y = minf(min_y, float(room["y"]))
		max_x = maxf(max_x, float(room["x"]))
		max_y = maxf(max_y, float(room["y"]))
	return Rect2(Vector2(min_x, min_y), Vector2(maxf(max_x - min_x, 0.0001), maxf(max_y - min_y, 0.0001)))


static func _room_position(room: Dictionary, origin: Vector2, board_size: Vector2, coordinate_bounds: Rect2) -> Vector2:
	return origin + Vector2(
		(float(room.get("x", 0.0)) - coordinate_bounds.position.x) / coordinate_bounds.size.x * board_size.x,
		(float(room.get("y", 0.0)) - coordinate_bounds.position.y) / coordinate_bounds.size.y * board_size.y
	)


func _draw_legend(font: Font, panel_rect: Rect2) -> void:
	var y: float = panel_rect.end.y - 25.0
	var x: float = panel_rect.position.x + 28.0
	var entries: Array[Array] = [
		["B", "Batalha", Color("#c64d49")],
		["T", "Tesouro", Color("#d1a83f")],
		["D", "Descanso", Color("#4e9b68")],
		["L", "Loja", Color("#4e7fc2")],
		["C", "Chefe", Color("#b779da")],
	]
	for entry: Array in entries:
		draw_string(font, Vector2(x, y), str(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, entry[2])
		x += 17.0
		draw_string(font, Vector2(x, y), str(entry[1]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#e0e5ec"))
		x += 105.0 if str(entry[1]) == "Descanso" else 85.0
	draw_string(font, Vector2(x + 8.0, y), "M / Select / Esc: fechar", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#aeb8c6"))
