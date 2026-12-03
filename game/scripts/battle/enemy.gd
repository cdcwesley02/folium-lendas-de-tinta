extends Node2D

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

const BODY_RADIUS: float = 22.0

var deck: DeckScript
var move_speed: float
var ai: EnemyAIScript

# Assim como no Polygon2D do jogador, estes atributos afetam só o desenho.
var offset: Vector2 = Vector2.ZERO:
	set(value):
		offset = value
		queue_redraw()

var color: Color = Color("#ec9567"):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	draw_circle(offset, BODY_RADIUS, color)


func step(delta: float, target: Vector2, stun: StunScript, can_play: bool) -> Array[CardScript]:
	var ready: bool = ai.ready_to_play(delta, deck, can_play, stun)
	if not stun.is_stunned() and not ai.is_reloading:
		# As duas formas têm a mesma meia-largura.
		var gap: float = maxf(position.distance_to(target) - 2.0 * BODY_RADIUS, 0.0)
		position = position.move_toward(target, minf(move_speed * delta, gap))
	if ready:
		return ai.take_play(deck)
	return []
