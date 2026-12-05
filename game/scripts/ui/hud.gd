extends Control

signal victory_xp_animation_finished


class ComboNameReveal extends RefCounted:
	var full_text: String = ""
	var visible_text: String = ""
	var elapsed: float = 0.0
	var fading: bool = false
	var fade_elapsed: float = 0.0

	func begin(combo_name: String) -> void:
		full_text = combo_name
		visible_text = ""
		elapsed = 0.0
		fading = false
		fade_elapsed = 0.0

	func tick(delta: float, name_seconds: float, fade_seconds: float) -> bool:
		if full_text.is_empty():
			return true
		if fading:
			fade_elapsed += maxf(delta, 0.0)
			return fade_elapsed >= fade_seconds
		elapsed = minf(elapsed + maxf(delta, 0.0), name_seconds)
		var progress: float = 1.0 if name_seconds <= 0.0 else elapsed / name_seconds
		var letters: int = floori(float(full_text.length()) * progress)
		visible_text = full_text.left(clampi(letters, 0, full_text.length()))
		return false

	func finish() -> void:
		visible_text = full_text
		fading = true
		fade_elapsed = 0.0

	func fade_progress(fade_seconds: float) -> float:
		return 1.0 if fade_seconds <= 0.0 else clampf(fade_elapsed / fade_seconds, 0.0, 1.0)

	func clear() -> void:
		full_text = ""
		visible_text = ""
		fading = false


const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const CardSlotsScript = preload("res://scripts/rules/card_slots.gd")
const CardLingerScript = preload("res://scripts/rules/card_linger.gd")
const COMBO_CARD_GAP: float = 8.0
const BOSS_BAR_TOP: float = 12.0
const BOSS_BAR_HEIGHT: float = 58.0
const BOSS_BAR_GAP: float = 8.0
const BOSS_COMBO_NAME_HEIGHT: float = 58.0
const BOSS_COMBO_GROUP_GAP: float = 8.0
const TRIPLE_COLOR: Color = Color(1.0, 0.87, 0.4)
const DISCOVERY_NOTICE_SECONDS: float = 1.5

@onready var _previous: ColorRect = $Carousel/Previous
@onready var _previous_number: Label = $Carousel/Previous/Number
@onready var _top_slot: ColorRect = $Carousel/Top
@onready var _top_number: Label = $Carousel/Top/Number
@onready var _next: ColorRect = $Carousel/Next
@onready var _next_number: Label = $Carousel/Next/Number
@onready var _card_count: Label = $Carousel/CardCount
@onready var _reload: ProgressBar = $Carousel/Reload
@onready var _reload_hint: Label = $Carousel/ReloadHint
@onready var _player_bar: ProgressBar = $PlayerHealth/Bar
@onready var _player_hp: Label = $PlayerHealth/HP
@onready var _enemy_health: Control = $EnemyHealth
@onready var _enemy_name: Label = $EnemyHealth/Name
@onready var _enemy_bar: ProgressBar = $EnemyHealth/Bar
@onready var _enemy_hp: Label = $EnemyHealth/HP
@onready var _enemy_slot: ColorRect = $EnemyDeck
@onready var _player_airborne: ColorRect = $PlayerAirborne
@onready var _enemy_airborne: ColorRect = $EnemyAirborne
@onready var _stored_slots: Array[ColorRect] = [$Carousel/Stored/First, $Carousel/Stored/Second, $Carousel/Stored/Third]
@onready var _combo_airborne: Control = $ComboAirborne
@onready var _combo_cards: Array[ColorRect] = [$ComboAirborne/First, $ComboAirborne/Second, $ComboAirborne/Third]
@onready var _combo_title: Label = $ComboAirborne/Title
@onready var _discovery_notice: Label = $DiscoveryNotice
@onready var _discovery_timer: Timer = $DiscoveryTimer
@onready var _victory_xp: VBoxContainer = $VictoryXP
@onready var _victory_xp_amount: Label = $VictoryXP/Amount
@onready var _victory_xp_progress: ProgressBar = $VictoryXP/Progress
@onready var _victory_xp_status: Label = $VictoryXP/Status
var _victory_ink: Label

var _enemy_combo_airborne: Control
var _enemy_combo_cards: Array[ColorRect] = []
var _enemy_combo_title: Label
var _combo_name_effects: Array[Dictionary] = []
var _boss_mode: bool = false
var _default_enemy_health_layout: Dictionary
var _default_enemy_name_layout: Dictionary
var _default_enemy_hp_layout: Dictionary
var _default_enemy_bar_layout: Dictionary


