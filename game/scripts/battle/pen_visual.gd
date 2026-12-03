extends Node2D

var pen_color: Color = Color.WHITE
var ink_color: Color = Color.BLACK
var splash_count: int = 0
var splash_seconds: float = 0.0
var shake_seconds: float = 0.25
var _splash_elapsed: float = 0.0
var _shake_elapsed: float = 0.0
var _shake_active: bool = false
var _base_rotation: float = 0.0
var _splashes: Array[Polygon2D] = []
var _splash_velocities: Array[Vector2] = []
var _pen: Polygon2D


func _init() -> void:
	_pen = Polygon2D.new()
	_pen.name = "Quill"
	_pen.polygon = PackedVector2Array([
		Vector2(2.0, -2.0), Vector2(23.0, -1.3), Vector2(40.0, 0.0),
		Vector2(23.0, 1.3), Vector2(2.0, 2.0), Vector2(-1.0, 0.0),
	])
	add_child(_pen)


func configure(balance: RefCounted, strike_seconds: float) -> void:
	pen_color = Color(str(balance.get_value("pen.color")))
	ink_color = Color(str(balance.get_value("pen.ink_color")))
	splash_count = int(balance.get_value("pen.splash_count"))
	splash_seconds = float(balance.get_value("pen.splash_seconds"))
	shake_seconds = maxf(strike_seconds, 0.001)
	_pen.color = pen_color


func point_toward(direction: Vector2) -> void:
	if direction.length_squared() <= 0.0:
		return
	_base_rotation = direction.angle()
	if not _shake_active:
		_pen.rotation = _base_rotation


func set_pose(pen_position: Vector2, direction: Vector2) -> void:
	_pen.position = pen_position
	point_toward(direction)


func strike(direction: Vector2) -> void:
	point_toward(direction)
	_shake_active = true
	_shake_elapsed = 0.0
	_clear_splashes()
	_splash_elapsed = 0.0
	var side: Vector2 = Vector2(-direction.y, direction.x)
	for index: int in range(splash_count):
		var splash: Polygon2D = Polygon2D.new()
		splash.name = "InkSplash%d" % index
		splash.polygon = PackedVector2Array([
			Vector2(0.0, -2.5), Vector2(1.7, -1.7), Vector2(2.5, 0.0),
			Vector2(1.7, 1.7), Vector2(0.0, 2.5), Vector2(-1.7, 1.7),
			Vector2(-2.5, 0.0), Vector2(-1.7, -1.7),
		])
		splash.color = ink_color
		var spread: float = (float(index) - float(splash_count - 1) * 0.5) * 4.0
		splash.position = _pen.position + direction * 23.0 + side * spread
		add_child(splash)
		_splashes.append(splash)
		_splash_velocities.append(direction * 54.0 + side * (float(index % 2) * 2.0 - 1.0) * 12.0)


func advance_effects(delta: float) -> void:
	if not _splashes.is_empty():
		_splash_elapsed += maxf(delta, 0.0)
		if _splash_elapsed >= splash_seconds:
			_clear_splashes()
		else:
			var progress: float = _splash_elapsed / splash_seconds
			for index: int in range(_splashes.size()):
				var splash: Polygon2D = _splashes[index]
				splash.position += _splash_velocities[index] * maxf(delta, 0.0)
				splash.modulate.a = 1.0 - progress
	if _shake_active:
		_shake_elapsed = minf(_shake_elapsed + maxf(delta, 0.0), shake_seconds)
		var progress: float = _shake_elapsed / shake_seconds
		_pen.rotation = _base_rotation + sin(progress * TAU * 2.0) * 0.12 * (1.0 - progress)
		if _shake_elapsed >= shake_seconds:
			_shake_active = false
			_pen.rotation = _base_rotation


func splash_node_count() -> int:
	return _splashes.size()


func _process(delta: float) -> void:
	advance_effects(delta)


func _clear_splashes() -> void:
	for splash: Polygon2D in _splashes:
		remove_child(splash)
		splash.free()
	_splashes.clear()
	_splash_velocities.clear()
