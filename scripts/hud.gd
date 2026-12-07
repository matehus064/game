extends Control
## HUD: vida, dash, distância e dicas de controle.

var player = null
var seed_value := 0
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var font := ThemeDB.fallback_font

	# Vida
	for i in player.max_hp:
		var c := Vector2(36.0 + float(i) * 34.0, 40.0)
		var full: bool = i < player.hp
		draw_circle(c, 12.0, Color(0.95, 0.95, 1.0) if full else Color(0.2, 0.2, 0.28))
		draw_arc(c, 12.0, 0.0, TAU, 20, Color(0.05, 0.05, 0.1), 2.0)

	# Dash disponível
	var dc := Vector2(36.0 + float(player.max_hp) * 34.0 + 14.0, 40.0)
	var dash_ok: bool = player.air_dash_ready
	var dcol := Color(0.6, 0.9, 1.0) if dash_ok else Color(0.2, 0.25, 0.3)
	draw_colored_polygon(PackedVector2Array([
		dc + Vector2(-10.0, 0.0), dc + Vector2(0.0, -10.0),
		dc + Vector2(10.0, 0.0), dc + Vector2(0.0, 10.0),
	]), dcol)

	var dist := int(player.global_position.x / 32.0)
	var best := int(player.best_x / 32.0)
	var info := "Distância: %d m   Recorde: %d m   Mortes: %d   Seed: %d" % [
		dist, best, player.deaths, seed_value
	]
	draw_string(font, Vector2(24.0, 84.0), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 1.0, 1.0, 0.9))

	# Dicas de controle (somem depois de um tempo)
	if t < 25.0:
		var a := clampf((25.0 - t) / 4.0, 0.0, 1.0)
		var col := Color(1.0, 1.0, 1.0, 0.85 * a)
		var lines := [
			"A/D ou setas: mover   |   Espaço/Z: pular (segure para pulo alto)   |   Shift/L: dash (segure = corrida)",
			"X/J: atacar (cima/baixo com as setas)   |   K/E: arpão (sempre para frente)   |   R: novo mapa",
			"No ar: Baixo + atacar em inimigo/espinho = POGO   |   Parede + pular = wall jump",
		]
		for i in lines.size():
			draw_string(font, Vector2(24.0, size.y - 76.0 + float(i) * 24.0), lines[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
