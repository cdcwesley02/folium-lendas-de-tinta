class_name Balance
extends RefCounted

const DATA_PATH: String = "res://data/balance.json"

var _data: Dictionary = {}


func _init() -> void:
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir %s: %s" % [DATA_PATH, error_string(FileAccess.get_open_error())])
		return

	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_error("JSON inválido em %s, linha %d: %s" % [DATA_PATH, json.get_error_line(), json.get_error_message()])
		return
	if not json.data is Dictionary:
		push_error("Esperado um objeto JSON em %s." % DATA_PATH)
		return
	_data = json.data


func get_value(path: String) -> Variant:
	var keys: PackedStringArray = path.split(".")
	var parent: Dictionary = _find_parent(keys)
	var key: String = keys[-1]
	if not parent.has(key):
		push_error("Chave de balanceamento inexistente: '%s'." % path)
		return null
	return parent[key]


func has_value(path: String) -> bool:
	var keys: PackedStringArray = path.split(".")
	return _find_parent(keys).has(keys[-1])


func _find_parent(keys: PackedStringArray) -> Dictionary:
	var current: Dictionary = _data
	for index: int in range(keys.size() - 1):
		var child: Variant = current.get(keys[index])
		if not child is Dictionary:
			return {}
		current = child
	return current
