extends Node2D
## Raiz do jogo: monta mapa, jogador, fundo e HUD. Aperte R para um mapa novo.

const PlayerScript := preload("res://scripts/player.gd")
const LevelScript := preload("res://scripts/level.gd")
const BackgroundScript := preload("res://scripts/background.gd")
const HudScript := preload("res://scripts/hud.gd")


func _ready() -> void:
	start_run(randi())


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		start_run(randi())


func start_run(seed_value: int) -> void:
	for child in get_children():
		child.queue_free()

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)

	var level = LevelScript.new()
	level.seed_value = seed_value
	add_child(level)

	var player = PlayerScript.new()
	player.level = level
	player.position = level.spawn_point
	add_child(player)
	level.target = player

	var bg = BackgroundScript.new()
	bg.player = player
	bg_layer.add_child(bg)

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var hud = HudScript.new()
	hud.player = player
	hud.seed_value = seed_value
	hud_layer.add_child(hud)
