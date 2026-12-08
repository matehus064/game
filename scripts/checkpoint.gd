extends Node2D
## Checkpoint (lampião, como o banco de Hollow Knight).
## Ao encostar: cura toda a vida e vira o ponto de retorno quando a vida acaba.
## Fica perto de trechos difíceis para que tentar de novo seja barato.
## A origem é a base do lampião (o topo do chão).

var active := false
var pulse := 0.0
var t := 0.0


func _ready() -> void:
	add_to_group("checkpoints")


func get_hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(-28.0, -60.0), Vector2(56.0, 60.0))


func activate() -> void:
	active = true
	pulse = 1.0


func touch() -> void:
	pulse = 1.0


func _process(delta: float) -> void:
	t += delta
	pulse = maxf(0.0, pulse - delta * 1.5)
	queue_redraw()


func _draw() -> void:
	var lamp := Color(1.0, 0.85, 0.45) if active else Color(0.4, 0.46, 0.62)
	draw_rect(Rect2(-9.0, -4.0, 18.0, 4.0), Color(0.2, 0.22, 0.3))
	draw_line(Vector2(0.0, -4.0), Vector2(0.0, -44.0), Color(0.3, 0.33, 0.45), 4.0)
	var flick := 1.0 + sin(t * 7.0) * 0.06 if active else 1.0
	if active:
		draw_circle(Vector2(0.0, -50.0), 26.0 * flick, Color(lamp, 0.10))
		draw_circle(Vector2(0.0, -50.0), 17.0 * flick, Color(lamp, 0.18))
	draw_circle(Vector2(0.0, -50.0), 8.0, lamp)
	draw_arc(Vector2(0.0, -50.0), 8.0, 0.0, TAU, 16, Color(0.12, 0.13, 0.2), 2.0)
	if pulse > 0.0:
		draw_arc(Vector2(0.0, -50.0), 10.0 + (1.0 - pulse) * 40.0, 0.0, TAU, 28, Color(lamp, pulse), 3.0)
