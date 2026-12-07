extends CharacterBody2D
## Jogador: movimentação inspirada em Hollow Knight / Silksong.
## Corrida, pulo variável, coyote time, buffer, wall cling + wall jump,
## dash (1 no ar até tocar chão/parede/pogo/arpão), arpão e pogo.

enum State { NORMAL, DASH, HARPOON }

# --- Ajustes de movimento (mexa à vontade para acertar o "feeling") ---
const RUN_SPEED := 300.0
const GROUND_ACCEL := 2800.0
const GROUND_DECEL := 3400.0
const AIR_ACCEL := 1900.0
const AIR_DECEL := 800.0
const GRAVITY := 1900.0
const FALL_MULT := 1.25
const MAX_FALL := 920.0
const JUMP_SPEED := 640.0          # altura do pulo ≈ 108 px
const JUMP_CUT := 0.45             # soltar o botão corta o pulo
const COYOTE := 0.09
const JUMP_BUFFER := 0.12
const WALL_COYOTE := 0.10
const WALL_SLIDE_SPEED := 110.0
const WALL_JUMP_X := 340.0
const WALL_JUMP_Y := 600.0
const WALL_LOCK := 0.16            # tempo sem controle horizontal após wall jump
const DASH_SPEED := 760.0
const DASH_TIME := 0.17
const DASH_COOLDOWN := 0.22
const POGO_SPEED := 600.0
const ATTACK_TIME := 0.15
const ATTACK_COOLDOWN := 0.32
const HARPOON_RANGE := 420.0
const HARPOON_SPEED := 1150.0
const HARPOON_COOLDOWN := 0.25
const HARPOON_CONE := 1.2          # radianos (≈ 69°) em volta da direção mirada

var level  # referência ao mapa (level.gd), usada para o limite de queda
var state := State.NORMAL
var facing := 1

var max_hp := 5
var hp := 5
var deaths := 0
var best_x := 0.0

var coyote_t := 0.0
var buffer_t := 0.0
var wall_coyote_t := 0.0
var last_wall_dir := 0
var wall_lock_t := 0.0
var is_jumping := false
var wall_sliding := false
var air_dash_ready := true

var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1

var attack_t := 0.0
var attack_cd := 0.0
var attack_dir := Vector2.RIGHT
var attack_hits: Array = []

var harpoon_cd := 0.0
var harpoon_phase := 0
var harpoon_t := 0.0
var harpoon_target: Node2D = null
var rope_end := Vector2.ZERO
var whiff_t := 0.0
var whiff_dir := Vector2.RIGHT

var invuln := 0.0
var stun_t := 0.0
var last_safe := Vector2.ZERO
var safe_t := 0.0

var shake := 0.0
var cam: Camera2D
var cam_off := Vector2.ZERO
var trail: Array = []
var anim_t := 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22.0, 34.0)
	shape.shape = rect
	add_child(shape)

	up_direction = Vector2.UP
	floor_snap_length = 8.0

	cam = Camera2D.new()
	cam.zoom = Vector2(1.25, 1.25)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	add_child(cam)
	cam.make_current()

	last_safe = position
	add_to_group("player")


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	match state:
		State.NORMAL:
			_state_normal(delta)
		State.DASH:
			_state_dash(delta)
		State.HARPOON:
			_state_harpoon(delta)
	_update_attack()
	_update_safe_spot(delta)
	_check_hazards()
	_update_camera(delta)
	_update_trail(delta)
	best_x = maxf(best_x, global_position.x)
	queue_redraw()


