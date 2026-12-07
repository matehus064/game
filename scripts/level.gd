extends Node2D
## Gerador procedural infinito, da esquerda para a direita.
##
## O mapa é feito de "segmentos". Cada segmento é pensado a partir dos números
## do jogador (pulo ≈ 108 px de altura, alcance ≈ 190 px no plano, dash soma
## ≈ 130 px), então tudo que aparece é possível de atravessar:
##   flat / walker / spikes : plataformas normais (com inimigo ou espinhos)
##   dash    : vão de 7 tiles -> exige dash
##   stairs  : plataformas pequenas subindo/descendo
##   shaft   : poço com paredes -> wall jump para subir
##   pit     : vão de 7-9 tiles com espinhos embaixo -> pogo ou dash
##   orbs    : vão de 12-13 tiles com orbes flutuantes -> pogo
##   grapple : vão de 11-14 tiles com âncoras -> arpão
##   flyers  : vala de 14-16 tiles com inimigos voadores -> só com pogo neles
##             ou arpão (pulo + dash, mesmo correndo, alcança ≈ 12 tiles; o fundo é fundo demais
##             para quicar nos espinhos)

const T := 32.0                      # tamanho de um "tile" em pixels
const FLOOR_THICK := 14.0 * T
const Y_MIN := -500.0                # limites de altura para o mapa não fugir
const Y_MAX := 900.0

