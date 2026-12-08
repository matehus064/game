extends Node2D
## Gerador procedural infinito, da esquerda para a direita.
##
## O mapa é uma sequência de LIÇÕES. Cada lição ensina uma habilidade do
## jogador seguindo a estrutura de Mario / Donkey Kong (introdução, desenvolvimento,
## reviravolta, conclusão) e termina num descanso:
##
##   0 TEACH    : versão segura da mecânica nova (cair não custa vida, moedas guiam)
##   1 DEVELOP  : o mesmo desafio, de verdade
##   2 TWIST    : o desafio + algo que o jogador já conhece (camada no pouso)
##   3 CONCLUDE : zona segura com checkpoint e depois 2 desafios seguidos (gauntlet)
##   4 REST     : alívio: checkpoint, moedas e um coração opcional num lugar arriscado
##
## A dificuldade sobe a cada lição, mas sempre cai no descanso (tensão e alívio).
## Primeiro vem o currículo na ordem abaixo; depois as lições se repetem em
## ordem aleatória, mais difíceis. Os detalhes de cada trecho ficam em
## segments.gd e segments2.gd.

const T := 32.0                      # tamanho de um "tile" em pixels
const FLOOR_THICK := 14.0 * T
const Y_MIN := -500.0                # limites de altura para o mapa não fugir
const Y_MAX := 900.0
const FALL_MARGIN := 380.0           # quanto se cai abaixo do chão antes de voltar

