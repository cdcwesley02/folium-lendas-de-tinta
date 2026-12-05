class_name Profile
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const DEFAULT_PATH: String = "user://profile.json"
const COMBO_NAMES: Array[String] = ["folium", "atramentum", "tempestas", "finis", "vacuum"]

static var _shared_instance: Profile

var collection: Array[Dictionary] = []
var deck: Array[String] = []
var discovered_combos: Array[String] = []
var level: int = 1
var xp: int = 0
var hp_upgrades: int = 0
var card_point_upgrades: int = 0
var damage_upgrades: int = 0
var pending_levels: int = 0
var ink_wallet: int = 0
var ink_puddle: Dictionary = {}
var domo_points: int = 0
var chapter1_done: bool = false
var book_run: Dictionary = {}


static func shared() -> Profile:
	if _shared_instance == null:
		_shared_instance = _load_file(DEFAULT_PATH, null)
	return _shared_instance


static func new_default(balance: BalanceScript) -> Profile:
	var profile: Profile = new()
	profile.collection = _cards_from_counts(_read_counts(balance.get_value("starting_deck")))
	for card: Dictionary in profile.collection:
		profile.deck.append(str(card["id"]))
	var extras: Dictionary = balance.get_value("collection.extra")
	for number: String in extras:
		for _copy: int in range(int(extras[number])):
			profile.collection.append({"id": _next_card_id(profile.collection), "number": int(number)})
	return profile


func to_dict() -> Dictionary:
	return {
		"collection": collection.duplicate(true),
		"deck": deck.duplicate(),
		"discovered_combos": discovered_combos.duplicate(),
		"level": level,
		"xp": xp,
		"hp_upgrades": hp_upgrades,
		"card_point_upgrades": card_point_upgrades,
		"damage_upgrades": damage_upgrades,
		"pending_levels": pending_levels,
		"ink_wallet": ink_wallet,
		"ink_puddle": ink_puddle.duplicate(),
		"domo_points": domo_points,
		"chapter1_done": chapter1_done,
		"book_run": book_run.duplicate(true) if RunSaveScript.validate(book_run) else {},
	}


static func from_dict(data: Dictionary) -> Profile:
	var collection_data: Variant = data.get("collection")
	var deck_data: Variant = data.get("deck")
	var combo_names: Variant = data.get("discovered_combos")
	var level_value: Variant = _read_integer(data.get("level", 1))
	var xp_value: Variant = _read_integer(data.get("xp", 0))
	var hp_upgrades_value: Variant = _read_integer(data.get("hp_upgrades", 0))
	var card_point_upgrades_value: Variant = _read_integer(data.get("card_point_upgrades", 0))
	var damage_upgrades_value: Variant = _read_integer(data.get("damage_upgrades", 0))
	var pending_levels_value: Variant = _read_integer(data.get("pending_levels", 0))
	var ink_wallet_value: Variant = _read_integer(data.get("ink_wallet", 0))
	var puddle_value: Variant = _read_puddle(data.get("ink_puddle", {}))
	var domo_points_value: Variant = _read_integer(data.get("domo_points", 0))
	var chapter1_done_value: Variant = data.get("chapter1_done", false)
	if not combo_names is Array:
		return null
	var collection_cards: Array[Dictionary] = []
	var deck_ids: Array[String] = []
	if collection_data is Dictionary and deck_data is Dictionary:
		var old_collection: Variant = _read_counts(collection_data)
		var old_deck: Variant = _read_counts(deck_data)
		if old_collection == null or old_deck == null:
			return null
		collection_cards = _cards_from_counts(old_collection)
		for number: String in old_deck:
			if int(old_deck[number]) > int(old_collection.get(number, 0)):
				return null
			for index: int in range(int(old_deck[number])):
				deck_ids.append("card_%06d" % (_id_number(collection_cards, number, index)))
	elif collection_data is Array and deck_data is Array:
		collection_cards = _read_cards(collection_data)
		var parsed_deck: Variant = _read_deck_ids(deck_data, collection_cards)
		if collection_cards.is_empty() and not collection_data.is_empty() or parsed_deck == null:
			return null
		deck_ids = parsed_deck
	else:
		return null
	if (
		level_value == null or int(level_value) < 1 or xp_value == null
		or hp_upgrades_value == null or card_point_upgrades_value == null
		or damage_upgrades_value == null or pending_levels_value == null
		or ink_wallet_value == null or puddle_value == null or domo_points_value == null
		or not chapter1_done_value is bool
	):
		return null

	var profile: Profile = new()
	profile.collection = collection_cards
	profile.deck = deck_ids
	profile.level = int(level_value)
	profile.xp = int(xp_value)
	profile.hp_upgrades = int(hp_upgrades_value)
	profile.card_point_upgrades = int(card_point_upgrades_value)
	profile.damage_upgrades = int(damage_upgrades_value)
	profile.pending_levels = int(pending_levels_value)
	profile.ink_wallet = int(ink_wallet_value)
	profile.ink_puddle = puddle_value
	profile.domo_points = int(domo_points_value)
	profile.chapter1_done = chapter1_done_value
	var saved_run: Variant = data.get("book_run", {})
	profile.book_run = RunSaveScript.decode(saved_run)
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


