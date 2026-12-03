class_name DoorGesture
extends Control

enum Phase { IDLE, TOUCH, WRITING, TURNING }

var phase: Phase = Phase.IDLE
var visible_text: String = ""
var touch_seconds: float = 0.0
var write_seconds: float = 0.0
var turn_seconds: float = 0.0
var pen_color: Color = Color.WHITE
var ink_color: Color = Color.BLACK
var page_progress: float = 0.0
var writing_width: float = 260.0
var _elapsed: float = 0.0
var _touch_start: Vector2 = Vector2.ZERO
var _touch_target: Vector2 = Vector2.ZERO
var _write_target: Vector2 = Vector2.ZERO
var _full_text: String = ""
var _on_finished: Callable
var _skip_armed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func configure(balance: RefCounted) -> void:
	touch_seconds = float(balance.get_value("door.touch_seconds"))
	write_seconds = float(balance.get_value("door.write_seconds"))
	turn_seconds = float(balance.get_value("door.turn_seconds"))
	pen_color = Color(str(balance.get_value("pen.color")))
	ink_color = Color(str(balance.get_value("pen.ink_color")))


func play_touch(start_position: Vector2, target_position: Vector2, on_panel_ready: Callable) -> void:
	_reset()
	phase = Phase.TOUCH
	_touch_start = start_position
	_touch_target = target_position
	_on_finished = on_panel_ready
	queue_redraw()


func write_and_turn(text: String, target_position: Vector2, on_room_ready: Callable) -> void:
	_reset()
	phase = Phase.WRITING
	_full_text = text
	_write_target = target_position
	_on_finished = on_room_ready
	queue_redraw()


func turn_page(on_room_ready: Callable) -> void:
	_reset()
	phase = Phase.TURNING
	_on_finished = on_room_ready
	queue_redraw()


func is_active() -> bool:
	return phase != Phase.IDLE


func skip() -> void:
	if is_active():
		_finish()


func attack_released() -> void:
	if is_active():
		_skip_armed = true


func attack_pressed() -> bool:
	if not is_active() or not _skip_armed:
		return false
	_skip_armed = false
	skip()
	return true


func cancel() -> void:
	phase = Phase.IDLE
	visible_text = ""
	_full_text = ""
	_on_finished = Callable()
	page_progress = 0.0
	_skip_armed = false
	queue_redraw()


func advance_effects(delta: float) -> void:
	if not is_active():
		return
	_elapsed += maxf(delta, 0.0)
	match phase:
		Phase.TOUCH:
			if _elapsed >= touch_seconds:
				_finish()
				return
		Phase.WRITING:
			var write_progress: float = 1.0 if write_seconds <= 0.0 else minf(_elapsed / write_seconds, 1.0)
			visible_text = _full_text.left(floori(float(_full_text.length()) * write_progress))
			if _elapsed >= write_seconds:
				visible_text = _full_text
				phase = Phase.TURNING
				_elapsed = 0.0
		Phase.TURNING:
			page_progress = 1.0 if turn_seconds <= 0.0 else minf(_elapsed / turn_seconds, 1.0)
			if _elapsed >= turn_seconds:
				_finish()
				return
	queue_redraw()


func _process(delta: float) -> void:
	advance_effects(delta)


func _draw() -> void:
	match phase:
		Phase.TOUCH:
			_draw_touch()
		Phase.WRITING:
			_draw_writing()
		Phase.TURNING:
			_draw_page()
			if should_draw_inscription():
				_draw_writing()


func _draw_touch() -> void:
	var direction: Vector2 = _touch_start.direction_to(_touch_target)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	var progress: float = minf(_elapsed / touch_seconds, 1.0) if touch_seconds > 0.0 else 1.0
	var tip: Vector2 = _touch_start.lerp(_touch_target, progress)
	draw_line(tip - direction * 32.0, tip, pen_color, 5.0, true)
	draw_line(tip - direction * 7.0, tip, ink_color, 3.0, true)
	if progress >= 0.55:
		var drop_progress: float = (progress - 0.55) / 0.45
		draw_circle(_touch_target + Vector2(0.0, 3.0 + drop_progress * 9.0), 4.0, ink_color)


func _draw_writing() -> void:
	if visible_text.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var font_size: int = fitted_font_size(visible_text)
	draw_string(font, _write_target + Vector2(-writing_width * 0.5, 8.0), visible_text, HORIZONTAL_ALIGNMENT_CENTER, writing_width, font_size, ink_color)


func should_draw_inscription() -> bool:
	return phase == Phase.WRITING or (phase == Phase.TURNING and page_progress <= 0.1 and not visible_text.is_empty())


func fitted_font_size(text: String) -> int:
	var preferred_size: int = 24
	var font: Font = ThemeDB.fallback_font
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, preferred_size).x
	if text_width <= writing_width or text_width <= 0.0:
		return preferred_size
	return maxi(floori(float(preferred_size) * writing_width / text_width), 12)


func _draw_page() -> void:
	var page_width: float = size.x * 0.48
	var page_height: float = size.y * 0.84
	var x_scale: float = absf(1.0 - page_progress * 2.0)
	var center: Vector2 = size * 0.5
	draw_set_transform(center, 0.0, Vector2(x_scale, 1.0))
	draw_rect(Rect2(Vector2(-page_width * 0.5, -page_height * 0.5), Vector2(page_width, page_height)), Color("#f0e6ce"))
	draw_rect(Rect2(Vector2(-page_width * 0.5, -page_height * 0.5), Vector2(page_width, page_height)), Color("#987c55"), false, 3.0)
	draw_line(Vector2(0.0, -page_height * 0.5), Vector2(0.0, page_height * 0.5), Color("#c4ad84"), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _finish() -> void:
	var callback: Callable = _on_finished
	phase = Phase.IDLE
	visible_text = ""
	_full_text = ""
	_on_finished = Callable()
	page_progress = 0.0
	_skip_armed = false
	queue_redraw()
	if callback.is_valid():
		callback.call()


func _reset() -> void:
	phase = Phase.IDLE
	_elapsed = 0.0
	visible_text = ""
	_full_text = ""
	_on_finished = Callable()
	page_progress = 0.0
	_skip_armed = false