func _ready() -> void:
	_default_enemy_health_layout = _capture_layout(_enemy_health)
	_default_enemy_name_layout = _capture_layout(_enemy_name)
	_default_enemy_hp_layout = _capture_layout(_enemy_hp)
	_default_enemy_bar_layout = _capture_layout(_enemy_bar)
	_victory_ink = Label.new()
	_victory_ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_ink.add_theme_font_size_override("font_size", 24)
	_victory_xp.add_child(_victory_ink)
	_enemy_combo_airborne = _combo_airborne.duplicate() as Control
	_enemy_combo_airborne.name = "EnemyComboAirborne"
	_combo_airborne.get_parent().add_child(_enemy_combo_airborne)
	_enemy_combo_airborne.visible = false
	_enemy_combo_cards = [
		_enemy_combo_airborne.get_node("First"),
		_enemy_combo_airborne.get_node("Second"),
		_enemy_combo_airborne.get_node("Third"),
	]
	_enemy_combo_title = _enemy_combo_airborne.get_node("Title")


static func boss_bar_rect(viewport_size: Vector2) -> Rect2:
	var bar_width: float = minf(viewport_size.x * 0.5625, maxf(viewport_size.x - 32.0, 0.0))
	return Rect2(Vector2((viewport_size.x - bar_width) * 0.5, BOSS_BAR_TOP), Vector2(bar_width, BOSS_BAR_HEIGHT))


func set_boss_mode(enabled: bool) -> void:
	_boss_mode = enabled
	if not enabled:
		_restore_layout(_enemy_health, _default_enemy_health_layout)
		_restore_layout(_enemy_name, _default_enemy_name_layout)
		_restore_layout(_enemy_hp, _default_enemy_hp_layout)
		_restore_layout(_enemy_bar, _default_enemy_bar_layout)
		_enemy_name.add_theme_font_size_override("font_size", 16)
		_enemy_hp.add_theme_font_size_override("font_size", 16)
		_enemy_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var rect: Rect2 = boss_bar_rect(size)
	_enemy_health.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_enemy_health.position = rect.position
	_enemy_health.size = rect.size
	_enemy_name.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_enemy_name.position = Vector2.ZERO
	_enemy_name.size = Vector2(rect.size.x * 0.5, 22.0)
	_enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_enemy_name.add_theme_font_size_override("font_size", 22)
	_enemy_hp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_enemy_hp.position = Vector2(rect.size.x * 0.5, 0.0)
	_enemy_hp.size = Vector2(rect.size.x * 0.5, 22.0)
	_enemy_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_enemy_hp.add_theme_font_size_override("font_size", 18)
	_enemy_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_enemy_bar.position = Vector2(0.0, 34.0)
	_enemy_bar.size = Vector2(rect.size.x, 22.0)


func _capture_layout(control: Control) -> Dictionary:
	return {
		"anchor_left": control.anchor_left,
		"anchor_top": control.anchor_top,
		"anchor_right": control.anchor_right,
		"anchor_bottom": control.anchor_bottom,
		"offset_left": control.offset_left,
		"offset_top": control.offset_top,
		"offset_right": control.offset_right,
		"offset_bottom": control.offset_bottom,
	}


func _restore_layout(control: Control, layout: Dictionary) -> void:
	control.anchor_left = float(layout["anchor_left"])
	control.anchor_top = float(layout["anchor_top"])
	control.anchor_right = float(layout["anchor_right"])
	control.anchor_bottom = float(layout["anchor_bottom"])
	control.offset_left = float(layout["offset_left"])
	control.offset_top = float(layout["offset_top"])
	control.offset_right = float(layout["offset_right"])
	control.offset_bottom = float(layout["offset_bottom"])


func _process(delta: float) -> void:
	for index: int in range(_combo_name_effects.size() - 1, -1, -1):
		var effect: Dictionary = _combo_name_effects[index]
		var reveal: ComboNameReveal = effect["reveal"]
		var label: Label = effect["label"]
		if reveal.tick(delta, float(effect["name_seconds"]), float(effect["fade_seconds"])):
			label.queue_free()
			_combo_name_effects.remove_at(index)
			continue
		label.text = reveal.visible_text
		var modulate: Color = Color.WHITE
		if bool(effect["is_triple"]):
			var pulse: float = 0.5 + 0.5 * sin(float(effect["pulse_time"]) * TAU * 2.0)
			var ink_color: Color = effect["ink_color"]
			label.add_theme_color_override("font_color", triple_name_color(ink_color, pulse))
			effect["pulse_time"] = float(effect["pulse_time"]) + delta
		if reveal.fading:
			modulate.a = 1.0 - reveal.fade_progress(float(effect["fade_seconds"]))
		label.modulate = modulate