const ChunkScript := preload("res://scripts/chunk.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const SpikeScript := preload("res://scripts/spike.gd")
const AnchorScript := preload("res://scripts/anchor.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const CheckpointScript := preload("res://scripts/checkpoint.gd")
const SegmentsScript := preload("res://scripts/segments2.gd")

## Ordem em que as habilidades são ensinadas (uma por lição).
const CURRICULUM := [
	"warmup", "walkers", "spikes", "dash", "pogo",
	"shaft", "rhythm", "flyers", "orbs", "grapple",
]
## Mecânicas que podem aparecer como "parceiro" na reviravolta.
const PARTNERS := ["walkers", "spikes", "rhythm", "flyers"]

var seed_value := 0
var target: Node2D = null
var spawn_point := Vector2.ZERO
var kill_y := 2000.0

var rng := RandomNumberGenerator.new()
var cx := 0.0                        # onde o próximo segmento começa (x)
var cy := 600.0                      # altura do topo do chão atual
var chunks: Array = []
var segs

# Planejador de lições
var lesson := -1
var beat := 4                        # 4 = descanso feito: a próxima chamada abre outra lição
var focus := ""
var partner := ""
var first_time := false
var lesson_d := 0.1
var unlocked: Array = []
var queue: Array = []
var segment_count := 0


func _ready() -> void:
	rng.seed = seed_value
	segs = SegmentsScript.new(self)

	var c = _new_chunk()
	c.min_x = -6.0 * T
	c.kind = "start"
	_floor(c, -6.0 * T, cy, 14.0 * T)
	cx = 8.0 * T
	c.max_x = cx
	chunks.append(c)
	spawn_point = Vector2(2.0 * T, cy - 24.0)
	_update_kill_y()

	var guard := 0
	while cx < 2600.0 and guard < 120:  # guard: nunca trava se um segmento falhar
		_generate_chunk()
		guard += 1


func _process(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var px := target.global_position.x
	var guard := 0
	while cx < px + 2600.0 and guard < 12:
		_generate_chunk()
		guard += 1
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


func _spikes(c, x: float, y_top: float, w: float, period: float = 0.0, phase: float = 0.0) -> void:
	var s = SpikeScript.new()
	s.width = w
	s.period = period
	s.phase = phase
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


func _add_pickup(c, kind: String, pos: Vector2) -> void:
	var p = PickupScript.new()
	p.kind = kind
	p.position = pos
	c.add_child(p)


func _add_checkpoint(c, pos: Vector2) -> void:
	var k = CheckpointScript.new()
	k.position = pos
	c.add_child(k)


func _update_kill_y() -> void:
	var m := -INF
	for c in chunks:
		m = maxf(m, c.floor_max)
	kill_y = m + FALL_MARGIN


## Altura abaixo da qual o jogador "caiu" naquele x (curta: voltar é quase instantâneo).
func fall_limit(x: float) -> float:
	var lim := -INF
	for c in chunks:
		if x >= c.min_x - 2.0 and x <= c.max_x + 2.0:
			lim = maxf(lim, c.floor_max + FALL_MARGIN)
	return lim if lim > -INF else kill_y


## Em trechos de ensino, cair só devolve o jogador ao último chão, sem perder vida.
func is_free_fall(x: float) -> bool:
	for c in chunks:
		if c.free_fall and x >= c.min_x and x <= c.max_x:
			return true
	return false


## Sobe (positivo) ou desce (negativo) em tiles; corrige se o mapa fugir da faixa.
func _bias_rise(rise: int) -> int:
	if cy < Y_MIN:
		return -rng.randi_range(2, 4)
	if cy > Y_MAX:
		return rng.randi_range(1, 2)
	return rise


# ------------------------------------------------------------- planejador

func _plan(kind: String, teach: bool, d: float, twist: bool = false, part: String = "") -> Dictionary:
	return {
		"kind": kind, "teach": teach, "d": clampf(d, 0.0, 1.0),
		"twist": twist, "partner": part,
	}


func _start_lesson() -> void:
	lesson += 1
	beat = 0
	if lesson < CURRICULUM.size():
		focus = CURRICULUM[lesson]
		first_time = true
	else:
		var options: Array = unlocked.duplicate()
		options.erase(focus)  # não repete a lição anterior em seguida
		focus = options[rng.randi_range(0, options.size() - 1)]
		first_time = false
	if not unlocked.has(focus):
		unlocked.append(focus)
	var options_p: Array = []
	for u in unlocked:
		if PARTNERS.has(u) and u != focus:
			options_p.append(u)
	partner = "" if options_p.is_empty() else options_p[rng.randi_range(0, options_p.size() - 1)]
	# dificuldade base da lição: sobe devagar, mas cada descanso "zera" a tensão
	lesson_d = clampf(0.08 + 0.075 * float(lesson), 0.08, 0.85)


## Devolve os segmentos do próximo "beat" da lição atual.
func _plan_beat() -> Array:
	if beat >= 4:
		_start_lesson()
	var plans: Array = []
	var d_teach := lesson_d * 0.4 if first_time else lesson_d * 0.7
	match beat:
		0:
			if focus == "shaft" and cy < Y_MIN + 450.0:
				# o poço precisa de altura: desce antes de ensinar
				var down := _plan("stairs", false, 0.3)
				down["down"] = true
				plans.append(down)
			plans.append(_plan(focus, first_time, d_teach))
		1:
			if focus == "warmup":
				plans.append(_plan("stairs", first_time, lesson_d))  # pulos de precisão
			else:
				plans.append(_plan(focus, false, lesson_d))
		2:
			plans.append(_plan(focus, false, lesson_d + 0.1, true, partner))
		3:
			# zona segura com checkpoint perto do perigo, depois o gauntlet
			plans.append({"kind": "rest", "teach": false, "d": 0.0, "twist": false,
					"partner": "", "prep": true, "reward": false, "heart": false})
			plans.append(_plan(focus, false, lesson_d + 0.25))
			plans.append(_plan(focus, false, lesson_d + 0.3, rng.randf() < 0.5, partner))
		_:
			plans.append({"kind": "rest", "teach": false, "d": lesson_d, "twist": false,
					"partner": "", "prep": false, "reward": true,
					"heart": lesson % 2 == 1 or rng.randf() < 0.4})
	beat += 1
	return plans


# ------------------------------------------------------------- geração

func _generate_chunk() -> void:
	if queue.is_empty():
		queue = _plan_beat()
	var p: Dictionary = queue.pop_front()
	var c = _new_chunk()
	c.min_x = cx
	c.teach = p.teach
	c.free_fall = p.teach
	segs.build(c, p)
	c.kind = p.kind
	c.max_x = cx
	c.queue_redraw()
	chunks.append(c)
	segment_count += 1
	_update_kill_y()
