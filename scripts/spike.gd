extends Node2D
## Fileira de espinhos. A origem é a base (esquerda); os espinhos apontam para cima.
## Machucam ao encostar, mas dá pra fazer pogo neles com ataque para baixo.
##
## Espinhos COM RITMO (period > 0) ficam recolhidos e saem num ciclo fixo, como
## as armadilhas de Donkey Kong e Mario. Pouco antes de sair eles tremem em
## laranja (telegrafia), para o jogador ler o padrão e atravessar no tempo certo.
## O relógio é global, então espinhos vizinhos com o mesmo period ficam em
## sincronia (ou defasados de propósito, com phase).

const H := 16.0
const WARN := 0.45                   # segundos de aviso antes de sair

var width := 64.0
var period := 0.0                    # 0 = sempre para fora
var duty := 0.5                      # fração do ciclo em que ficam para fora
var phase := 0.0                     # defasagem em segundos


func _ready() -> void:
	add_to_group("spikes")


func _cycle() -> float:
	return fposmod(float(Time.get_ticks_msec()) / 1000.0 + phase, period)


func is_out() -> bool:
	if period <= 0.0:
		return true
	return _cycle() < period * duty


func is_warning() -> bool:
	if period <= 0.0 or is_out():
		return false
	return _cycle() > period - WARN


func get_hit_rect() -> Rect2:
	if not is_out():
		return Rect2(Vector2(1.0e9, 1.0e9), Vector2.ZERO)  # recolhidos: inofensivos
	return Rect2(global_position + Vector2(3.0, -14.0), Vector2(width - 6.0, 14.0))


func _process(_delta: float) -> void:
	if period > 0.0:
		queue_redraw()


func _draw() -> void:
	var n := maxi(1, int(round(width / 16.0)))
	var step := width / float(n)
	var timed := period > 0.0
	var out := is_out()
	var warn := is_warning()
	var h := H
	var fill := Color(0.85, 0.88, 0.95)
	var edge := Color(0.3, 0.32, 0.4)
	if timed:
		draw_rect(Rect2(0.0, -2.0, width, 4.0), Color(0.32, 0.2, 0.22))
		fill = Color(1.0, 0.45, 0.35)
		edge = Color(0.4, 0.12, 0.12)
		if not out:
			h = 3.0
			fill = Color(0.5, 0.3, 0.3)
			if warn:
				var flick := int(float(Time.get_ticks_msec()) / 55.0) % 2 == 0
				h = 8.0 if flick else 4.0
				fill = Color(1.0, 0.8, 0.35)
	for i in n:
		var x0 := float(i) * step
		var tri := PackedVector2Array([
			Vector2(x0, 0.0), Vector2(x0 + step * 0.5, -h), Vector2(x0 + step, 0.0),
		])
		draw_colored_polygon(tri, fill)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2]]), edge, 1.5)