func _tick_timers(delta: float) -> void:
	coyote_t = maxf(0.0, coyote_t - delta)
	buffer_t = maxf(0.0, buffer_t - delta)
	wall_coyote_t = maxf(0.0, wall_coyote_t - delta)
	wall_lock_t = maxf(0.0, wall_lock_t - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	attack_t = maxf(0.0, attack_t - delta)
	harpoon_cd = maxf(0.0, harpoon_cd - delta)
	whiff_t = maxf(0.0, whiff_t - delta)
	invuln = maxf(0.0, invuln - delta)
	stun_t = maxf(0.0, stun_t - delta)
	anim_t += delta
	if Input.is_action_just_pressed("jump") and stun_t <= 0.0:
		buffer_t = JUMP_BUFFER


# ---------------------------------------------------------------- NORMAL

func _state_normal(delta: float) -> void:
	var can_act := stun_t <= 0.0
	var ix := Input.get_axis("move_left", "move_right") if can_act else 0.0
	var iy := Input.get_axis("move_up", "move_down") if can_act else 0.0
	var on_floor := is_on_floor()

	if on_floor:
		coyote_t = COYOTE
		air_dash_ready = true
		is_jumping = false

	# Parede
	var wall_dir := 0
	if not on_floor and is_on_wall():
		wall_dir = -int(signf(get_wall_normal().x))
	if wall_dir != 0:
		last_wall_dir = wall_dir
		wall_coyote_t = WALL_COYOTE
	wall_sliding = (
		wall_dir != 0
		and int(signf(ix)) == wall_dir
		and velocity.y >= 0.0
		and wall_lock_t <= 0.0
	)
	if wall_sliding:
		air_dash_ready = true

	if ix != 0.0 and wall_lock_t <= 0.0:
		facing = int(signf(ix))

	# Horizontal
	if wall_lock_t <= 0.0:
		var target_v := ix * RUN_SPEED
		var accel := 0.0
		if on_floor:
			accel = GROUND_ACCEL if ix != 0.0 else GROUND_DECEL
		else:
			accel = AIR_ACCEL if ix != 0.0 else AIR_DECEL
		if ix != 0.0 and absf(velocity.x) > RUN_SPEED and signf(velocity.x) == signf(ix):
			accel = 500.0  # mantém o embalo do dash / arpão
		elif ix != 0.0 and velocity.x != 0.0 and signf(ix) != signf(velocity.x):
			accel *= 1.6
		velocity.x = move_toward(velocity.x, target_v, accel * delta)

	# Gravidade
	var g := GRAVITY * (FALL_MULT if velocity.y > 0.0 else 1.0)
	velocity.y += g * delta
	var max_fall := WALL_SLIDE_SPEED if wall_sliding else MAX_FALL
	velocity.y = minf(velocity.y, max_fall)

	# Pulo / wall jump
	if buffer_t > 0.0 and can_act:
		if coyote_t > 0.0:
			velocity.y = -JUMP_SPEED
			is_jumping = true
			coyote_t = 0.0
			buffer_t = 0.0
		elif wall_coyote_t > 0.0 and not on_floor:
			velocity = Vector2(-last_wall_dir * WALL_JUMP_X, -WALL_JUMP_Y)
			facing = -last_wall_dir
			wall_lock_t = WALL_LOCK
			is_jumping = true
			wall_coyote_t = 0.0
			buffer_t = 0.0
	if is_jumping and velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		velocity.y *= JUMP_CUT
		is_jumping = false
	if velocity.y >= 0.0:
		is_jumping = false

	# Arpão: mostra qual âncora seria fisgada
	var candidate: Node2D = null
	if can_act and harpoon_cd <= 0.0:
		candidate = _find_harpoon_target(ix, iy)
	for a in get_tree().get_nodes_in_group("anchors"):
		a.targeted = (a == candidate)

	if can_act and Input.is_action_just_pressed("harpoon") and harpoon_cd <= 0.0:
		if candidate != null:
			_start_harpoon(candidate)
			return
		whiff_t = 0.12
		whiff_dir = _aim_dir(ix, iy)
		harpoon_cd = 0.2

	# Dash
	if can_act and Input.is_action_just_pressed("dash") and dash_cd <= 0.0 \
			and (on_floor or air_dash_ready):
		var dash_ix := ix
		if wall_sliding:
			dash_ix = -float(wall_dir)  # na parede, o dash sai para longe dela
		_start_dash(dash_ix)
		return

	# Ataque
	if can_act and Input.is_action_just_pressed("attack") and attack_cd <= 0.0:
		_start_attack(iy)

	move_and_slide()


# ------------------------------------------------------------------ DASH

func _start_dash(ix: float) -> void:
	dash_dir = int(signf(ix)) if ix != 0.0 else facing
	facing = dash_dir
	state = State.DASH
	dash_t = DASH_TIME
	if not is_on_floor():
		air_dash_ready = false
	is_jumping = false
	shake = maxf(shake, 2.0)


func _state_dash(delta: float) -> void:
	dash_t -= delta
	velocity = Vector2(dash_dir * DASH_SPEED, 0.0)
	move_and_slide()

	# Dash + pulo no chão: mantém a velocidade
	if buffer_t > 0.0 and is_on_floor():
		velocity = Vector2(dash_dir * DASH_SPEED * 0.7, -JUMP_SPEED)
		is_jumping = true
		buffer_t = 0.0
		coyote_t = 0.0
		dash_cd = DASH_COOLDOWN
		state = State.NORMAL
		return

	var hit_wall := is_on_wall() and int(signf(-get_wall_normal().x)) == dash_dir
	if dash_t <= 0.0 or hit_wall:
		state = State.NORMAL
		dash_cd = DASH_COOLDOWN
		velocity = Vector2(0.0 if hit_wall else dash_dir * RUN_SPEED * 1.2, 0.0)


# --------------------------------------------------------------- ARPÃO

func _aim_dir(ix: float, iy: float) -> Vector2:
	var ax := ix
	var ay := iy
	if ax == 0.0 and ay == 0.0:
		ax = float(facing)
	if ay == 0.0:
		ay = -0.45  # sem direção vertical: mira levemente para cima
	return Vector2(ax, ay).normalized()


func _find_harpoon_target(ix: float, iy: float) -> Node2D:
	var aim := _aim_dir(ix, iy)
	var space := get_world_2d().direct_space_state
	var best: Node2D = null
	var best_score := INF
	for a in get_tree().get_nodes_in_group("anchors"):
		var to: Vector2 = a.global_position - global_position
		var d := to.length()
		if d > HARPOON_RANGE or d < 40.0:
			continue
		var ang := absf(aim.angle_to(to))
		if ang > HARPOON_CONE:
			continue
		var q := PhysicsRayQueryParameters2D.create(global_position, a.global_position)
		q.exclude = [self]
		if not space.intersect_ray(q).is_empty():
			continue  # parede no caminho
		var score := d * (1.0 + ang * 1.5)
		if score < best_score:
			best_score = score
			best = a
	return best


func _start_harpoon(target: Node2D) -> void:
	for a in get_tree().get_nodes_in_group("anchors"):
		a.targeted = false
	state = State.HARPOON
	harpoon_target = target
	harpoon_phase = 0
	harpoon_t = 0.0
	velocity = Vector2.ZERO
	is_jumping = false
	attack_t = 0.0
	rope_end = global_position


func _state_harpoon(delta: float) -> void:
	if not is_instance_valid(harpoon_target):
		_end_harpoon(Vector2.ZERO, false)
		return
	harpoon_t += delta
	var goal := harpoon_target.global_position

	if harpoon_phase == 0:
		# A corda voa até a âncora
		rope_end = rope_end.move_toward(goal, 4200.0 * delta)
		velocity = Vector2.ZERO
		if rope_end.distance_to(goal) < 1.0:
			harpoon_phase = 1
			shake = maxf(shake, 3.0)
		return

	var to := goal - global_position
	var dist := to.length()
	if dist < 24.0 or harpoon_t > 1.2:
		_end_harpoon(to.normalized() if dist > 0.001 else Vector2.ZERO, false)
		return

	var dir := to / dist
	rope_end = goal
	if buffer_t > 0.0:
		_end_harpoon(dir, true)  # pulo cancela o arpão
		return

	velocity = dir * HARPOON_SPEED
	move_and_slide()
	if get_slide_collision_count() > 0:
		_end_harpoon(Vector2.ZERO, false)  # bateu em algo sólido


func _end_harpoon(dir: Vector2, jumped: bool) -> void:
	state = State.NORMAL
	harpoon_cd = HARPOON_COOLDOWN
	harpoon_target = null
	air_dash_ready = true
	coyote_t = 0.0
	if jumped:
		velocity = Vector2(dir.x * 480.0, -JUMP_SPEED * 0.9)
		is_jumping = true
		buffer_t = 0.0
	else:
		velocity = dir * 560.0  # embalo ao soltar


# --------------------------------------------------------- ATAQUE / POGO

func _start_attack(iy: float) -> void:
	var dir := Vector2(float(facing), 0.0)
	if iy < -0.5:
		dir = Vector2.UP
	elif iy > 0.5 and not is_on_floor():
		dir = Vector2.DOWN
	attack_dir = dir
	attack_t = ATTACK_TIME
	attack_cd = ATTACK_COOLDOWN
	attack_hits.clear()


func _attack_rect() -> Rect2:
	var center := global_position
	var size := Vector2.ZERO
	if attack_dir == Vector2.UP:
		center += Vector2(0.0, -46.0)
		size = Vector2(54.0, 56.0)
	elif attack_dir == Vector2.DOWN:
		center += Vector2(0.0, 46.0)
		size = Vector2(50.0, 60.0)
	else:
		center += Vector2(attack_dir.x * 44.0, 0.0)
		size = Vector2(70.0, 46.0)
	return Rect2(center - size * 0.5, size)


func _update_attack() -> void:
	if attack_t <= 0.0:
		return
	var r := _attack_rect()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead or attack_hits.has(e):
			continue
		var er: Rect2 = e.get_hit_rect()
		if r.intersects(er):
			attack_hits.append(e)
			e.take_hit()
			_on_attack_connect()
	for s in get_tree().get_nodes_in_group("spikes"):
		if attack_hits.has(s):
			continue
		var sr: Rect2 = s.get_hit_rect()
		if r.intersects(sr):
			attack_hits.append(s)
			_on_attack_connect()


func _on_attack_connect() -> void:
	shake = maxf(shake, 3.0)
	if state != State.NORMAL:
		return
	if attack_dir == Vector2.DOWN:
		# POGO: quica em inimigos e espinhos
		velocity.y = -POGO_SPEED
		air_dash_ready = true
		is_jumping = false
		invuln = maxf(invuln, 0.18)
		attack_t = 0.0
		attack_cd = 0.06
	elif attack_dir.x != 0.0:
		velocity.x = -attack_dir.x * 220.0  # recuo leve


# ------------------------------------------------------- DANO / RESPAWN

func _body_rect() -> Rect2:
	return Rect2(global_position - Vector2(10.0, 16.0), Vector2(20.0, 32.0))


func _check_hazards() -> void:
	if invuln <= 0.0:
		var body := _body_rect()
		for s in get_tree().get_nodes_in_group("spikes"):
			var sr: Rect2 = s.get_hit_rect()
			if body.intersects(sr):
				_hurt(null, true)
				return
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.dead:
				continue
			var er: Rect2 = e.get_hit_rect()
			if body.intersects(er):
				_hurt(e, false)
				return
	if level != null and global_position.y > level.kill_y:
		_hurt(null, true)


func _hurt(source, respawn: bool) -> void:
	hp -= 1
	shake = 8.0
	state = State.NORMAL
	harpoon_target = null
	attack_t = 0.0
	if hp <= 0:
		deaths += 1
		hp = max_hp
		_respawn()
		return
	if respawn:
		_respawn()
		return
	var push := 1.0
	if source != null:
		push = signf(global_position.x - source.global_position.x)
		if push == 0.0:
			push = 1.0
	velocity = Vector2(push * 330.0, -300.0)
	stun_t = 0.22
	invuln = 1.1


func _respawn() -> void:
	global_position = last_safe
	velocity = Vector2.ZERO
	invuln = 1.2
	stun_t = 0.0
	air_dash_ready = true
	if has_method("reset_physics_interpolation"):
		call("reset_physics_interpolation")
	cam.reset_smoothing()


func _update_safe_spot(delta: float) -> void:
	if state == State.NORMAL and is_on_floor() and stun_t <= 0.0:
		safe_t += delta
		if safe_t > 0.2 and _is_safe_spot():
			last_safe = global_position
	else:
		safe_t = 0.0


func _is_safe_spot() -> bool:
	var zone := Rect2(global_position - Vector2(70.0, 60.0), Vector2(140.0, 120.0))
	for s in get_tree().get_nodes_in_group("spikes"):
		var sr: Rect2 = s.get_hit_rect()
		if zone.intersects(sr):
			return false
	for e in get_tree().get_nodes_in_group("enemies"):
		var er: Rect2 = e.get_hit_rect()
		if zone.intersects(er):
			return false
	return true


# ------------------------------------------------------ CÂMERA / VISUAL

func _update_camera(delta: float) -> void:
	var target_off := Vector2(float(facing) * 70.0, 0.0)
	if is_on_floor() and absf(velocity.x) < 10.0:
		target_off.y = Input.get_axis("move_up", "move_down") * 90.0
	cam_off = cam_off.lerp(target_off, 1.0 - exp(-4.0 * delta))
	var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	cam.offset = cam_off + jitter
	shake = maxf(0.0, shake - 40.0 * delta)


func _update_trail(delta: float) -> void:
	for t in trail:
		t["life"] -= delta * 4.0
	trail = trail.filter(func(t): return t["life"] > 0.0)
	if state == State.DASH or state == State.HARPOON:
		trail.append({"pos": global_position, "life": 1.0})


func _draw() -> void:
	# Rastro do dash / arpão
	for t in trail:
		var p: Vector2 = t["pos"] - global_position
		var a: float = t["life"]
		draw_rect(Rect2(p - Vector2(10.0, 16.0), Vector2(20.0, 32.0)), Color(0.75, 0.88, 1.0, a * 0.35))

	# Corda do arpão
	if state == State.HARPOON:
		var end := rope_end - global_position
		draw_line(Vector2.ZERO, end, Color(1.0, 0.85, 0.6), 2.5)
		draw_circle(end, 4.0, Color(1.0, 0.85, 0.6))
	if whiff_t > 0.0:
		var k := 1.0 - whiff_t / 0.12
		draw_line(Vector2.ZERO, whiff_dir * 160.0 * k, Color(1.0, 1.0, 1.0, 0.6), 2.0)

	# Corpo
	var blink := invuln > 0.0 and int(anim_t * 24.0) % 2 == 0
	var alpha := 0.35 if blink else 1.0
	var f := float(facing)
	var lean := clampf(-velocity.x * 0.03, -10.0, 10.0)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-10.0, 17.0), Vector2(10.0, 17.0),
			Vector2(8.0 + lean * 0.3, -4.0), Vector2(-8.0 + lean * 0.3, -4.0),
		]),
		Color(0.78, 0.12, 0.2, alpha)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-6.0, 4.0), Vector2(6.0, 4.0),
			Vector2(lean, 22.0),
		]),
		Color(0.55, 0.08, 0.15, alpha)
	)
	draw_circle(Vector2(0.0, -9.0), 10.0, Color(0.95, 0.95, 1.0, alpha))
	draw_line(Vector2(-4.0, -17.0), Vector2(-8.0, -26.0), Color(0.95, 0.95, 1.0, alpha), 3.0)
	draw_line(Vector2(4.0, -17.0), Vector2(8.0, -26.0), Color(0.95, 0.95, 1.0, alpha), 3.0)
	draw_rect(Rect2(Vector2(f * 3.0 - 4.0, -12.0), Vector2(8.0, 4.0)), Color(0.05, 0.05, 0.08, alpha))

	if wall_sliding:
		var wx := float(last_wall_dir) * 12.0
		draw_line(Vector2(wx, -14.0), Vector2(wx, 16.0), Color(1.0, 1.0, 1.0, 0.5), 2.0)

	# Talho do ataque
	if attack_t > 0.0:
		var k2 := attack_t / ATTACK_TIME
		var ang := attack_dir.angle()
		draw_arc(attack_dir * 14.0, 40.0, ang - 0.95, ang + 0.95, 14, Color(1.0, 1.0, 1.0, k2), 6.0)
		draw_arc(attack_dir * 14.0, 33.0, ang - 0.8, ang + 0.8, 14, Color(0.7, 0.9, 1.0, k2 * 0.8), 3.0)
