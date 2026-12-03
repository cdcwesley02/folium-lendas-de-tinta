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
	var expected_deck: Dictionary = _int_counts(_balance.get_value("starting_deck"))
	var expected_collection: Dictionary = expected_deck.duplicate()
	var extras: Dictionary = _balance.get_value("collection.extra")
	for number: String in extras:
		expected_collection[number] += int(extras[number])
	var deck_numbers: Dictionary = _counts_for_ids(profile.deck, profile.collection)
	var collection_numbers: Dictionary = _counts_for_ids(_ids(profile.collection), profile.collection)
	_runner.assert_eq(deck_numbers, expected_deck, "Deck novo usa starting_deck")
	_runner.assert_eq(collection_numbers, expected_collection, "Colecao inclui cartas extras")
	_runner.assert_true(profile.discovered_combos.is_empty(), "Perfil novo nao conhece combos")


func test_save_and_load_keep_the_profile_data() -> void:
	_remove_test_file()
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	_runner.assert_eq(profile.save(TEST_PATH), OK, "Grava perfil inicial")
	profile.collection.append({"id": "test_card", "number": 3})
	profile.deck.append("test_card")
	profile.discover("folium")
	profile.discover("finis")
	profile.level = 4
	profile.xp = 27
	profile.hp_upgrades = 1
	profile.card_point_upgrades = 2
	profile.damage_upgrades = 3
	profile.pending_levels = 1
	profile.ink_wallet = 19
	profile.domo_points = 175
	profile.chapter1_done = true
	profile.ink_puddle = {"room": 2, "x": 120.5, "y": 80.0, "amount": 4}
	_runner.assert_eq(profile.save(TEST_PATH), OK, "Sobrescreve com os dados novos")
	var loaded: ProfileScript = ProfileScript.load(TEST_PATH, _balance)
	_runner.assert_eq(loaded.to_dict(), profile.to_dict(), "Carrega coleção, deck e descobertas")
	_runner.assert_true(loaded.chapter1_done, "Conclusão do Capítulo 1 persiste no perfil")
	_remove_test_file()


func test_old_profile_without_progress_fields_starts_at_level_one() -> void:
	var data: Dictionary = ProfileScript.new_default(_balance).to_dict()
	data.erase("level")
	data.erase("xp")
	data.erase("hp_upgrades")
	data.erase("card_point_upgrades")
	data.erase("damage_upgrades")
	data.erase("pending_levels")
	data.erase("domo_points")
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
	_runner.assert_eq(loaded.domo_points, 0, "Perfil legado comeca com zero DP")
	_runner.assert_eq(loaded.level, 1, "Perfil antigo começa no nível 1")
	_runner.assert_eq(loaded.xp, 0, "Perfil antigo começa sem XP")
	_runner.assert_true(not loaded.chapter1_done, "Perfil legado inicia com Capítulo 1 pendente")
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
	profile.deck.append("missing_card")
	_runner.assert_eq(profile.save(TEST_PATH), ERR_INVALID_DATA, "Deck fora da coleção é recusado")
	_runner.assert_eq(ProfileScript.load(TEST_PATH, _balance).to_dict(), original, "Perfil válido foi preservado")
	_remove_test_file()


func test_discover_and_count_starting_deck_points() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	_runner.assert_true(profile.discover("folium"), "Primeira descoberta")
	_runner.assert_true(not profile.discover("folium"), "Repetir descoberta retorna falso")
	_runner.assert_eq(profile.discovered_combos, ["folium"], "Guarda uma única vez")
	var zero_cost: int = int(_balance.get_value("cards.zero_cost"))
	_runner.assert_eq(ProfileScript.deck_points(profile.deck, zero_cost, profile.collection), 111, "Deck inicial custa 111")
	_runner.assert_eq(ProfileScript.deck_points({"0": 2, "7": 1}, 4), 15, "Custo do zero vem do parâmetro")


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		_runner.assert_eq(DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH)), OK, "Remove arquivo de teste")


func test_legacy_counts_migrate_to_individual_cards_and_save_new_format() -> void:
	var old_data: Dictionary = ProfileScript.new_default(_balance).to_dict()
	var old_collection: Dictionary = _int_counts(_balance.get_value("starting_deck"))
	var old_deck: Dictionary = old_collection.duplicate()
	var extras: Dictionary = _balance.get_value("collection.extra")
	for number: String in extras:
		old_collection[number] += int(extras[number])
	old_data["collection"] = old_collection
	old_data["deck"] = old_deck
	var migrated: ProfileScript = ProfileScript.from_dict(old_data)
	_runner.assert_eq(migrated.collection.size(), 25, "Migra total de cartas sem perdas")
	_runner.assert_eq(_counts_for_ids(_ids(migrated.collection), migrated.collection), old_collection, "Migra os numeros da colecao")
	_runner.assert_eq(_counts_for_ids(migrated.deck, migrated.collection), old_deck, "Migra numeros do deck")
	_runner.assert_true(migrated.to_dict()["collection"] is Array, "Salva colecao no formato novo")
	_runner.assert_true(migrated.to_dict()["deck"] is Array, "Salva deck como ids")
	_remove_test_file()
	_runner.assert_eq(migrated.save(TEST_PATH), OK, "Salva perfil migrado")
	var reloaded: ProfileScript = ProfileScript.load(TEST_PATH, _balance)
	_runner.assert_true(reloaded.to_dict()["collection"] is Array, "Reabre colecao no formato novo")
	_runner.assert_true(reloaded.to_dict()["deck"] is Array, "Reabre deck como ids")
	_remove_test_file()


func _ids(cards: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for card: Dictionary in cards:
		result.append(str(card["id"]))
	return result


func _counts_for_ids(ids: Array[String], cards: Array[Dictionary]) -> Dictionary:
	var result: Dictionary = {}
	for card_id: String in ids:
		for card: Dictionary in cards:
			if card["id"] == card_id:
				var number: String = str(card["number"])
				result[number] = int(result.get(number, 0)) + 1
	return result


func _int_counts(counts: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for number: String in counts:
		result[number] = int(counts[number])
	return result


func test_add_card_skips_existing_nonsequential_id() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	profile.collection[profile.collection.size() - 1]["id"] = "card_000026"
	var new_id: String = profile.add_card(4)
	_runner.assert_eq(new_id, "card_000027", "Novo ID avanca sobre um ID ocupado")
	_runner.assert_true(ProfileScript.from_dict(profile.to_dict()) != null, "Colecao com IDs unicos continua valida")
