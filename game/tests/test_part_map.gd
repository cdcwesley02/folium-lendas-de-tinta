extends RefCounted

const PartMapScript = preload("res://scripts/rules/part_map.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_provisional_part_mapping_and_entries() -> void:
	var parts: PartMapScript = PartMapScript.new()
	_runner.assert_eq(parts.part_of(1), "Origem", "Sala 1 pertence a Origem")
	_runner.assert_eq(parts.part_of(6), "Memoria", "Sala 6 pertence a Memoria")
	_runner.assert_eq(parts.entry_room("Caminho"), 4, "Caminho comeca na sala 4")
	_runner.assert_eq(parts.rooms_of("Destino"), [5, 8, 9], "Destino agrupa salas provisoriamente")


func test_part_is_restored_only_when_every_room_is_clear() -> void:
	var parts: PartMapScript = PartMapScript.new()
	var map: ChapterMapScript = ChapterMapScript.new()
	_runner.assert_true(not parts.is_restored("Origem", map), "Origem inicia nao restaurada")
	map.set_room_content(1, {"cleared": true})
	_runner.assert_true(not parts.is_restored("Origem", map), "Uma sala limpa nao restaura a parte")
	map.set_room_content(2, {"cleared": true})
	_runner.assert_true(parts.is_restored("Origem", map), "As duas salas limpas restauram Origem")
