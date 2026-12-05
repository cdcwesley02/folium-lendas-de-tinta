extends RefCounted

const BookProgressScript = preload("res://scripts/rules/book_progress.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const PartMapScript = preload("res://scripts/rules/part_map.gd")

var _runner: SceneTree
var _map: ChapterMapScript
var _parts: PartMapScript


func _init(runner: SceneTree) -> void:
	_runner = runner
	_map = ChapterMapScript.new()
	_parts = PartMapScript.new()


func test_part_access_requirements_and_both_restoration_orders() -> void:
	_reset_map()
	_runner.assert_true(BookProgressScript.is_part_open("Origem", _map, _parts), "Origem sempre aberta")
	_runner.assert_true(not BookProgressScript.is_part_open("Memoria", _map, _parts), "Memória aguarda Origem")
	_runner.assert_true(not BookProgressScript.is_part_open("Caminho", _map, _parts), "Caminho aguarda Origem")
	_runner.assert_eq(BookProgressScript.reason_for_part("Memoria", _map, _parts), "Memória/Caminho ainda fechada. Falta restaurar: Origem.", "Motivo da Memória")
	_runner.assert_eq(BookProgressScript.reason_for_part("Destino", _map, _parts), "Destino ainda fechado. Falta restaurar: Memória e Caminho.", "Motivo do Destino com duas partes faltando")
	_set_restored("Origem")
	_runner.assert_true(BookProgressScript.is_part_open("Memoria", _map, _parts), "Origem restaurada abre Memória")
	_runner.assert_true(BookProgressScript.is_part_open("Caminho", _map, _parts), "Origem restaurada abre Caminho")
	_set_restored("Memoria")
	_runner.assert_true(not BookProgressScript.is_part_open("Destino", _map, _parts), "Memória primeiro não abre Destino sem Caminho")
	_runner.assert_eq(BookProgressScript.reason_for_part("Destino", _map, _parts), "Destino ainda fechado. Falta restaurar: Caminho.", "Motivo aponta apenas Caminho")
	_set_restored("Caminho")
	_runner.assert_true(BookProgressScript.is_part_open("Destino", _map, _parts), "Destino abre após Memória e Caminho")
	_map.rooms[3]["cleared"] = false
	_map.rooms[6]["cleared"] = false
	_map.rooms[4]["cleared"] = true
	_map.rooms[7]["cleared"] = true
	_runner.assert_true(not BookProgressScript.is_part_open("Destino", _map, _parts), "Caminho primeiro não abre Destino sem Memória")


func test_doors_between_parts_obey_destination_part_open_state_both_directions() -> void:
	_reset_map()
	_runner.assert_eq(_parts.part_of(3), "Memoria", "Id interno da parte Memoria")
	_runner.assert_eq(_parts.part_of(5), "Destino", "Id interno da parte Destino")
	var edges: Array[Array] = [[3, 5], [4, 5], [6, 8], [7, 8]]
	for edge: Array in edges:
		var from_id: int = int(edge[0])
		var to_id: int = int(edge[1])
		_runner.assert_true(not BookProgressScript.door_block_reason(from_id, to_id, _map, _parts).is_empty(), "%d→%d bloqueada antes dos requisitos" % [from_id, to_id])
		_runner.assert_true(not BookProgressScript.door_block_reason(to_id, from_id, _map, _parts).is_empty(), "%d→%d bloqueada quando a parte de destino está fechada" % [to_id, from_id])
	_set_restored("Origem")
	_set_restored("Memoria")
	for edge: Array in edges:
		var from_id: int = int(edge[0])
		var to_id: int = int(edge[1])
		_runner.assert_true(not BookProgressScript.door_block_reason(from_id, to_id, _map, _parts).is_empty(), "%d→%d ao Destino segue bloqueada com Caminho faltando" % [from_id, to_id])
		var reverse_target_part: String = _parts.part_of(from_id)
		var reverse_reason: String = BookProgressScript.door_block_reason(to_id, from_id, _map, _parts)
		_runner.assert_eq(reverse_reason.is_empty(), BookProgressScript.is_part_open(reverse_target_part, _map, _parts), "%d→%d segue a abertura da parte de destino" % [to_id, from_id])
	_set_restored("Caminho")
	for edge: Array in edges:
		var from_id: int = int(edge[0])
		var to_id: int = int(edge[1])
		_runner.assert_eq(BookProgressScript.door_block_reason(from_id, to_id, _map, _parts), "", "%d→%d liberada" % [from_id, to_id])
		_runner.assert_eq(BookProgressScript.door_block_reason(to_id, from_id, _map, _parts), "", "%d→%d liberada no retorno" % [to_id, from_id])
	_runner.assert_eq(BookProgressScript.door_block_reason(3, 6, _map, _parts), "", "Passagem interna nunca bloqueia")
	_map.rooms[3]["cleared"] = false
	_map.rooms[6]["cleared"] = false
	for edge: Array in edges:
		var source_id: int = int(edge[0])
		var destination_id: int = int(edge[1])
		_runner.assert_true(not BookProgressScript.door_block_reason(source_id, destination_id, _map, _parts).is_empty(), "Destino segue bloqueado com só Caminho restaurado")
		var reverse_part: String = _parts.part_of(source_id)
		var reverse_reason: String = BookProgressScript.door_block_reason(destination_id, source_id, _map, _parts)
		_runner.assert_eq(reverse_reason.is_empty(), BookProgressScript.is_part_open(reverse_part, _map, _parts), "Retorno segue a abertura da parte de destino no teste Caminho primeiro")


func test_legacy_parts_are_derived_only_from_visited_parts_with_missing_requirements() -> void:
	_reset_map()
	_map.rooms[3]["state"] = ChapterMapScript.State.VISITED
	_map.rooms[3]["room_type"] = 1
	_map.rooms[5]["state"] = ChapterMapScript.State.VISITED
	_map.rooms[5]["room_type"] = 1
	var legacy: Array[String] = BookProgressScript.legacy_parts_for_map(_map, _parts)
	_runner.assert_true(legacy.has("Memoria"), "Parte visitada com requisito pendente recebe compatibilidade")
	_runner.assert_true(legacy.has("Destino"), "Destino legado visitado recebe compatibilidade própria")
	_runner.assert_true(not legacy.has("Caminho"), "Parte fechada sem sala visitada não é herdada")


func _set_restored(part_id: String) -> void:
	for room_id: int in _parts.rooms_of(part_id):
		_map.rooms[room_id]["cleared"] = true


func _reset_map() -> void:
	_map = ChapterMapScript.new()
	_parts = PartMapScript.new()
