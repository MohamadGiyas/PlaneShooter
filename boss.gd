extends CharacterBody2D

signal died
signal hp_changed(current, max_hp)

@onready var hp_bar := $BossHP/Bar
@onready var shoot_timer: Timer = $ShootTimer
@onready var hitbox: Area2D = $Hitbox
@onready var shoot_sfx: AudioStreamPlayer = $Shootboss


# BOSS LEVEL (DISET DARI MAIN.GD)
@export var boss_level := 1

# STATS
@export var max_hp := 20
var hp := 20

# SHOOTING
@export var bullet_scene: PackedScene
@export var bullet_speed := 800
@export var shoot_interval := 0.25
@export var shoot_duration := 5.0
@export var rest_duration := 5.0

# MOVEMENT
@export var enter_speed := 120
@export var move_speed := 260

var entered := false
var target_pos := Vector2.ZERO
var shooting := true

# READY
func _ready():
	add_to_group("enemy")

	# BOSS DIFFICULTY BASED ON LEVEL
	if boss_level == 2:
		max_hp = 35
		enter_speed = 180
		move_speed = 380
		shoot_interval = 0.15

	hp = max_hp
	hp_changed.emit(hp, max_hp)

	# HP BAR
	hp_bar.scale.x = 1.0
	hp_bar.visible = true

	# HITBOX
	hitbox.add_to_group("enemy_hitbox")
	hitbox.area_entered.connect(_on_hitbox_entered)

	# SHOOT TIMER
	shoot_timer.wait_time = shoot_interval
	shoot_timer.timeout.connect(_shoot)
	shoot_timer.start()

	_toggle_shooting()

# MOVEMENT
func _physics_process(_delta):
	# MASUK LAYAR
	if not entered:
		velocity = Vector2(0, enter_speed)
		move_and_slide()
		if global_position.y >= 120:
			entered = true
			_pick_new_target()
		return

	# GERAK RANDOM
	var dir = (target_pos - global_position).normalized()
	velocity = dir * move_speed
	move_and_slide()

	if global_position.distance_to(target_pos) < 10:
		_pick_new_target()


func _pick_new_target():
	var vp = get_viewport_rect().size
	target_pos = Vector2(
		randf_range(80, vp.x - 80),
		randf_range(80, 220)
	)

# SHOOT SYSTEM (ON / OFF)
func _toggle_shooting():
	while true:
		shooting = true
		await get_tree().create_timer(shoot_duration).timeout
		shooting = false
		await get_tree().create_timer(rest_duration).timeout

# SHOOT LOGIC
func _shoot():
	if not shooting or bullet_scene == null:
		return

	if shoot_sfx:
		shoot_sfx.play()

	if boss_level == 1:
		_shoot_single()
	else:
		_shoot_spread()


func _shoot_single():
	var b = bullet_scene.instantiate()
	b.global_position = global_position + Vector2(0, 30)
	b.direction = Vector2.DOWN
	b.speed = bullet_speed
	get_tree().current_scene.get_node("EnemyBullets").add_child(b)


func _shoot_spread():
	var dirs = [
		Vector2(-0.5, 1),
		Vector2(0.5, 1)
	]    

	for d in dirs:
		var b = bullet_scene.instantiate()
		b.global_position = global_position + Vector2(0, 30)
		b.direction = d.normalized()
		b.speed = bullet_speed
		get_tree().current_scene.get_node("EnemyBullets").add_child(b)


# DAMAGE
func _on_hitbox_entered(area: Area2D):
	if area.is_in_group("player_bullet"):
		take_damage(1)
		area.queue_free()

func take_damage(amount := 1):
	hp -= amount
	hp = max(hp, 0)
	hp_changed.emit(hp, max_hp)

	# UPDATE HP BAR
	hp_bar.scale.x = float(hp) / float(max_hp)

	# HIT EFFECT
	modulate = Color(1, 0.4, 0.4)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE

	if hp <= 0:
		died.emit()
		queue_free()
