extends Node2D
## Ponto de ancoragem do arpão. Brilha mais quando é o alvo atual.

var targeted := false
var t := 0.0


func _ready() -> void:
	add_to_group("anchors")
	t = randf() * 6.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + sin(t * 3.0) * 0.1
	var col := Color(1.0, 0.85, 0.5) if targeted else Color(0.55, 0.85, 1.0)
	draw_arc(Vector2.ZERO, 13.0 * pulse, 0.0, TAU, 24, col, 3.0)
	draw_circle(Vector2.ZERO, 5.0, col)
	if targeted:
		draw_arc(Vector2.ZERO, 20.0 * pulse, 0.0, TAU, 24, Color(col, 0.4), 2.0)
