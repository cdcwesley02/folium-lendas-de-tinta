extends RefCounted

const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_run_save_round_trip_and_rejects_unknown_versions() -> void:
	var map: ChapterMapScript = ChapterMapScript.new()
	map.rooms[6]["state"] = ChapterMapScript.State.VISITED
	map.rooms[6]["room_type"] = 1
	map.rooms[3]["state"] = ChapterMapScript.State.VISITED
	map.rooms[3]["room_type"] = 1
	var source: Dictionary = {
		"room_id": 6, "room_type": 1, "rooms": map.rooms.duplicate(true),
		"hand": [{"room_type": 1, "origin_id": "room:5:chest"}],
		"initial_card": {"room_type": 1, "origin_id": ""},
		"unique_collected": ["room:5:chest"], "chest_cards": [],
		"checkpoint": {
			"part_id": "Memoria", "entry_room": 3, "rooms": map.rooms.duplicate(true), "hand": [],
			"profile": {"level": 1, "xp": 0, "hp_upgrades": 0, "card_point_upgrades": 0, "damage_upgrades": 0, "pending_levels": 0, "ink_wallet": 0, "ink_puddle": {}},
			"player_hp": 60.0, "run_xp": 0, "run_ink": 0, "run_dp": 0, "rooms_completed": 0,
			"run_cards": [], "route_history": [], "route_entries": [], "chest_cards": [], "unique_collected": [], "initial_card": {"room_type": 1, "origin_id": ""},
		},
		"run_xp": 20, "run_ink": 8, "run_dp": 3, "run_cards": ["Porta Batalha"], "defeats": 1,
		"route_history": ["Sala 3 Batalha"], "route_entries": [], "shop_by_room": {}, "player_hp": 42.0,
	}
	var encoded: Dictionary = RunSaveScript.make_block(source)
	_runner.assert_true(RunSaveScript.validate(encoded), "Bloco valido carrega")
	_runner.assert_eq(RunSaveScript.decode(encoded), encoded, "Bloco preserva o estado serializado")
	encoded["version"] = RunSaveScript.VERSION + 1
	_runner.assert_true(RunSaveScript.decode(encoded).is_empty(), "Versao desconhecida e ignorada")
	var malformed: Dictionary = RunSaveScript.make_block(source)
	malformed["version"] = 1.5
	_runner.assert_true(not RunSaveScript.validate(malformed), "Versao fracionaria e recusada")
	malformed = RunSaveScript.make_block(source)
	malformed["route_entries"] = [42]
	_runner.assert_true(not RunSaveScript.validate(malformed), "Entrada de rota com formato invalido e recusada")
	malformed = RunSaveScript.make_block(source)
	malformed["route_entries"] = {}
	_runner.assert_true(not RunSaveScript.validate(malformed), "Objeto em vez de array de rotas e recusado")
	malformed = RunSaveScript.make_block(source)
	malformed["legacy_open_parts"] = ["Memoria", "Destino"]
	_runner.assert_true(RunSaveScript.validate(malformed), "Lista valida de partes legadas e aceita")
	malformed["legacy_open_parts"] = ["Parte Desconhecida"]
	_runner.assert_true(not RunSaveScript.validate(malformed), "Parte legada desconhecida e recusada")
	malformed["legacy_open_parts"] = ["Memoria", "Memoria"]
	_runner.assert_true(not RunSaveScript.validate(malformed), "Parte legada duplicada e recusada")
	malformed["legacy_open_parts"] = "Memoria"
	_runner.assert_true(not RunSaveScript.validate(malformed), "Campo legado fora de lista e recusado")
	var profile_for_legacy: ProfileScript = ProfileScript.new_default(BalanceScript.new())
	profile_for_legacy.ink_wallet = 23
	var legacy_profile_data: Dictionary = profile_for_legacy.to_dict()
	malformed = RunSaveScript.make_block(source)
	malformed["legacy_open_parts"] = ["Parte Desconhecida"]
	legacy_profile_data["book_run"] = malformed
	var invalid_legacy_profile: ProfileScript = ProfileScript.from_dict(legacy_profile_data)
	_runner.assert_true(invalid_legacy_profile != null and invalid_legacy_profile.book_run.is_empty(), "Parte legada invalida descarta so book_run")
	_runner.assert_eq(invalid_legacy_profile.ink_wallet, 23, "Parte legada invalida preserva perfil permanente")
	malformed = RunSaveScript.make_block(source)
	malformed.erase("run_cards")
	_runner.assert_true(not RunSaveScript.validate(malformed), "Campo obrigatorio ausente e recusado")
	malformed = RunSaveScript.make_block(source)
	malformed["rooms"][6].erase("room_type")
	_runner.assert_true(not RunSaveScript.validate(malformed), "Sala sem tipo e recusada")
	malformed = RunSaveScript.make_block(source)
	malformed["checkpoint"]["entry_room"] = 99
	_runner.assert_true(not RunSaveScript.validate(malformed), "Checkpoint aponta apenas para sala existente")
	var profile: ProfileScript = ProfileScript.new_default(BalanceScript.new())
	var profile_data: Dictionary = profile.to_dict()
	malformed = RunSaveScript.make_block(source)
	malformed["rooms"].erase(3)
	profile_data["book_run"] = malformed
	var missing_room: ProfileScript = ProfileScript.from_dict(profile_data)
	_runner.assert_true(missing_room != null and missing_room.book_run.is_empty(), "Continuar descarta tentativa cujo mapa principal perdeu uma sala")
	profile_data = profile.to_dict()
	malformed = RunSaveScript.make_block(source)
	malformed["checkpoint"]["rooms"][3] = []
	profile_data["book_run"] = malformed
	var malformed_checkpoint: ProfileScript = ProfileScript.from_dict(profile_data)
	_runner.assert_true(malformed_checkpoint != null and malformed_checkpoint.book_run.is_empty(), "Continuar descarta checkpoint com registro de sala malformado")
	profile.ink_wallet = 23
	profile_data = profile.to_dict()
	malformed = RunSaveScript.make_block(source)
	malformed["rooms"].erase(3)
	malformed["rooms"]["01"] = malformed["rooms"][1].duplicate(true)
	profile_data["book_run"] = malformed
	var duplicate_id: ProfileScript = ProfileScript.from_dict(profile_data)
	_runner.assert_true(duplicate_id != null and duplicate_id.book_run.is_empty(), "Continuar descarta mapa com ID normalizado duplicado")
	_runner.assert_eq(duplicate_id.ink_wallet, 23, "Mapa duplicado nao descarta o perfil permanente")


