extends RefCounted

const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const MapPanelScript = preload("res://scripts/explore/map_panel.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_dark_rooms_are_unlabeled_and_dark_boss_shows_question_mark() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	var dark_style: Dictionary = MapPanelScript.style_for_room(map.room_data(2))
	var boss_style: Dictionary = MapPanelScript.style_for_room(map.room_data(9))
	_runner.assert_eq(dark_style["letter"], "", "Sala escura comum não revela tipo")
	_runner.assert_eq(dark_style["fill"], MapPanelScript.DARK_FILL, "Sala escura usa preenchimento escuro")
	_runner.assert_eq(boss_style["letter"], "?", "Chefe escuro mostra interrogação")
	_runner.assert_eq(boss_style["text_color"], MapPanelScript.BOSS_PURPLE, "Interrogação do chefe é roxa")


func test_visited_rooms_show_type_letter_and_color() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	var battle: Dictionary = MapPanelScript.style_for_room(map.room_data(1))
	_runner.assert_eq(battle["letter"], "B", "Batalha usa letra B")
	_runner.assert_eq(battle["fill"], Color("#c64d49"), "Batalha usa vermelho")
	var expected: Array[Array] = [
		[DoorCardScript.RoomType.TREASURE, "T", Color("#d1a83f")],
		[DoorCardScript.RoomType.REST, "D", Color("#4e9b68")],
		[DoorCardScript.RoomType.SHOP, "L", Color("#4e7fc2")],
	]
	var room_ids: Array[int] = [2, 3, 5]
	for index: int in range(expected.size()):
		var room_id: int = room_ids[index]
		map.reveal(room_id, expected[index][0])
		var style: Dictionary = MapPanelScript.style_for_room(map.room_data(room_id))
		_runner.assert_eq(style["letter"], expected[index][1], "Tipo revelado usa sua letra")
		_runner.assert_eq(style["fill"], expected[index][2], "Tipo revelado usa sua cor")
		if index < expected.size() - 1:
			map.move_to(room_id)


func test_cleared_room_is_lighter_than_uncleared_room() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	map.reveal(2, DoorCardScript.RoomType.TREASURE)
	var uncleared: Dictionary = MapPanelScript.style_for_room(map.room_data(2))
	map.set_room_content(2, {"cleared": true})
	var cleared: Dictionary = MapPanelScript.style_for_room(map.room_data(2))
	_runner.assert_true(cleared["fill"].v > uncleared["fill"].v, "Sala limpa fica mais clara")
	var boss: Dictionary = map.room_data(9)
	boss["state"] = ChapterMapScript.State.VISITED
	boss["cleared"] = false
	var boss_alive: Dictionary = MapPanelScript.style_for_room(boss)
	boss["cleared"] = true
	var boss_cleared: Dictionary = MapPanelScript.style_for_room(boss)
	_runner.assert_true(boss_cleared["fill"].v > boss_alive["fill"].v, "Chefe derrotado fica mais claro")


func test_room_positions_normalize_to_map_coordinate_bounds() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	map.rooms[9]["x"] = 8.0
	var origin: Vector2 = Vector2(10.0, 20.0)
	var board_size: Vector2 = Vector2(100.0, 80.0)
	var bounds: Rect2 = MapPanelScript._coordinate_bounds(map)
	for room_id: int in map.rooms:
		var room: Dictionary = map.room_data(room_id)
		var position: Vector2 = MapPanelScript._room_position(room, origin, board_size, bounds)
		_runner.assert_true(position.x >= origin.x and position.x <= origin.x + board_size.x, "Sala fica dentro do painel no eixo X")
		_runner.assert_true(position.y >= origin.y and position.y <= origin.y + board_size.y, "Sala fica dentro do painel no eixo Y")
