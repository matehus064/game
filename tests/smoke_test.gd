extends SceneTree
## Teste de fumaça usado pelo CI (não faz parte do jogo).
## Gera vários mapas e exercita o arpão em bolinha, inimigo voador e parede.
## Rodar: godot --headless --path . --script res://tests/smoke_test.gd

const PlayerScript := preload("res://scripts/player.gd")
const LevelScript := preload("res://scripts/level.gd")
const InputSetupScript := preload("res://scripts/input_setup.gd")

var failures := 0


func _initialize() -> void:
	if not InputMap.has_action("harpoon"):
		root.add_child(InputSetupScript.new())  # registra os controles
	await _test_generation()
	await _test_harpoon("anchor")
	await _test_harpoon("enemy")
	await _test_harpoon("wall")
	await _test_sprint()
	_test_level_design()
	await _test_pickups_and_checkpoints()
	await _test_free_fall()
	await _test_shaft_climb()
	if failures == 0:
		print("SMOKE TEST OK")
	else:
		print("SMOKE TEST FAIL: %d" % failures)
	quit(failures)


func _test_generation() -> void:
	var kinds := {}
	for s in range(1, 12):
		var level = LevelScript.new()
		level.seed_value = s
		root.add_child(level)
		await physics_frame  # espera o _ready do mapa
		for i in 80:
			level._generate_chunk()
		for c in level.chunks:
			for e in c.get_children():
				if e.has_method("take_hit"):
					kinds[e.kind] = true
		level.queue_free()
	print("tipos de inimigo gerados: ", kinds.keys())
	if not kinds.has("flyer"):
		failures += 1
		print("FALHA: nenhum voador foi gerado")


func _fail(msg: String) -> void:
	failures += 1
	if failures <= 80:
		print("FALHA: ", msg)


func _make_world() -> Array:
	var level = LevelScript.new()
	level.seed_value = 1
	root.add_child(level)
	var player = PlayerScript.new()
	player.level = level
	player.position = level.spawn_point
	root.add_child(player)
	level.target = player
	for i in 90:
		await physics_frame  # deixa o jogador cair no chão
	return [level, player]


## Invariantes do level design: vale para 30 mapas diferentes.
func _test_level_design() -> void:
	var cur: Array = LevelScript.CURRICULUM
	var limits := {"dash": 9, "pogo": 13, "orbs": 17, "grapple": 16}
	var kind_count := {}
	for s in range(1, 31):
		var level = LevelScript.new()
		level.seed_value = s
		root.add_child(level)
		for i in 140:
			level._generate_chunk()
		var seen := {}
		var order: Array = []
		var cps: Array = []
		for c in level.chunks:
			var k: String = c.kind
			kind_count[k] = int(kind_count.get(k, 0)) + 1
			var spikes := 0
			var timed := 0
			var cp := 0
			for n in c.get_children():
				if n.is_in_group("spikes"):
					spikes += 1
					if n.period > 0.0:
						timed += 1
				if n.is_in_group("checkpoints"):
					cp += 1
					cps.append(n.global_position.x)
			if k == "rhythm" and timed == 0:
				_fail("seed %d: trecho de ritmo sem espinhos com ritmo" % s)
			# 1) a primeira vez de cada mecânica é um trecho de ensino
			if k != "start" and k != "rest" and not seen.has(k):
				seen[k] = true
				if cur.has(k):
					order.append(k)
				if not c.teach:
					_fail("seed %d: primeira ocorrência de '%s' sem ensino" % [s, k])
			# 2) vãos dentro do alcance do jogador
			for g in c.gaps:
				var t: int = g["tiles"]
				var ty: String = g["type"]
				if ty == "plain":
					if float(t) + maxf(0.0, float(g["rise"])) * 0.5 > 5.0:
						_fail("seed %d: vão plain %d com subida %d" % [s, t, g["rise"]])
				elif ty == "fly":
					if c.teach and t > 12:
						_fail("seed %d: vão de ensino dos voadores grande (%d)" % [s, t])
					if not c.teach and t < 16:
						_fail("seed %d: vala dos voadores curta demais (%d)" % [s, t])
				elif limits.has(ty) and t > int(limits[ty]):
					_fail("seed %d: vão '%s' de %d tiles acima do limite" % [s, ty, t])
			# 3) ensino seguro: sem espinhos nas habilidades de vão
			if c.teach and ["dash", "pogo", "orbs", "flyers", "grapple"].has(k) and spikes > 0:
				_fail("seed %d: trecho de ensino '%s' tem espinhos" % [s, k])
			# 4) todo descanso tem checkpoint
			if k == "rest" and cp == 0:
				_fail("seed %d: descanso sem checkpoint" % s)
			# 5) o mapa não foge da faixa de altura
			if c.floor_max < LevelScript.Y_MIN - 300.0 or c.floor_max > LevelScript.Y_MAX + 700.0:
				_fail("seed %d: trecho '%s' fugiu da faixa (y=%d)" % [s, k, int(c.floor_max)])
		# 6) o currículo aparece na ordem prevista
		var expected: Array = cur.duplicate()
		if order != expected:
			_fail("seed %d: ordem do currículo %s" % [s, str(order)])
		# 7) checkpoints não ficam longe demais uns dos outros
		cps.sort()
		for i in range(1, cps.size()):
			if float(cps[i]) - float(cps[i - 1]) > 5600.0:
				_fail("seed %d: %d px sem checkpoint" % [s, int(float(cps[i]) - float(cps[i - 1]))])
				break
		level.queue_free()
	print("level design: trechos por tipo = ", kind_count)