func test_profile_ignores_invalid_book_run_without_losing_permanent_data() -> void:
	var profile: ProfileScript = ProfileScript.new_default(BalanceScript.new())
	profile.ink_wallet = 23
	var data: Dictionary = profile.to_dict()
	data["book_run"] = {"version": 999}
	var migrated: ProfileScript = ProfileScript.from_dict(data)
	_runner.assert_true(migrated != null, "Save com bloco de tentativa ruim continua valido")
	_runner.assert_eq(migrated.ink_wallet, 23, "Tinta permanente continua")
	_runner.assert_true(migrated.book_run.is_empty(), "Bloco invalido e descartado")
	data["book_run"] = {"version": 1, "route_entries": [42]}
	var bad_route: ProfileScript = ProfileScript.from_dict(data)
	_runner.assert_true(bad_route != null, "Rota corrompida nao invalida o perfil")
	_runner.assert_eq(bad_route.ink_wallet, 23, "Perfil com rota corrompida preserva Tinta")
	_runner.assert_true(bad_route.book_run.is_empty(), "Bloco com rota corrompida e descartado")
	data.erase("book_run")
	var legacy: ProfileScript = ProfileScript.from_dict(data)
	_runner.assert_true(legacy != null and legacy.book_run.is_empty(), "Save legado sem bloco continua valido")
