extends Node2D
## Coletáveis.
##   "coin"  : fragmento. A cada 25 a vida máxima sobe em 1 (até 8).
##   "heart" : cura 1 de vida.
## Moedas em arco mostram o caminho de um salto (como em Mario e Donkey Kong
## Country) e rotas opcionais arriscadas têm mais moedas e corações.

var kind := "coin"
var collected := false
var t := 0.0


func _ready() -> void:
	add_to_group("pickups")
	t = randf() * 6.0


func get_hit_rect() -> Rect2:
	var r := 11.0 if kind == "coin" else 14.0
	return Rect2(global_position - Vector2(r, r), Vector2(r * 2.0, r * 2.0))


func collect() -> void:
	collected = true
	remove_from_group("pickups")
	queue_free()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if kind == "coin":
		var sx := absf(cos(t * 3.0)) * 0.8 + 0.2
		draw_set_transform(Vector2(0.0, sin(t * 2.5) * 2.5), 0.0, Vector2(sx, 1.0))
		draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.82, 0.3))
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.93, 0.6))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var b := 1.0 + sin(t * 4.0) * 0.08
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(b, b))
		var col := Color(0.95, 0.25, 0.35)
		draw_circle(Vector2(-5.0, -3.0), 6.0, col)
		draw_circle(Vector2(5.0, -3.0), 6.0, col)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-10.5, 0.0), Vector2(10.5, 0.0), Vector2(0.0, 11.0),
		]), col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
