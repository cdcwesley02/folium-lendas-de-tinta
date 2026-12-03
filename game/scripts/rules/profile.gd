class_name Profile
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const DEFAULT_PATH: String = "user://profile.json"
const COMBO_NAMES: Array[String] = ["folium", "atramentum", "tempestas", "finis", "vacuum"]

static var _shared_instance: Profile

var collection: Dictionary = {}
var deck: Dictionary = {}
var discovered_combos: Array[String] = []


static func shared() -> Profile:
	if _shared_instance == null:
		_shared_instance = _load_file(DEFAULT_PATH, null)
	return _shared_instance


static func new_default(balance: BalanceScript) -> Profile:
	var profile: Profile = new()
	profile.deck = _read_counts(balance.get_value("starting_deck"))
	profile.collection = profile.deck.duplicate()
	var extras: Dictionary = balance.get_value("collection.extra")
	for number: String in extras:
		profile.collection[number] = int(profile.collection.get(number, 0)) + int(extras[number])
	return profile


func to_dict() -> Dictionary:
	return {
		"collection": collection.duplicate(),
		"deck": deck.duplicate(),
		"discovered_combos": discovered_combos.duplicate(),
	}


static func from_dict(data: Dictionary) -> Profile:
	var collection_counts: Variant = _read_counts(data.get("collection"))
	var deck_counts: Variant = _read_counts(data.get("deck"))
	var combo_names: Variant = data.get("discovered_combos")
	if collection_counts == null or deck_counts == null or not combo_names is Array:
		return null

	for number: String in deck_counts:
		if deck_counts[number] > collection_counts.get(number, 0):
			return null

	var profile: Profile = new()
	profile.collection = collection_counts
	profile.deck = deck_counts
	for combo_name: Variant in combo_names:
		if not combo_name is String or not profile.discover(combo_name):
			return null
	return profile


func save(path: String = DEFAULT_PATH) -> Error:
	var data: Dictionary = to_dict()
	if from_dict(data) == null:
		return ERR_INVALID_DATA

	var target: String = ProjectSettings.globalize_path(path)
	var temporary: String = "%s.%d.%d.tmp" % [target, OS.get_process_id(), Time.get_ticks_usec()]
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()

	var written: bool = file.store_string(JSON.stringify(data, "", false))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if not written and error == OK:
		error = ERR_FILE_CANT_WRITE
	if error == OK:
		error = DirAccess.rename_absolute(temporary, target)
	if error != OK:
		DirAccess.remove_absolute(temporary)
	return error


static func load(path: String = DEFAULT_PATH, balance: BalanceScript = null) -> Profile:
	return _load_file(path, balance)


static func _load_file(path: String, balance: BalanceScript) -> Profile:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file != null:
		var json: JSON = JSON.new()
		if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
			var profile: Profile = from_dict(json.data)
			if profile != null:
				return profile
	return new_default(balance if balance != null else BalanceScript.new())


static func deck_points(counts: Dictionary, zero_cost: int) -> int:
	var points: int = 0
	for number: String in counts:
		var card: CardScript = CardScript.new(int(number))
		points += card.deck_cost(zero_cost) * int(counts[number])
	return points


func discover(combo_name: String) -> bool:
	if not COMBO_NAMES.has(combo_name) or discovered_combos.has(combo_name):
		return false
	discovered_combos.append(combo_name)
	return true


static func _read_counts(value: Variant) -> Variant:
	if not value is Dictionary:
		return null

	var counts: Dictionary = {}
	for key: Variant in value:
		if not key is String or not key.is_valid_int():
			return null
		var number: int = int(key)
		if number < 0 or number > 9 or str(number) != key:
			return null
		var count: Variant = value[key]
		if not count is int and not count is float:
			return null
		if count is float and (not is_finite(count) or count != floorf(count)):
			return null
		var copies: int = int(count)
		if copies < 0:
			return null
		counts[key] = copies
	return counts