func show_combo_name(
	combo_name: String, is_triple: bool, ink_color: Color, actor_position: Vector2,
	from_enemy: bool, name_seconds: float, fade_seconds: float
) -> void:
	cancel_combo_name(from_enemy)
	var label: Label = Label.new()
	label.name = "EnemyComboName" if from_enemy else "PlayerComboName"
	label.size = Vector2(300.0, 58.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", ink_color)
	label.add_theme_color_override("font_outline_color", Color("#edf0fa"))
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 10
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var minimum_name_y: float = boss_bar_rect(size).end.y + BOSS_BAR_GAP if _boss_mode else 8.0
	var minimum_position: Vector2 = Vector2(8.0, minimum_name_y)
	var maximum_position: Vector2 = size - label.size - Vector2(8.0, 8.0)
	if maximum_position.y < minimum_position.y:
		minimum_position.y = maxf(maximum_position.y, 0.0)
	label.position = (actor_position + Vector2(-150.0, -108.0)).clamp(minimum_position, maximum_position)
	add_child(label)
	var reveal: ComboNameReveal = ComboNameReveal.new()
	reveal.begin(combo_name)
	_combo_name_effects.append({
		"label": label,
		"reveal": reveal,
		"is_triple": is_triple,
		"ink_color": ink_color,
		"from_enemy": from_enemy,
		"name_seconds": name_seconds,
		"fade_seconds": fade_seconds,
		"pulse_time": 0.0,
	})


func finish_combo_name(from_enemy: bool) -> void:
	for effect: Dictionary in _combo_name_effects:
		if bool(effect["from_enemy"]) == from_enemy:
			(effect["reveal"] as ComboNameReveal).finish()


func cancel_combo_name(from_enemy: bool) -> void:
	for index: int in range(_combo_name_effects.size() - 1, -1, -1):
		var effect: Dictionary = _combo_name_effects[index]
		if bool(effect["from_enemy"]) != from_enemy:
			continue
		(effect["reveal"] as ComboNameReveal).clear()
		(effect["label"] as Label).queue_free()
		_combo_name_effects.remove_at(index)


func clear_combo_names() -> void:
	for effect: Dictionary in _combo_name_effects:
		(effect["reveal"] as ComboNameReveal).clear()
		(effect["label"] as Label).queue_free()
	_combo_name_effects.clear()


func combo_name_count() -> int:
	return _combo_name_effects.size()


func combo_name_fading(from_enemy: bool) -> bool:
	for effect: Dictionary in _combo_name_effects:
		if bool(effect["from_enemy"]) == from_enemy:
			return (effect["reveal"] as ComboNameReveal).fading
	return false


static func triple_name_color(ink_color: Color, pulse: float) -> Color:
	return ink_color.lerp(Color.WHITE, 0.3 + 0.5 * clampf(pulse, 0.0, 1.0))


func show_victory_ink(amount: int) -> void:
	_victory_ink.text = "+%d Tinta" % amount


func set_max_hp(player_hp: float, enemy_hp: float) -> void:
	_player_bar.max_value = player_hp
	_enemy_bar.max_value = enemy_hp


func set_enemy_name(enemy_name: String) -> void:
	_enemy_name.text = enemy_name


func show_victory_xp(
	previous_xp: int, starting_threshold: int, current_xp: int, current_threshold: int,
	amount: int, levels_gained: int
) -> void:
	_victory_xp.show()
	_victory_xp_amount.text = "+%d XP" % amount
	_victory_xp_progress.max_value = starting_threshold
	_victory_xp_progress.value = previous_xp
	var animation_target: int = starting_threshold if levels_gained > 0 else current_xp
	_victory_xp_status.text = "XP: %d / %d" % [previous_xp, starting_threshold]
	var tween: Tween = create_tween()
	tween.tween_property(_victory_xp_progress, "value", animation_target, 0.9)
	tween.tween_callback(func() -> void:
		_victory_xp_progress.max_value = current_threshold
		_victory_xp_progress.value = current_xp
		_victory_xp_status.text = "XP: %d / %d" % [current_xp, current_threshold]
		victory_xp_animation_finished.emit()
	)


func show_discovery(combo_name: String) -> void:
	_discovery_notice.text = "Combo descoberto!\n%s" % combo_name
	_discovery_notice.show()
	_discovery_timer.start(DISCOVERY_NOTICE_SECONDS)


func show_deck(deck: DeckScript, reload_progress: float) -> void:
	var previous: CardScript = deck.peek_prev()
	var top: CardScript = deck.top()
	var next: CardScript = deck.peek_next()
	_previous.visible = previous != null
	_previous_number.text = _card_text(previous)
	_top_number.text = "VAZIA" if top == null else _card_text(top)
	_next.visible = next != null
	_next_number.text = _card_text(next)
	_card_count.text = "Cartas: %d" % deck.size()
	_reload_hint.visible = top == null
	_reload.value = reload_progress
	_reload.visible = top == null and reload_progress > 0.0


func show_slots(slots: CardSlotsScript) -> void:
	for index: int in range(_stored_slots.size()):
		var number_label: Label = _stored_slots[index].get_node("Number")
		number_label.text = _card_text(slots.peek(index))


func show_airborne(
	player_cards: Array[CardScript], player_combo: ComboScript.Result, player_progress: float,
	enemy_cards: Array[CardScript], enemy_combo: ComboScript.Result, enemy_progress: float,
	player_linger: CardLingerScript, player_linger_combo: ComboScript.Result,
	enemy_linger: CardLingerScript, enemy_linger_combo: ComboScript.Result
) -> void:
	var displayed_player_cards: Array[CardScript] = player_cards
	var displayed_player_combo: ComboScript.Result = player_combo
	var displayed_player_progress: float = player_progress
	if player_cards.is_empty() and player_linger.is_active():
		displayed_player_cards = player_linger.cards()
		displayed_player_combo = player_linger_combo
		displayed_player_progress = 1.0
	var displayed_enemy_cards: Array[CardScript] = enemy_cards
	var displayed_enemy_combo: ComboScript.Result = enemy_combo
	var displayed_enemy_progress: float = enemy_progress
	if enemy_cards.is_empty() and enemy_linger.is_active():
		displayed_enemy_cards = enemy_linger.cards()
		displayed_enemy_combo = enemy_linger_combo
		displayed_enemy_progress = 1.0
	_show_flying_card(
		displayed_player_cards[0] if displayed_player_cards.size() == 1 else null,
		displayed_player_progress, _player_airborne, _top_slot.size, _slot_center(_top_slot),
		size * Vector2(0.445, 0.4)
	)
	_show_flying_card(
		displayed_enemy_cards[0] if displayed_enemy_cards.size() == 1 else null,
		displayed_enemy_progress, _enemy_airborne, _enemy_slot.size, _slot_center(_enemy_slot),
		size * Vector2(0.555, 0.4)
	)
	_show_combo(
		displayed_player_cards, displayed_player_combo, displayed_player_progress,
		false, _combo_airborne, _combo_cards, _combo_title
	)
	_show_combo(
		displayed_enemy_cards, displayed_enemy_combo, displayed_enemy_progress,
		true, _enemy_combo_airborne, _enemy_combo_cards, _enemy_combo_title
	)
	if _boss_mode:
		_move_combo_below_boss_bar(_combo_airborne, _combo_cards, _combo_title)
		_move_combo_below_boss_bar(_enemy_combo_airborne, _enemy_combo_cards, _enemy_combo_title)


func _move_combo_below_boss_bar(group: Control, cards: Array[ColorRect], title: Label) -> void:
	if not group.visible:
		return
	var bounds: Rect2 = Rect2(title.position, title.size)
	for card: ColorRect in cards:
		if card.visible:
			bounds = bounds.merge(Rect2(card.position, card.size))
	if not bounds.intersects(boss_bar_rect(size)):
		return
	var minimum_combo_y: float = (
		boss_bar_rect(size).end.y + BOSS_BAR_GAP + BOSS_COMBO_NAME_HEIGHT + BOSS_COMBO_GROUP_GAP
	)
	var shift: float = maxf(minimum_combo_y - bounds.position.y, 0.0)
	title.position.y += shift
	for card: ColorRect in cards:
		if card.visible:
			card.position.y += shift


func smear_broken_card(card: CardScript, progress: float) -> void:
	var card_size: Vector2 = _top_slot.size
	var origin: Vector2 = _slot_center(_top_slot)
	var destination: Vector2 = size * Vector2(0.445, 0.4)
	var stain: ColorRect = _player_airborne.duplicate() as ColorRect
	stain.name = "BrokenCardStain"
	stain.size = card_size
	stain.position = origin.lerp(destination, clampf(progress, 0.0, 1.0)) - card_size * 0.5
	stain.visible = true
	stain.color = Color("#211c2b")
	stain.pivot_offset = stain.size * 0.5
	var number: Label = stain.get_node_or_null("Number") as Label
	if number != null:
		number.text = _card_text(card)
		number.modulate = Color("#8c8495")
	add_child(stain)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(stain, "scale", Vector2(1.4, 0.25), 0.2)
	tween.tween_property(stain, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(stain.queue_free)


func _show_combo(
	cards: Array[CardScript], combo: ComboScript.Result, progress: float, from_enemy: bool,
	combo_group: Control, combo_cards: Array[ColorRect], combo_title: Label
) -> void:
	combo_group.visible = combo != null
	if combo == null:
		return

	var destination: Vector2 = size * Vector2(0.66 if from_enemy else 0.34, 0.4)
	var card_color: Color = _enemy_airborne.color if from_enemy else _player_airborne.color
	var card_size: Vector2 = _stored_slots[0].size
	var middle_index: int = floori(ComboScript.CARD_COUNT * 0.5)
	var card_stride: float = card_size.x + COMBO_CARD_GAP
	var enemy_origin: Vector2 = _slot_center(_enemy_slot)
	enemy_origin.x = minf(enemy_origin.x, size.x - card_size.x * 0.5 - card_stride * middle_index)

	for index: int in range(combo_cards.size()):
		var offset: Vector2 = Vector2((index - middle_index) * card_stride, 0.0)
		var origin: Vector2 = enemy_origin + offset if from_enemy else _slot_center(_stored_slots[index])
		var copy: ColorRect = combo_cards[index]
		copy.color = card_color
		_show_flying_card(cards[index], progress, copy, card_size, origin, destination + offset)
	var middle: ColorRect = combo_cards[middle_index]
	combo_title.text = "%s  x%s" % [combo.name, _hp_amount(combo.triple_bonus)] if combo.is_triple else combo.name
	combo_title.modulate = TRIPLE_COLOR if combo.is_triple else Color.WHITE
	combo_title.position = middle.position + Vector2((middle.size.x - combo_title.size.x) * 0.5, -combo_title.size.y)


func _show_flying_card(
	card: CardScript, progress: float, copy: ColorRect, card_size: Vector2, origin: Vector2, destination: Vector2
) -> void:
	copy.visible = card != null
	if card == null:
		return

	copy.size = card_size
	copy.position = origin.lerp(destination, progress) - card_size * 0.5
	var number_label: Label = copy.get_node("Number")
	number_label.text = _card_text(card)


func _slot_center(slot: ColorRect) -> Vector2:
	return slot.get_global_rect().get_center() - global_position


func show_hp(player_hp: float, enemy_hp: float, enemy_position: Vector2) -> void:
	_player_bar.value = player_hp
	_player_hp.text = "HP %s/%s" % [_hp_amount(player_hp), _hp_amount(_player_bar.max_value)]
	_enemy_bar.value = enemy_hp
	_enemy_hp.text = "HP %s/%s" % [_hp_amount(enemy_hp), _hp_amount(_enemy_bar.max_value)]
	if _boss_mode:
		return

	var origin: Vector2 = enemy_position - Vector2(_enemy_health.size.x * 0.5, 112.0)
	_enemy_health.position = origin.clamp(Vector2.ZERO, (size - _enemy_health.size).max(Vector2.ZERO))
	var health_top: float = _enemy_health.position.y
	if _combo_airborne.visible:
		health_top = _combo_clearance(_combo_cards, _combo_title, health_top)
	if _enemy_combo_airborne.visible:
		health_top = _combo_clearance(
			_enemy_combo_cards, _enemy_combo_title, health_top
		)
	_enemy_health.position.y = health_top


func _combo_clearance(cards: Array[ColorRect], title: Label, current_top: float) -> float:
	var combo_bounds: Rect2 = title.get_global_rect()
	combo_bounds = combo_bounds.merge(cards.front().get_global_rect())
	combo_bounds = combo_bounds.merge(cards.back().get_global_rect())
	if not combo_bounds.intersects(_enemy_health.get_global_rect()):
		return current_top
	return minf(
		current_top,
		maxf(combo_bounds.position.y - global_position.y - _enemy_health.size.y - COMBO_CARD_GAP, 0.0)
	)


func _card_text(card: CardScript) -> String:
	if card == null:
		return ""
	return "I" if card.type == CardScript.Type.ITEM else str(card.number)


func _hp_amount(value: float) -> String:
	return str(int(value)) if value == floorf(value) else str(value)