const ChunkScript := preload("res://scripts/chunk.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const SpikeScript := preload("res://scripts/spike.gd")
const AnchorScript := preload("res://scripts/anchor.gd")

var seed_value := 0
var target: Node2D = null
var spawn_point := Vector2.ZERO
var kill_y := 2000.0

var rng := RandomNumberGenerator.new()
var cx := 0.0                        # onde o próximo segmento começa (x)
var cy := 600.0                      # altura do topo do chão atual
var segment_count := 0
var last_kind := ""
var chunks: Array = []


func _ready() -> void:
	rng.seed = seed_value

	var c = _new_chunk()
	_floor(c, -6.0 * T, cy, 14.0 * T)
	cx = 8.0 * T
	c.max_x = cx
	chunks.append(c)
	spawn_point = Vector2(2.0 * T, cy - 24.0)
	_update_kill_y()

	while cx < 2600.0:
		_generate_chunk()


func _process(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var px := target.global_position.x
	while cx < px + 2600.0:
		_generate_chunk()
	var culled := false
	while chunks.size() > 3 and chunks[0].max_x < px - 1800.0:
		var old = chunks.pop_front()
		old.queue_free()
		culled = true
	if culled:
		_update_kill_y()


# ------------------------------------------------------------ utilidades

func _new_chunk():
	var c = ChunkScript.new()
	add_child(c)
	return c


func _solid(c, r: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	shape.shape = rs
	body.position = r.position + r.size * 0.5
	body.add_child(shape)
	c.add_child(body)
	c.rects.append(r)


func _floor(c, x: float, y: float, w: float) -> void:
	_solid(c, Rect2(x, y, w, FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, y)


func _slab(c, x: float, y: float, w: float) -> void:
	_solid(c, Rect2(x, y, w, T))
	c.floor_max = maxf(c.floor_max, y)


func _spikes(c, x: float, y_top: float, w: float) -> void:
	var s = SpikeScript.new()
	s.width = w
	s.position = Vector2(x, y_top)
	c.add_child(s)


func _add_enemy(c, kind: String, pos: Vector2, min_x: float, max_x: float) -> void:
	var e = EnemyScript.new()
	e.kind = kind
	e.position = pos
	e.min_x = min_x
	e.max_x = max_x
	c.add_child(e)


func _add_anchor(c, pos: Vector2) -> void:
	var a = AnchorScript.new()
	a.position = pos
	c.add_child(a)


func _update_kill_y() -> void:
	var m := -INF
	for c in chunks:
		m = maxf(m, c.floor_max)
	kill_y = m + 700.0


## Sobe (positivo) ou desce (negativo) em tiles; corrige se o mapa fugir da faixa.
func _bias_rise(rise: int) -> int:
	if cy < Y_MIN:
		return -rng.randi_range(2, 4)
	if cy > Y_MAX:
		return rng.randi_range(1, 2)
	return rise


# ------------------------------------------------------------- geração

func _generate_chunk() -> void:
	var c = _new_chunk()
	var kind := _pick_kind()
	match kind:
		"walker": _seg_walker(c)
		"spikes": _seg_spikes(c)
		"dash": _seg_dash(c)
		"stairs": _seg_stairs(c)
		"shaft": _seg_shaft(c)
		"pit": _seg_pit(c)
		"orbs": _seg_orbs(c)
		"flyers": _seg_flyers(c)
		"grapple": _seg_grapple(c)
		_: _seg_flat(c)
	last_kind = kind
	c.max_x = cx
	c.queue_redraw()
	chunks.append(c)
	segment_count += 1
	_update_kill_y()


func _pick_kind() -> String:
	var n := segment_count
	if n >= 3 and cy > Y_MAX - 150.0:
		return "shaft" if rng.randf() < 0.5 else "stairs"

	var table: Array = [["flat", 3.0], ["walker", 2.5], ["spikes", 1.5]]
	if n >= 2:
		table.append(["dash", 2.0])
	if n >= 3:
		table.append(["stairs", 1.5])
	if n >= 4 and cy > Y_MIN + 350.0:
		table.append(["shaft", 2.0])
	if n >= 5:
		table.append(["pit", 2.0])
	if n >= 6:
		table.append(["flyers", 2.2])
	if n >= 7:
		table.append(["orbs", 1.8])
	if n >= 8:
		table.append(["grapple", 2.0])

	var total := 0.0
	for e in table:
		total += e[1]
	var roll := rng.randf() * total
	var picked := "flat"
	for e in table:
		roll -= e[1]
		if roll <= 0.0:
			picked = e[0]
			break

	# Evita repetir desafios pesados em sequência
	if picked == last_kind and picked in ["shaft", "pit", "orbs", "flyers", "grapple", "dash"]:
		picked = "flat"
	return picked


func _seg_flat(c) -> void:
	var rise := _bias_rise(rng.randi_range(-3, 2))
	var gap := rng.randi_range(2, 4 if rise > 0 else 5)
	cx += gap * T
	cy -= rise * T
	var w := rng.randi_range(5, 10) * T
	_floor(c, cx, cy, w)
	cx += w


func _seg_walker(c) -> void:
	var rise := _bias_rise(rng.randi_range(-2, 1))
	cx += rng.randi_range(2, 4) * T
	cy -= rise * T
	var w := rng.randi_range(9, 13) * T
	_floor(c, cx, cy, w)
	var count := 1 if w < 11.0 * T else 2
	for i in count:
		var x := cx + w * (float(i) + 0.5) / float(count)
		_add_enemy(c, "walker", Vector2(x, cy - 14.0), cx + 1.5 * T, cx + w - 1.5 * T)
	if segment_count >= 6 and rng.randf() < 0.4:
		# um voador pairando acima da plataforma (dá para fazer pogo nele)
		_add_enemy(c, "flyer", Vector2(cx + w * 0.5, cy - 2.8 * T), 0.0, 0.0)
	cx += w


func _seg_spikes(c) -> void:
	var rise := _bias_rise(rng.randi_range(-2, 1))
	cx += rng.randi_range(2, 4) * T
	cy -= rise * T
	var w_t := rng.randi_range(10, 13)
	var w := w_t * T
	_floor(c, cx, cy, w)
	var sw := rng.randi_range(2, 3)
	var sx := cx + rng.randi_range(3, w_t - 3 - sw) * T
	_spikes(c, sx, cy, sw * T)
	cx += w


func _seg_dash(c) -> void:
	cx += 7.0 * T                              # alcance sem dash ≈ 6 tiles
	cy += rng.randi_range(0, 1) * T
	var w := rng.randi_range(5, 8) * T
	_floor(c, cx, cy, w)
	cx += w


func _seg_stairs(c) -> void:
	var up := cy > Y_MIN + 500.0 and rng.randf() < 0.8
	var n := rng.randi_range(3, 5)
	for i in n:
		cx += rng.randi_range(3, 4) * T
		cy += (-2.0 if up else 2.0) * T
		var w := rng.randi_range(3, 4) * T
		_slab(c, cx, cy, w)
		cx += w


## Poço com parede esquerda alta (com vão embaixo para entrar) e bloco à
## direita. Sobe-se alternando wall jumps entre as duas paredes.
func _seg_shaft(c) -> void:
	var h := rng.randi_range(6, 9)
	var x0 := cx + rng.randi_range(2, 3) * T
	var xl := x0 + 3.0 * T                     # parede esquerda
	var xr := xl + T + 4.0 * T                 # face da parede direita (poço de 4 tiles)
	var y_top := cy - h * T
	_solid(c, Rect2(x0, cy, xr - x0, FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, cy)
	var left_top := y_top - 2.0 * T
	var left_bottom := cy - 3.0 * T            # deixa 3 tiles livres para entrar
	_solid(c, Rect2(xl, left_top, T, left_bottom - left_top))
	var w := rng.randi_range(5, 8) * T
	_solid(c, Rect2(xr, y_top, w, h * T + FLOOR_THICK))
	cx = xr + w
	cy = y_top


## Vão com espinhos no fundo: pogo nos espinhos (ou dash) para atravessar.
func _seg_pit(c) -> void:
	var gap := rng.randi_range(7, 9) * T
	var bed_y := cy + 4.0 * T
	_solid(c, Rect2(cx, bed_y, gap, FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, bed_y)
	_spikes(c, cx, bed_y, gap)
	cx += gap
	var w := rng.randi_range(5, 8) * T
	_floor(c, cx, cy, w)
	cx += w


## Vão grande com orbes: pogo de orbe em orbe (o dash é refeito a cada pogo).
func _seg_orbs(c) -> void:
	var gap := rng.randi_range(12, 13) * T
	_add_enemy(c, "orb", Vector2(cx + 4.5 * T, cy + 0.5 * T), 0.0, 0.0)
	_add_enemy(c, "orb", Vector2(cx + gap - 4.0 * T, cy + 0.5 * T), 0.0, 0.0)
	cx += gap
	var w := rng.randi_range(6, 8) * T
	_floor(c, cx, cy, w)
	cx += w


## Vala larga (14-16 tiles) com 3 voadores no meio. Pulo + dash (mesmo correndo) alcança ≈ 12
## tiles, então só dá para cruzar fazendo pogo nos voadores ou usando o arpão
## neles (o arpão leva até o voador e quica para cima e para frente). O fundo
## de espinhos fica 9 tiles abaixo, fundo demais para quicar nele e voltar.
## Se um voador morrer (3 de vida), ele renasce depois de ~4 s.
func _seg_flyers(c) -> void:
	var gap := rng.randi_range(14, 16) * T
	var bed_y := cy + 9.0 * T
	_solid(c, Rect2(cx, bed_y, gap, FLOOR_THICK))
	c.floor_max = maxf(c.floor_max, bed_y)
	_spikes(c, cx, bed_y, gap)
	var fr: Array[float] = [0.26, 0.53, 0.80]
	var dy: Array[float] = [-6.0, 12.0, -4.0]     # altura em relação ao chão
	for i in 3:
		_add_enemy(c, "flyer", Vector2(cx + gap * fr[i], cy + dy[i]), 0.0, 0.0)
	cx += gap
	var w := rng.randi_range(6, 8) * T
	_floor(c, cx, cy, w)
	cx += w


## Vão enorme com duas âncoras no ar: arpão -> arpão -> chão.
func _seg_grapple(c) -> void:
	var gap := rng.randi_range(11, 14) * T
	_add_anchor(c, Vector2(cx + gap / 3.0, cy - 5.0 * T))
	_add_anchor(c, Vector2(cx + gap * 2.0 / 3.0, cy - 5.0 * T))
	cx += gap
	cy -= rng.randi_range(-2, 0) * T
	var w := rng.randi_range(6, 9) * T
	_floor(c, cx, cy, w)
	cx += w
