extends Node2D

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")

const BODY_RADIUS: float = 22.0

var deck: DeckScript
var move_speed: float
var ai: EnemyAIScript


func _draw() -> void:
	draw_circle(Vector2.ZERO, BODY_RADIUS, Color("#ec9567"))


func step(delta: float, target: Vector2, can_move: bool, can_play: bool) -> CardScript:
	if not can_move:
		return null
	var ready: bool = ai.ready_to_play(delta, deck, can_play)
	if not ai.is_reloading:
		# As duas formas têm a mesma meia-largura.
		var gap: float = maxf(position.distance_to(target) - 2.0 * BODY_RADIUS, 0.0)
		position = position.move_toward(target, minf(move_speed * delta, gap))
	return deck.use_top() if ready else null
