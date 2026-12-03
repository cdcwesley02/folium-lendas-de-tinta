extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const TEST_PATH: String = "user://test_profile.json"

var _runner: SceneTree
var _balance: BalanceScript


func _init(runner: SceneTree) -> void:
	_runner = runner
	_balance = BalanceScript.new()


func test_default_profile_owns_starting_deck_and_extras() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	var counts: Dictionary = _balance.get_value("starting_deck")
	var starting_deck: Dictionary = {}
	for number: String in counts:
		starting_deck[number] = int(counts[number])
	var collection: Dictionary = starting_deck.duplicate()
	collection["6"] += 1
	collection["8"] += 2
	collection["9"] += 2
	_runner.assert_eq(profile.deck, starting_deck, "Deck novo usa starting_deck")
	_runner.assert_eq(profile.collection, collection, "Coleção inclui as cartas extras")
	_runner.assert_true(profile.discovered_combos.is_empty(), "Perfil novo não conhece combos")


func test_save_and_load_keep_the_profile_data() -> void:
	_remove_test_file()
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	_runner.assert_eq(profile.save(TEST_PATH), OK, "Grava perfil inicial")
	profile.collection["3"] += 2
	profile.deck["9"] += 1
	profile.discover("folium")
	profile.discover("finis")
	profile.level = 4
	profile.xp = 27
	profile.hp_upgrades = 1
	profile.card_point_upgrades = 2
	profile.damage_upgrades = 3
	profile.pending_levels = 1
	profile.ink_wallet = 19
	profile.ink_puddle = {"room": 2, "x": 120.5, "y": 80.0, "amount": 4}
	_runner.assert_eq(profile.save(TEST_PATH), OK, "Sobrescreve com os dados novos")
	var loaded: ProfileScript = ProfileScript.load(TEST_PATH, _balance)
	_runner.assert_eq(loaded.to_dict(), profile.to_dict(), "Carrega coleção, deck e descobertas")
	_remove_test_file()


func test_old_profile_without_progress_fields_starts_at_level_one() -> void:
	var data: Dictionary = ProfileScript.new_default(_balance).to_dict()
	data.erase("level")
	data.erase("xp")
	data.erase("hp_upgrades")
	data.erase("card_point_upgrades")
	data.erase("damage_upgrades")
	data.erase("pending_levels")
	var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	_runner.assert_true(file != null, "Pode criar arquivo de perfil legado")
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()
	var loaded: ProfileScript = ProfileScript.load(TEST_PATH, _balance)
	_runner.assert_true(loaded != null, "Perfil antigo continua válido")
	if loaded == null:
		_remove_test_file()
		return
	_runner.assert_eq(loaded.level, 1, "Perfil antigo começa no nível 1")
	_runner.assert_eq(loaded.xp, 0, "Perfil antigo começa sem XP")
	_runner.assert_eq(loaded.hp_upgrades, 0, "Perfil antigo não tem escolhas de HP")
	_runner.assert_eq(loaded.card_point_upgrades, 0, "Perfil antigo não tem escolhas de pontos")
	_runner.assert_eq(loaded.damage_upgrades, 0, "Perfil antigo não tem escolhas de Dano")
	_remove_test_file()


func test_missing_or_corrupt_save_uses_default() -> void:
	_remove_test_file()
	var expected: Dictionary = ProfileScript.new_default(_balance).to_dict()
	_runner.assert_eq(ProfileScript.load(TEST_PATH, _balance).to_dict(), expected, "Arquivo ausente usa padrão")

	for content: String in ["{quebrado", "{\"collection\":{},\"deck\":{\"4\":1},\"discovered_combos\":[]}"]:
		var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
		_runner.assert_true(file != null, "Pode criar a amostra de arquivo corrompido")
		if file == null:
			return
		_runner.assert_true(file.store_string(content), "Pode gravar a amostra")
		file.close()
		_runner.assert_eq(ProfileScript.load(TEST_PATH, _balance).to_dict(), expected, "Arquivo inválido usa padrão")
	_remove_test_file()


func test_invalid_deck_does_not_replace_previous_save() -> void:
	_remove_test_file()
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	var original: Dictionary = profile.to_dict()
	_runner.assert_eq(profile.save(TEST_PATH), OK, "Grava perfil válido")
	profile.deck["3"] = int(profile.collection["3"]) + 1
	_runner.assert_eq(profile.save(TEST_PATH), ERR_INVALID_DATA, "Deck fora da coleção é recusado")
	_runner.assert_eq(ProfileScript.load(TEST_PATH, _balance).to_dict(), original, "Perfil válido foi preservado")
	_remove_test_file()


func test_discover_and_count_starting_deck_points() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	_runner.assert_true(profile.discover("folium"), "Primeira descoberta")
	_runner.assert_true(not profile.discover("folium"), "Repetir descoberta retorna falso")
	_runner.assert_eq(profile.discovered_combos, ["folium"], "Guarda uma única vez")
	var zero_cost: int = int(_balance.get_value("cards.zero_cost"))
	_runner.assert_eq(ProfileScript.deck_points(profile.deck, zero_cost), 111, "Deck inicial custa 111")
	_runner.assert_eq(ProfileScript.deck_points({"0": 2, "7": 1}, 4), 15, "Custo do zero vem do parâmetro")


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		_runner.assert_eq(DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH)), OK, "Remove arquivo de teste")
