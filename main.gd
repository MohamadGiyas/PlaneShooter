extends Node2D

@export var enemy_scene: PackedScene
@export var boss_scene: PackedScene

@onready var enemies: Node2D = $Enemies
@onready var timer: Timer = $EnemySpawnTimer
@onready var score_label: Label = $UI/ScoreLabel
@onready var stage_label: Label = $UI/StageLabel
@onready var game_over_label: Label = $UI/GameOverLabel
@onready var start_button: Button = $UI/StartButton
@onready var exit_label: Label = $UI/ExitLabel
@onready var enemy_bullets: Node2D = $EnemyBullets
@onready var bgm: AudioStreamPlayer = $BGM

# PLAYER HP
var player_hp_bar: ColorRect

# PAUSE UI
@onready var pause_panel := $UI/PausePanel
@onready var resume_button := $UI/PausePanel/VBoxContainer/ResumeButton
@onready var menu_button := $UI/PausePanel/VBoxContainer/MenuButton

# STATE
var started := false
var is_game_over := false
var is_paused := false
var score := 0
var stage := 1
var boss_spawned := false
var stage_transition := false


# POSISI PLAYER
func position_player_start():
	if has_node("player"):
		var vp := get_viewport_rect().size
		$player.global_position = Vector2(vp.x * 0.5, vp.y - 90)


# RESET GAME
func reset_world():
	for e in enemies.get_children(): e.queue_free()
	for b in $Bullets.get_children(): b.queue_free()
	for eb in enemy_bullets.get_children(): eb.queue_free()


# DIFFICULTY PER STAGE 
func update_difficulty():
	if stage == 1:
		timer.wait_time = 1.4   # Level 1 
	elif stage == 2:
		timer.wait_time = 0.9   # Level 2 
	elif stage >= 3:
		timer.wait_time = 0.6   # Level 3+ 


# START GAME
func start_game():
	if started: return

	started = true
	is_game_over = false
	is_paused = false
	get_tree().paused = false

	score = 0
	stage = 1
	boss_spawned = false
	stage_transition = true

	update_difficulty() # ← TAMBAHAN

	score_label.text = "Score: 0"
	score_label.visible = true

	start_button.visible = false
	game_over_label.visible = false
	exit_label.visible = false
	pause_panel.visible = false

	reset_world()
	position_player_start()

	if has_node("player"):
		var p = $player
		p.visible = true
		p.hp = p.max_hp
		p.set_physics_process(true)
		p.set_process(true)

		if p.has_node("PlayerHP/Bar"):
			player_hp_bar = p.get_node("PlayerHP/Bar")
			player_hp_bar.visible = true
			player_hp_bar.scale.x = 1.0

	timer.stop()
	await _show_stage_text("LEVEL 1")

	if bgm:
		bgm.play()


# READY (MENU MODE)
func _ready():
	add_to_group("game")

	timer.timeout.connect(spawn_enemy)
	timer.stop()

	stage_label.visible = false
	pause_panel.visible = false
	game_over_label.visible = false

	score_label.visible = false
	start_button.visible = true
	exit_label.visible = true

	if has_node("player"):
		$player.visible = false
		$player.set_physics_process(false)
		$player.set_process(false)

	start_button.pressed.connect(start_game)
	exit_label.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_label.gui_input.connect(_on_exit_label_input)

	resume_button.pressed.connect(_resume_game)
	menu_button.pressed.connect(_back_to_menu)


# STAGE TEXT
func _show_stage_text(text: String):
	stage_transition = true
	stage_label.text = text
	stage_label.visible = true

	await get_tree().create_timer(2.0).timeout

	stage_label.visible = false
	stage_transition = false
	timer.start()


# SPAWN ENEMY
func spawn_enemy():
	if not started or is_game_over or boss_spawned or stage_transition:
		return

	var e = enemy_scene.instantiate()
	e.global_position = Vector2(
		randf_range(60, get_viewport_rect().size.x - 60),
		-80
	)

	e.died.connect(func():
		if not is_game_over:
			add_score(1)
	)

	enemies.add_child(e)


# SCORE & STAGE LOGIC
func add_score(amount := 1):
	score += amount
	score_label.text = "Score: %d" % score

	if stage == 1 and score == 10 and not boss_spawned:
		timer.stop()
		await _show_boss_stage(1)

	elif stage == 2 and score == 30 and not boss_spawned:
		timer.stop()
		await _show_boss_stage(2)


# BOSS STAGE TEXT
func _show_boss_stage(level: int):
	stage_transition = true
	stage_label.text = "BOSS %d" % level
	stage_label.visible = true

	await get_tree().create_timer(2.0).timeout

	stage_label.visible = false
	stage_transition = false
	spawn_boss(level)


# SPAWN BOSS
func spawn_boss(level: int):
	if boss_spawned: return

	boss_spawned = true
	timer.stop()

	var boss = boss_scene.instantiate()
	boss.boss_level = level
	add_child(boss)

	boss.global_position = Vector2(
		get_viewport_rect().size.x / 2,
		120
	)

	boss.died.connect(func():
		boss_spawned = false
		stage += 1
		score += 10
		score_label.text = "Score: %d" % score

		update_difficulty() # ← TAMBAHAN
		await _show_stage_text("LEVEL %d" % stage)
	)


# GAME OVER
func game_over():
	if is_game_over: return

	is_game_over = true
	timer.stop()

	game_over_label.visible = true
	exit_label.visible = true
	score_label.visible = false

	if has_node("player"):
		$player.visible = false

	if bgm:
		bgm.stop()


# PLAYER HP CALLBACK
func _on_player_hp_changed(cur, max_hp):
	if player_hp_bar:
		player_hp_bar.scale.x = float(cur) / float(max_hp)

# PAUSE SYSTEM (ESC)
func _input(event):
	if event.is_action_pressed("pause") and started and not is_game_over:
		if is_paused:
			_resume_game()
		else:
			_pause_game()

	if is_game_over and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()

func _pause_game():
	is_paused = true
	get_tree().paused = true
	pause_panel.visible = true

func _resume_game():
	is_paused = false
	get_tree().paused = false
	pause_panel.visible = false

func _back_to_menu():
	get_tree().paused = false
	get_tree().reload_current_scene()


# EXIT
func _on_exit_label_input(event):
	if event is InputEventMouseButton and event.pressed:
		get_tree().quit()
