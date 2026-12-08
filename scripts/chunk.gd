extends Node2D
## Um pedaço do mapa (um "segmento"). Guarda os retângulos sólidos para
## desenhar e é descartado inteiro quando o jogador já passou longe.

var rects: Array = []
var floor_max := -INF
var min_x := 0.0
var max_x := 0.0
var kind := ""                       # tipo de segmento (para debug e testes)
var teach := false                   # segmento de ensino: cair não machuca
var free_fall := false               # cair aqui só devolve ao último chão, sem dano
var gaps: Array = []                 # vãos criados: {"type", "tiles", "rise"} (testes)


func _draw() -> void:
	for r in rects:
		var rect: Rect2 = r
		draw_rect(rect, Color(0.13, 0.15, 0.23))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5.0)), Color(0.36, 0.62, 0.58))
		draw_rect(rect, Color(0.07, 0.08, 0.13), false, 2.0)
