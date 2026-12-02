extends SceneTree

class ScriptErrorLogger extends Logger:
	var _count: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_script_backtraces: Array[ScriptBacktrace]
	) -> void:
		if error_type == Logger.ERROR_TYPE_SCRIPT:
			_mutex.lock()
			_count += 1
			_mutex.unlock()

	func get_count() -> int:
		_mutex.lock()
		var count: int = _count
		_mutex.unlock()
		return count


const TESTS_DIR: String = "res://tests"

var _test_count: int = 0
var _failure_count: int = 0
var _current_test: String = ""


func _initialize() -> void:
	var logger: ScriptErrorLogger = ScriptErrorLogger.new()
	OS.add_logger(logger)
	var files: PackedStringArray = DirAccess.get_files_at(TESTS_DIR)
	files.sort()
	for filename: String in files:
		if filename.begins_with("test_") and filename.ends_with(".gd"):
			_run_file(filename)
	OS.remove_logger(logger)
	_failure_count += logger.get_count()

	if _test_count == 0:
		_fail("Nenhum teste encontrado em %s." % TESTS_DIR)
	print("%d testes, %d falhas." % [_test_count, _failure_count])
	quit(0 if _failure_count == 0 else 1)


func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_fail("%s (esperado %s, obtido %s)" % [message, str(expected), str(actual)])


func assert_true(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _run_file(filename: String) -> void:
	_current_test = filename
	var script: GDScript = load(TESTS_DIR.path_join(filename)) as GDScript
	if script == null or not script.can_instantiate():
		_fail("Não foi possível carregar o script de testes.")
		return

	var suite: RefCounted = script.new(self)
	if suite == null:
		_fail("Não foi possível instanciar a suíte de testes.")
		return
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			_current_test = "%s::%s" % [filename, method_name]
			_test_count += 1
			suite.call(method_name)
	_current_test = ""


func _fail(message: String) -> void:
	printerr("%s: %s" % [_current_test, message] if not _current_test.is_empty() else message)
	_failure_count += 1
