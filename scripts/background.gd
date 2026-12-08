extends Node2D
## Fundo com parallax desenhado por código (sem imagens).

var player: Node2D = null
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var vs := get_viewport_rect().size
	var px := 0.0
	var py := 0.0
	if player != null and is_instance_valid(player):
		px = player.global_position.x
		py = player.global_position.y

	# Céu em faixas
	var bands := 14
	for i in bands:
		var k := float(i) / float(bands - 1)
		var col := Color(0.03, 0.04, 0.09).lerp(Color(0.12, 0.10, 0.22), k)
		draw_rect(Rect2(0.0, vs.y * float(i) / float(bands), vs.x, vs.y / float(bands) + 1.0), col)

	# Estrelas
	for i in 70:
		var sx := fposmod(float(i) * 97.3 - px * 0.03, vs.x)
		var sy := fposmod(float(i) * 53.7 - py * 0.02, vs.y * 0.7)
		var tw := 0.5 + 0.5 * sin(t * 1.5 + float(i))
		draw_circle(Vector2(sx, sy), 1.2, Color(1.0, 1.0, 1.0, 0.25 + 0.35 * tw))

	# Silhuetas de montanhas em 3 camadas
	for layer in 3:
		var f := 0.12 + float(layer) * 0.16   # parallax mais forte = mais sensação de velocidade
		var base := vs.y * (0.62 + float(layer) * 0.12)
		var amp := 70.0 - float(layer) * 12.0
		var shade := 0.08 + float(layer) * 0.05
		var col2 := Color(shade * 0.9, shade, shade * 1.6)
		var x := 0.0
		while x < vs.x + 24.0:
			var wx := x + px * f
			var h := amp * (0.55 + 0.45 * sin(wx * 0.011 * float(layer + 1) + float(layer) * 2.0)) \
				+ amp * 0.4 * sin(wx * 0.027 + float(layer))
			var top := base - h - py * f * 0.15
			draw_rect(Rect2(x, top, 24.0, vs.y - top), col2)
			x += 24.0