func _test_pickups_and_checkpoints() -> void:
	var w: Array = await _make_world()
	var level = w[0]
	var player = w[1]
	var chunk = level._new_chunk()
	var p: Vector2 = player.global_position

	level._add_pickup(chunk, "coin", p)
	level._add_pickup(chunk, "coin", p + Vector2(2.0, 0.0))
	await physics_frame
	await physics_frame
	var coins_ok: bool = player.coins == 2

	player.hp = 2
	level._add_pickup(chunk, "heart", p)
	await physics_frame
	await physics_frame
	var heart_ok: bool = player.hp == 3

	var old_max: int = player.max_hp
	player.coins = 24
	level._add_pickup(chunk, "coin", p)
	await physics_frame
	await physics_frame
	var maxhp_ok: bool = player.max_hp == old_max + 1

	player.hp = 1
	level._add_checkpoint(chunk, p + Vector2(0.0, 16.0))
	await physics_frame
	await physics_frame
	var cp_ok: bool = player.hp == player.max_hp and player.checkpoint_pos.distance_to(p) < 60.0

	# sem vida: volta ao checkpoint
	player.global_position = p + Vector2(500.0, -200.0)
	player.hp = 1
	player._hurt(null, false)
	var death_ok: bool = player.global_position.distance_to(player.checkpoint_pos) < 1.0 \
			and player.hp == player.max_hp

	print("coletáveis: moedas=%s coração=%s vida_max=%s checkpoint=%s morte->checkpoint=%s" % [
		coins_ok, heart_ok, maxhp_ok, cp_ok, death_ok])
	if not (coins_ok and heart_ok and maxhp_ok and cp_ok and death_ok):
		_fail("coletáveis/checkpoint não se comportaram como esperado")
	player.queue_free()
	level.queue_free()
	await physics_frame


func _test_free_fall() -> void:
	var w: Array = await _make_world()
	var level = w[0]
	var player = w[1]
	var spawn: Vector2 = level.spawn_point
	var hp0: int = player.hp

	# trecho de ensino: cair não custa vida
	level.chunks[0].free_fall = true
	player.global_position = Vector2(0.0, 3000.0)
	for i in 3:
		await physics_frame
	var free_ok: bool = player.hp == hp0 and player.global_position.y < 1000.0

	# trecho normal: cair custa 1 de vida
	level.chunks[0].free_fall = false
	player.invuln = 0.0
	player.global_position = Vector2(0.0, 3000.0)
	for i in 3:
		await physics_frame
	var cost_ok: bool = player.hp == hp0 - 1 and player.global_position.y < 1000.0

	print("queda: grátis no ensino=%s, custa vida no resto=%s (spawn y=%d)" % [free_ok, cost_ok, int(spawn.y)])
	if not (free_ok and cost_ok):
		_fail("queda grátis/custosa não funcionou")
	player.queue_free()
	level.queue_free()
	await physics_frame


