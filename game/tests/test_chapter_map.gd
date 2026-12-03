extends RefCounted

const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DATA_PATH: String = "res://data/chapter1_map.json"
const FIXTURE_PATH: String = "user://test_chapter_map.json"

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_default_map_has_fixed_rooms_links_and_initial_discovery() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	_runner.assert_eq(map.rooms.size(), 9, "Mapa carrega nove salas: %s" % map.last_error)
	_runner.assert_eq(map.connections.size(), 11, "Mapa carrega onze ligações")
	_runner.assert_eq(map.current_room_id, 1, "Entrada começa como sala atual")
	_runner.assert_eq(map.room_data(1)["state"], ChapterMapScript.State.VISITED, "Entrada começa visitada")
	_runner.assert_eq(map.room_data(1)["room_type"], DoorCardScript.RoomType.BATTLE, "Entrada começa como Batalha")
	for room_id: int in range(2, 10):
		_runner.assert_eq(map.room_data(room_id)["state"], ChapterMapScript.State.DARK, "Salas seguintes começam escuras")
	_runner.assert_true(bool(map.room_data(9)["is_boss"]), "Sala 9 nasce marcada como chefe")
	_runner.assert_eq(map.room_data(9)["room_type"], DoorCardScript.RoomType.BATTLE, "Chefe usa tipo Batalha")


func test_neighbors_are_bidirectional_and_follow_layout() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	_runner.assert_eq(map.neighbors(2), [1, 3, 4], "Sala 2 tem vizinhas 1, 3 e 4")
	_runner.assert_eq(map.neighbors(9), [8], "Sala 9 só liga à sala 8")
	_runner.assert_eq(map.neighbors(100), [], "Sala inexistente não tem vizinhas")


func test_reveal_requires_adjacent_dark_room_and_preserves_visited_type() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	_runner.assert_true(not map.reveal(5, DoorCardScript.RoomType.REST), "Não revela sala distante")
	_runner.assert_true(not map.can_move_to(2), "Sala escura não pode ser visitada sem revelação")
	_runner.assert_true(map.reveal(2, DoorCardScript.RoomType.TREASURE), "Revela vizinha escura")
	_runner.assert_eq(map.room_data(2)["state"], ChapterMapScript.State.VISITED, "Sala revelada fica visitada")
	_runner.assert_eq(map.room_data(2)["room_type"], DoorCardScript.RoomType.TREASURE, "Revelação grava tipo escolhido")
	_runner.assert_true(not map.reveal(2, DoorCardScript.RoomType.REST), "Sala visitada não revela de novo")
	_runner.assert_eq(map.room_data(2)["room_type"], DoorCardScript.RoomType.TREASURE, "Tipo visitado não muda")
	_runner.assert_true(not map.reveal(3, 99), "Recusa tipo fora de DoorCard.RoomType")


func test_move_to_visited_neighbor_is_free_and_content_survives_return() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	map.reveal(2, DoorCardScript.RoomType.TREASURE)
	_runner.assert_true(map.move_to(2), "Entra na sala vizinha visitada")
	var content: Dictionary = {
		"defeated_enemy_ids": [0, 2],
		"chest_opened": true,
		"chest_color": 2,
		"boxes_remaining": 1,
		"rest_used": true,
		"cleared": true,
	}
	_runner.assert_true(map.set_room_content(2, content), "Atualiza conteúdo da sala")
	_runner.assert_true(map.can_move_to(1), "Pode retornar à entrada visitada")
	_runner.assert_true(map.move_to(1), "Volta sem revelar ou consumir carta")
	_runner.assert_eq(map.room_content(2), content, "Conteúdo persiste ao sair da sala")
	_runner.assert_true(not map.set_room_content(2, {"boxes_remaining": -2}), "Recusa contador inválido")


