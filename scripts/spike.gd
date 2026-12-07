extends Node2D
## Fileira de espinhos. A origem é a base (esquerda); os espinhos apontam para cima.
## Machucam ao encostar, mas dá pra fazer pogo neles com ataque para baixo.

const H := 16.0

var width := 64.0


func _ready() -> void:
	add_to_group("spikes")


func get_hit_rect() -> Rect2:
	return Rect2(global_position + Vector2(3.0, -14.0), Vector2(width - 6.0, 14.0))


func _draw() -> void:
	var n := maxi(1, int(round(width / 16.0)))
	var step := width / float(n)
	for i in n:
		var x0 := float(i) * step
		var tri := PackedVector2Array([
			Vector2(x0, 0.0), Vector2(x0 + step * 0.5, -H), Vector2(x0 + step, 0.0),
		])
		draw_colored_polygon(tri, Color(0.85, 0.88, 0.95))
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2]]), Color(0.3, 0.32, 0.4), 1.5)