## Diagnóstico: um "robô" tenta subir o poço de parede alternando wall jumps.
func _test_shaft_climb() -> void:
	var w: Array = await _make_world()
	var level = w[0]
	var player = w[1]
	var chunk = level._new_chunk()
	var ground: float = level.cy
	level.cx = level.cx + 400.0
	var plan := {"kind": "shaft", "teach": true, "d": 0.0, "twist": false, "partner": ""}
	level.segs.build(chunk, plan)
	var entry: Rect2 = chunk.rects[0]
	var wall: Rect2 = chunk.rects[1]
	var exit_block: Rect2 = chunk.rects[2]
	var y_top: float = exit_block.position.y
	player.global_position = Vector2(entry.position.x + 40.0, entry.position.y - 24.0)
	player.velocity = Vector2.ZERO
	player.last_safe = player.global_position
	for i in 30:
		await physics_frame

	var dir := 1
	var cool := 0
	var hold := 0
	var jumps := 0
	var done := false
	for i in 1500:
		hold -= 1
		if hold <= 0:
			Input.action_release("jump")  # segura o pulo por um tempo (pulo alto)
		cool -= 1
		var inside: bool = player.global_position.x > wall.position.x + wall.size.x + 8.0
		if inside:
			Input.action_press("move_right" if dir > 0 else "move_left")
			Input.action_release("move_left" if dir > 0 else "move_right")
			if player.is_on_wall() and cool <= 0:
				Input.action_press("jump")
				jumps += 1
				hold = 34
				dir = -dir
				cool = 38
		else:
			Input.action_press("move_right")
			Input.action_release("move_left")
		await physics_frame
		if player.global_position.y < y_top - 10.0 and player.global_position.x > exit_block.position.x:
			done = true
			break
	Input.action_release("jump")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("poço de parede (teach, %d tiles de altura): robô subiu=%s, pulos=%d, x final=%d, y final=%d, topo=%d" % [
		int((entry.position.y - y_top) / 32.0), done, jumps, int(player.global_position.x),
		int(player.global_position.y), int(y_top)])
	if not done:
		_fail("o robô não conseguiu subir o poço de parede")
	player.queue_free()
	level.queue_free()
	await physics_frame


func _test_sprint() -> void:
	var level = LevelScript.new()
	level.seed_value = 1
	root.add_child(level)
	await physics_frame
	# piso plano longe do mapa gerado (sem degraus que parem a corrida)
	var flat = level._new_chunk()
	level._floor(flat, 20000.0, level.cy, 4000.0)
	var player = PlayerScript.new()
	player.level = level
	player.position = Vector2(20100.0, level.cy - 24.0)
	root.add_child(player)
	for i in 90:
		await physics_frame  # deixa o jogador cair no chão

	# Segurando o dash: depois do dash ele deve manter ~SPRINT_SPEED
	Input.action_press("move_right")
	Input.action_press("dash")
	for i in 50:
		await physics_frame
	var held_vx: float = player.velocity.x
	# Soltando o dash: a velocidade volta para ~RUN_SPEED
	Input.action_release("dash")
	for i in 70:
		await physics_frame
	var released_vx: float = player.velocity.x
	Input.action_release("move_right")
	print("corrida: segurando vx=%d, soltando vx=%d" % [int(held_vx), int(released_vx)])
	if held_vx < PlayerScript.RUN_SPEED + 40.0:
		failures += 1
		print("FALHA: segurar o dash não manteve a corrida")
	if released_vx > PlayerScript.RUN_SPEED + 30.0:
		failures += 1
		print("FALHA: soltar o dash não voltou à velocidade normal")

	player.queue_free()
	level.queue_free()
	await physics_frame


func _test_harpoon(kind: String) -> void:
	var level = LevelScript.new()
	level.seed_value = 1
	root.add_child(level)
	var chunk = level._new_chunk()
	var player = PlayerScript.new()
	player.level = level
	player.position = level.spawn_point
	root.add_child(player)
	level.target = player
	for i in 90:
		await physics_frame  # deixa o jogador cair no chão

	var p: Vector2 = player.global_position
	player.facing = 1
	match kind:
		"anchor":
			level._add_anchor(chunk, p + Vector2(150.0, -130.0))
		"enemy":
			level._add_enemy(chunk, "flyer", p + Vector2(160.0, -6.0), 0.0, 0.0)
		"wall":
			level._solid(chunk, Rect2(p.x + 220.0, p.y - 300.0, 32.0, 600.0))
	await physics_frame

	Input.action_press("harpoon")
	var saw := false
	for i in 150:
		await physics_frame
		if i == 2:
			Input.action_release("harpoon")
		if player.state == PlayerScript.State.HARPOON and player.harpoon_kind == kind:
			saw = true
	print("arpão em %s: fisgou=%s, deslocamento x=%d" % [kind, saw, int(player.global_position.x - p.x)])
	if not saw:
		failures += 1
		print("FALHA: o arpão não fisgou (%s)" % kind)

	player.queue_free()
	level.queue_free()
	await physics_frame
