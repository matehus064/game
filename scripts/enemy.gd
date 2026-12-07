extends Node2D
## Inimigos simples.
## "walker": patrulha a plataforma, tem 2 de vida.
## "orb": esfera espinhosa flutuante, invulnerável, serve de ponto de pogo.

var kind := "walker"
var hp := 2
var min_x := 0.0
var max_x := 0.0
var dir := 1.0
var home := Vector2.ZERO
var t := 0.0
var dead := false
var flash := 0.0
var half := Vector2(14.0, 14.0)


func _ready() -> void:
	add_to_group("enemies")
	home = position
	t = randf() * 6.0
	dir = 1.0 if randf() < 0.5 else -1.0
	if kind == "orb":
		half = Vector2(15.0, 15.0)
		hp = 999


func _physics_process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta)
	if kind == "walker":
		position.x += dir * 55.0 * delta
		if position.x < min_x:
			position.x = min_x
			dir = 1.0
		elif position.x > max_x:
			position.x = max_x
			dir = -1.0
	else:
		position = home + Vector2(cos(t * 1.2) * 26.0, sin(t * 1.9) * 16.0)
	queue_redraw()


func get_hit_rect() -> Rect2:
	return Rect2(global_position - half, half * 2.0)


func take_hit() -> void:
	flash = 0.12
	if kind == "orb":
		return
	hp -= 1
	if hp <= 0:
		dead = true
		remove_from_group("enemies")
		queue_free()


func _draw() -> void:
	var white := flash > 0.0
	if kind == "walker":
		var body := Color(1.0, 1.0, 1.0) if white else Color(0.75, 0.3, 0.25)
		draw_rect(Rect2(-half, half * 2.0), body)
		draw_rect(Rect2(-half, half * 2.0), Color(0.3, 0.1, 0.1), false, 2.0)
		var eye_x := 5.0 * dir
		draw_circle(Vector2(eye_x - 4.0, -3.0), 3.0, Color.WHITE)
		draw_circle(Vector2(eye_x + 4.0, -3.0), 3.0, Color.WHITE)
		draw_circle(Vector2(eye_x - 4.0 + dir, -3.0), 1.5, Color.BLACK)
		draw_circle(Vector2(eye_x + 4.0 + dir, -3.0), 1.5, Color.BLACK)
	else:
		var col := Color(1.0, 1.0, 1.0) if white else Color(0.85, 0.35, 0.6)
		for i in 8:
			var a := float(i) / 8.0 * TAU + t * 0.8
			draw_line(Vector2.from_angle(a) * 10.0, Vector2.from_angle(a) * 19.0, col, 3.0)
		draw_circle(Vector2.ZERO, 12.0, col)
		draw_circle(Vector2.ZERO, 5.0, Color(0.2, 0.05, 0.12))