func test_boss_reveal_ignores_received_type_and_stays_marked_as_boss() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	for room_id: int in [2, 3, 5, 8]:
		_runner.assert_true(map.reveal(room_id, DoorCardScript.RoomType.REST), "Revela caminho até a sala %d" % room_id)
		_runner.assert_true(map.move_to(room_id), "Move para sala visitada %d" % room_id)
	_runner.assert_true(map.reveal(9, DoorCardScript.RoomType.TREASURE), "Revelação do chefe aceita carta escolhida")
	var boss: Dictionary = map.room_data(9)
	_runner.assert_eq(boss["room_type"], DoorCardScript.RoomType.BATTLE, "Chefe sempre guarda tipo Batalha")
	_runner.assert_true(bool(boss["is_boss"]), "Revelação mantém marcador de chefe")


func test_reset_restores_entry_and_clears_all_room_content() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	map.reveal(2, DoorCardScript.RoomType.TREASURE)
	map.move_to(2)
	map.set_room_content(2, {"defeated_enemy_ids": [1], "chest_opened": true, "boxes_remaining": 0, "rest_used": true, "cleared": true})
	map.reset()
	_runner.assert_eq(map.current_room_id, 1, "Reset volta à entrada")
	_runner.assert_eq(map.room_data(1)["state"], ChapterMapScript.State.VISITED, "Entrada continua visitada")
	_runner.assert_eq(map.room_data(2)["state"], ChapterMapScript.State.DARK, "Outras salas voltam ao escuro")
	_runner.assert_eq(map.room_content(2), {"defeated_enemy_ids": [], "chest_opened": false, "chest_color": -1, "boxes_remaining": -1, "rest_used": false, "cleared": false}, "Reset limpa conteúdo")
	_runner.assert_true(bool(map.room_data(9)["is_boss"]), "Reset mantém a marca do chefe")


func test_boss_can_be_revealed_only_when_adjacent_and_is_fixed_battle() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	_runner.assert_true(not map.reveal(9, DoorCardScript.RoomType.TREASURE), "Não revela chefe distante")
	for room_id: int in [2, 3, 5, 8]:
		_runner.assert_true(map.reveal(room_id, DoorCardScript.RoomType.REST), "Revela caminho até a sala %d" % room_id)
		_runner.assert_true(map.move_to(room_id), "Move para sala visitada %d" % room_id)
	_runner.assert_true(map.reveal(9, DoorCardScript.RoomType.SHOP), "Chefe ignora tipo sorteado")
	_runner.assert_eq(map.room_data(9)["room_type"], DoorCardScript.RoomType.BATTLE, "Tipo do chefe é sempre Batalha")


func test_invalid_map_reports_missing_link_target_missing_boss_and_isolated_room() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	var source: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	var base: Dictionary = JSON.parse_string(source.get_as_text()) as Dictionary
	var missing_link: Dictionary = base.duplicate(true)
	missing_link["connections"].append([9, 10])
	_assert_invalid_map(map, missing_link, "inexistente")
	var missing_boss: Dictionary = base.duplicate(true)
	missing_boss.erase("boss_room")
	_assert_invalid_map(map, missing_boss, "boss_room")
	var isolated: Dictionary = base.duplicate(true)
	var edges: Array = isolated["connections"]
	var connected_edges: Array = []
	for edge: Array in edges:
		if int(edge[0]) != 7 and int(edge[1]) != 7:
			connected_edges.append(edge)
	isolated["connections"] = connected_edges
	_assert_invalid_map(map, isolated, "isolada")
	_remove_fixture()


func _assert_invalid_map(map: ChapterMapScript, data: Dictionary, message_fragment: String) -> void:
	var file: FileAccess = FileAccess.open(FIXTURE_PATH, FileAccess.WRITE)
	_runner.assert_true(file != null, "Pode criar arquivo de mapa inválido")
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()
	_runner.assert_true(not map.load_map(FIXTURE_PATH), "Mapa inválido é recusado: %s" % map.last_error)
	_runner.assert_true(map.last_error.contains(message_fragment), "Erro explica o problema do mapa: %s" % map.last_error)


func _remove_fixture() -> void:
	if FileAccess.file_exists(FIXTURE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE_PATH))
