extends Node2D

var pen_color: Color = Color.WHITE
var ink_color: Color = Color.BLACK
var splash_count: int = 0
var splash_size: float = 0.0
var splash_speed: float = 0.0
var splash_side_speed: float = 0.0
var splash_spread: float = 0.0
var combo_splash_count: int = 0
var combo_splash_size: float = 0.0
var combo_splash_speed: float = 0.0
var combo_splash_side_speed: float = 0.0
var combo_splash_spread: float = 0.0
var finis_splash_count: int = 0
var finis_splash_size: float = 0.0
var finis_splash_speed: float = 0.0
var finis_splash_side_speed: float = 0.0
var finis_splash_spread: float = 0.0
var splash_seconds: float = 0.0
var shake_seconds: float = 0.25
var _splash_elapsed: float = 0.0
var _shake_elapsed: float = 0.0
var _shake_active: bool = false
var _base_rotation: float = 0.0
var _splashes: Array[Polygon2D] = []
var _splash_velocities: Array[Vector2] = []
var _pen: Polygon2D
var _triple_ink: bool = false
var _finis_spin: bool = false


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
	splash_size = float(balance.get_value("pen.splash_size"))
	splash_speed = float(balance.get_value("pen.splash_speed"))
	splash_side_speed = float(balance.get_value("pen.splash_side_speed"))
	splash_spread = float(balance.get_value("pen.splash_spread"))
	combo_splash_count = int(balance.get_value("pen.combo_splash_count"))
	combo_splash_size = float(balance.get_value("pen.combo_splash_size"))
	combo_splash_speed = float(balance.get_value("pen.combo_splash_speed"))
	combo_splash_side_speed = float(balance.get_value("pen.combo_splash_side_speed"))
	combo_splash_spread = float(balance.get_value("pen.combo_splash_spread"))
	finis_splash_count = int(balance.get_value("pen.finis_splash_count"))
	finis_splash_size = float(balance.get_value("pen.finis_splash_size"))
	finis_splash_speed = float(balance.get_value("pen.finis_splash_speed"))
	finis_splash_side_speed = float(balance.get_value("pen.finis_splash_side_speed"))
	finis_splash_spread = float(balance.get_value("pen.finis_splash_spread"))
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
	_start_strike(direction, splash_count, splash_size, splash_speed, splash_side_speed, splash_spread, false, false)


func combo_strike(direction: Vector2, combo_name: String, is_triple: bool) -> void:
	var is_finis: bool = combo_name == "Finis"
	var count: int = finis_splash_count if is_finis else combo_splash_count
	var size: float = finis_splash_size if is_finis else combo_splash_size
	var speed: float = finis_splash_speed if is_finis else combo_splash_speed
	var side_speed: float = finis_splash_side_speed if is_finis else combo_splash_side_speed
	var spread: float = finis_splash_spread if is_finis else combo_splash_spread
	_start_strike(direction, count, size, speed, side_speed, spread, is_finis, is_triple)


func _start_strike(
	direction: Vector2, amount: int, size: float, speed: float, side_speed: float,
	spread_distance: float, spin: bool, triple_ink: bool
) -> void:
	point_toward(direction)
	_shake_active = true
	_finis_spin = spin
	_triple_ink = triple_ink
	_shake_elapsed = 0.0
	_clear_splashes()
	_splash_elapsed = 0.0
	var side: Vector2 = Vector2(-direction.y, direction.x)
	for index: int in range(amount):
		var splash: Polygon2D = Polygon2D.new()
		splash.name = "InkSplash%d" % index
		splash.polygon = PackedVector2Array([
			Vector2(0.0, -2.5), Vector2(1.7, -1.7), Vector2(2.5, 0.0),
			Vector2(1.7, 1.7), Vector2(0.0, 2.5), Vector2(-1.7, 1.7),
			Vector2(-2.5, 0.0), Vector2(-1.7, -1.7),
		])
		splash.color = ink_color
		var spread: float = (float(index) - float(amount - 1) * 0.5) * spread_distance
		splash.position = _pen.position + direction * 23.0 + side * spread
		splash.scale = Vector2.ONE * (size / 2.5)
		add_child(splash)
		_splashes.append(splash)
		_splash_velocities.append(direction * speed + side * (float(index % 2) * 2.0 - 1.0) * side_speed)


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
				if _triple_ink:
					var glow: float = 0.3 + 0.3 * (0.5 + 0.5 * sin(progress * TAU * 2.0))
					splash.color = ink_color.lerp(Color.WHITE, glow)
	if _shake_active:
		_shake_elapsed = minf(_shake_elapsed + maxf(delta, 0.0), shake_seconds)
		var progress: float = _shake_elapsed / shake_seconds
		var spin_rotation: float = TAU * progress if _finis_spin else 0.0
		_pen.rotation = _base_rotation + spin_rotation + sin(progress * TAU * 2.0) * 0.12 * (1.0 - progress)
		if _shake_elapsed >= shake_seconds:
			_shake_active = false
			_finis_spin = false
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
