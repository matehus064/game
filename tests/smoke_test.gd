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
	_test_generation()
	await _test_harpoon("anchor")
	await _test_harpoon("enemy")
	await _test_harpoon("wall")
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