static func deck_points(cards: Variant, zero_cost: int, collection_cards: Array[Dictionary] = []) -> int:
	var points: int = 0
	if cards is Dictionary:
		for number: String in cards:
			points += CardScript.new(int(number)).deck_cost(zero_cost) * int(cards[number])
	else:
		for card_id: String in cards:
			var found: Dictionary = _find_card(collection_cards, card_id)
			if not found.is_empty():
				points += CardScript.new(int(found["number"])).deck_cost(zero_cost)
	return points


static func _cards_from_counts(counts: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for number: String in counts:
		for _copy: int in range(int(counts[number])):
			result.append({"id": _next_card_id(result), "number": int(number)})
	return result


static func _next_card_id(cards: Array[Dictionary]) -> String:
	return "card_%06d" % (cards.size() + 1)


func add_card(number: int) -> String:
	if number < 0 or number > 9:
		return ""
	var next_number: int = collection.size() + 1
	var card_id: String = "card_%06d" % next_number
	while _card_id_exists(card_id):
		next_number += 1
		card_id = "card_%06d" % next_number
	collection.append({"id": card_id, "number": number})
	return card_id


func _card_id_exists(card_id: String) -> bool:
	for card: Dictionary in collection:
		if str(card.get("id", "")) == card_id:
			return true
	return false


static func _id_number(cards: Array[Dictionary], number: String, index: int) -> int:
	var found: int = 0
	for card: Dictionary in cards:
		if int(card["number"]) == int(number):
			if found == index:
				return int(str(card["id"]).trim_prefix("card_"))
			found += 1
	return 0


static func _find_card(cards: Array[Dictionary], card_id: String) -> Dictionary:
	for card: Dictionary in cards:
		if str(card.get("id", "")) == card_id:
			return card
	return {}


static func _read_cards(value: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Dictionary = {}
	for item: Variant in value:
		if not item is Dictionary:
			return []
		var card_id: Variant = item.get("id")
		var number: Variant = _read_integer(item.get("number"))
		if not card_id is String or card_id.is_empty() or ids.has(card_id) or number == null or int(number) > 9:
			return []
		ids[card_id] = true
		result.append({"id": card_id, "number": int(number)})
	return result


static func _read_deck_ids(value: Array, cards: Array[Dictionary]) -> Variant:
	var result: Array[String] = []
	var ids: Dictionary = {}
	for card: Dictionary in cards:
		ids[str(card["id"])] = true
	for item: Variant in value:
		if not item is String or not ids.has(item) or result.has(item):
			return null
		result.append(item)
	return result


func discover(combo_name: String) -> bool:
	if not COMBO_NAMES.has(combo_name) or discovered_combos.has(combo_name):
		return false
	discovered_combos.append(combo_name)
	return true


func max_hp(balance: BalanceScript) -> float:
	var base_hp: float = float(balance.get_value("player.hp_start"))
	var hp_per_level: float = float(balance.get_value("player.hp_per_level"))
	return base_hp + hp_upgrades * hp_per_level


func card_point_limit(balance: BalanceScript) -> int:
	var base_points: int = int(balance.get_value("player.card_points_start"))
	var points_per_level: int = int(balance.get_value("player.card_points_per_level"))
	return base_points + card_point_upgrades * points_per_level


func damage_value(balance: BalanceScript) -> float:
	var base_damage: float = float(balance.get_value("player.damage_start"))
	var damage_per_level: float = float(balance.get_value("player.damage_per_level"))
	return base_damage + damage_upgrades * damage_per_level


static func _read_integer(value: Variant) -> Variant:
	if value == null:
		return null
	if not value is int and not value is float:
		return null
	if value is float and (not is_finite(value) or value != floorf(value)):
		return null
	var integer_value: int = int(value)
	if integer_value < 0:
		return null
	return integer_value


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


static func _read_puddle(value: Variant) -> Variant:
	if not value is Dictionary:
		return null
	if value.is_empty():
		return {}
	var room: Variant = _read_integer(value.get("room"))
	var amount: Variant = _read_integer(value.get("amount"))
	var x: Variant = value.get("x")
	var y: Variant = value.get("y")
	if room == null or int(room) < 1 or amount == null or int(amount) < 1:
		return null
	if (not x is int and not x is float) or (not y is int and not y is float):
		return null
	if not is_finite(float(x)) or not is_finite(float(y)):
		return null
	return {"room": int(room), "amount": int(amount), "x": float(x), "y": float(y)}
