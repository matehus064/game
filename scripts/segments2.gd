extends "res://scripts/segments.gd"
## Construtores de segmentos (parte 2): os desafios de habilidade.
## Como em Hollow Knight, cada obstáculo é um "portão" que pede uma habilidade:
##   poço de parede -> wall jump, vala com espinhos -> pogo, vão largo -> dash,
##   vala com voadores / orbes -> pogo encadeado ou arpão, vão com âncoras -> arpão.
## Cada habilidade nasce numa versão de ENSINO segura (p.teach: sem espinhos no
## fundo, cair é grátis, moedas mostram o caminho) antes de virar um teste.


## Ponto de entrada: constrói o segmento descrito pelo plano.
func build(c, p: Dictionary) -> void:
	if p.kind == "shaft" and L.cy < L.Y_MIN + 350.0:
		p.kind = "stairs"  # sem espaço para subir: troca por escadinha descendo
	match p.kind:
		"warmup": seg_warmup(c, p)
		"walkers": seg_walkers(c, p)
		"spikes": seg_spikes(c, p)
		"rhythm": seg_rhythm(c, p)
		"stairs": seg_stairs(c, p)
		"dash": seg_dash(c, p)
		"pogo": seg_pogo(c, p)
		"shaft": seg_shaft(c, p)
		"orbs": seg_orbs(c, p)
		"flyers": seg_flyers(c, p)
		"grapple": seg_grapple(c, p)
		"rest": seg_rest(c, p)
		_: seg_warmup(c, p)


## Poço com paredes: sobe-se alternando wall jumps. A parede esquerda tem uma
## abertura embaixo para entrar. Moedas em zigue-zague guiam o jogador.
func seg_shaft(c, p: Dictionary) -> void:
	var d: float = p.d
	var h: int = 4 if p.teach else di(6, 9, d)
	var gap: int = L.rng.randi_range(2, 3)
	L.cx += float(gap) * T
	var x0: float = L.cx
	var xl := x0 + 3.0 * T                      # parede esquerda
	var xr := xl + 5.0 * T                      # face da parede direita (poço de 4 tiles)
	var cy: float = L.cy
	var y_top := cy - float(h) * T
	L._solid(c, Rect2(x0, cy, xr - x0, L.FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, cy)
	var left_top := y_top - 2.0 * T
	var left_bottom := cy - 3.0 * T             # 3 tiles livres para entrar
	L._solid(c, Rect2(xl, left_top, T, left_bottom - left_top))
	var w := landing_width(p, 5, 8)
	L._solid(c, Rect2(xr, y_top, w, float(h) * T + L.FLOOR_THICK))
	note_gap(c, "plain", gap, 0)
	# zigue-zague de moedas: mostra de que lado pular em cada altura
	var steps := h - 1
	var span := (float(h) - 1.6) * T
	for i in steps:
		var yy := cy - 1.2 * T - span * float(i) / float(maxi(1, steps - 1))
		var xx := (xl + 1.6 * T) if i % 2 == 0 else (xr - 0.6 * T)
		L._add_pickup(c, "coin", Vector2(xx, yy))
	layer_on_landing(c, p, xr, y_top, w)
	L.cx = xr + w
	L.cy = y_top


## Pogo. Ensino: um orbe flutuante sobre um vão curto (sem espinhos, cair é
## grátis). Depois: vala com espinhos no fundo, onde se quica nos espinhos.
func seg_pogo(c, p: Dictionary) -> void:
	if p.teach:
		_orb_teach(c, p)
	else:
		_pit(c, p)


func _orb_teach(c, p: Dictionary) -> void:
	var gap := 8
	L.cx += float(gap) * T
	var x0 := L.cx - float(gap) * T
	var mid := x0 + float(gap) * T * 0.5
	L._add_enemy(c, "orb", Vector2(mid, L.cy + 0.5 * T), 0.0, 0.0)
	L._add_pickup(c, "coin", Vector2(mid, L.cy - 2.2 * T))
	L._add_pickup(c, "coin", Vector2(mid, L.cy - 3.4 * T))
	var w := landing_width(p, 6, 8)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "pogo", gap, 0)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w


func _pit(c, p: Dictionary) -> void:
	var d: float = p.d
	var gap: int = di(8, 13, d)
	var x0: float = L.cx
	var bed_y: float = L.cy + 4.0 * T
	L._solid(c, Rect2(x0, bed_y, float(gap) * T, L.FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, bed_y)
	L._spikes(c, x0, bed_y, float(gap) * T)
	L.cx += float(gap) * T
	var w := landing_width(p, 5, 8)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "pogo", gap, 0)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w


## Vão grande com orbes flutuantes: pogo de orbe em orbe (o dash volta a cada pogo).
func seg_orbs(c, p: Dictionary) -> void:
	var d: float = p.d
	var n := 2 if p.teach else 3
	var gap: int = 13 if p.teach else di(15, 17, d)
	var x0: float = L.cx
	var fr: Array = [0.33, 0.7] if n == 2 else [0.27, 0.55, 0.80]
	for f in fr:
		L._add_enemy(c, "orb", Vector2(x0 + float(gap) * T * float(f), L.cy + 0.5 * T), 0.0, 0.0)
	L.cx += float(gap) * T
	var w := landing_width(p, 6, 8)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "orbs", gap, 0)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w


## Vala larga com voadores: pulo + dash não alcança, então só com pogo nos
## voadores ou arpão neles. Ensino: vão menor, sem espinhos, cair é grátis.
func seg_flyers(c, p: Dictionary) -> void:
	var d: float = p.d
	var gap: int = 12 if p.teach else di(17, 19, d)
	var x0: float = L.cx
	if not p.teach:
		var bed_y: float = L.cy + 9.0 * T
		L._solid(c, Rect2(x0, bed_y, float(gap) * T, L.FLOOR_THICK))
		c.floor_max = maxf(c.floor_max, bed_y)
		L._spikes(c, x0, bed_y, float(gap) * T)
	var fr: Array = [0.35, 0.7] if p.teach else [0.26, 0.53, 0.80]
	var dy: Array = [-6.0, 10.0] if p.teach else [-6.0, 12.0, -4.0]
	for i in fr.size():
		L._add_enemy(c, "flyer", Vector2(x0 + float(gap) * T * float(fr[i]), L.cy + float(dy[i])), 0.0, 0.0)
	L.cx += float(gap) * T
	var w := landing_width(p, 6, 8)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "fly", gap, 0)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w


## Vão enorme com âncoras no ar: arpão em sequência. Ensino: uma âncora num vão
## médio. Mais adiante, 2 ou 3 âncoras e vãos maiores.
func seg_grapple(c, p: Dictionary) -> void:
	var d: float = p.d
	var n := 1 if p.teach else (2 if d < 0.6 else 3)
	var gap: int = 10 if p.teach else (di(11, 14, d) if n == 2 else di(14, 16, d))
	var x0: float = L.cx
	for i in n:
		var f := (float(i) + 1.0) / (float(n) + 1.0)
		var ay: float = L.cy - float(L.rng.randi_range(4, 6)) * T
		L._add_anchor(c, Vector2(x0 + float(gap) * T * f, ay))
	L.cx += float(gap) * T
	L.cy -= float(L.rng.randi_range(-2, 0)) * T
	var w := landing_width(p, 6, 9)
	L._floor(c, L.cx, L.cy, w)
	note_gap(c, "grapple", gap, 0)
	layer_on_landing(c, p, L.cx, L.cy, w)
	L.cx += w
