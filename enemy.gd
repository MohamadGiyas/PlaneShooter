extends Area2D
signal died

@export var speed := 200.0
@export var max_hp := 1
var hp := 1

@export var bullet_scene: PackedScene
@export var shoot_interval := 1.5
@onready var shoot_sound: AudioStreamPlayer = $EnemyShootSound
@onready var hitbox := $Hitbox
var shoot_timer: Timer

func _ready():
	add_to_group("enemy")
	hp = max_hp

	# HITBOX
	hitbox.add_to_group("enemy_hitbox")
	hitbox.area_entered.connect(_on_hitbox_entered)

	# TIMER TEMBAK 
	shoot_timer = Timer.new()
	shoot_timer.wait_time = shoot_interval
	shoot_timer.one_shot = false
	add_child(shoot_timer)
	shoot_timer.timeout.connect(shoot)
	shoot_timer.start()
	shoot() 
func _physics_process(delta):
	global_position.y += speed * delta
	if global_position.y > get_viewport_rect().size.y + 80:
		queue_free()

func shoot():
	if bullet_scene == null:
		return

	var b = bullet_scene.instantiate()
	b.global_position = global_position + Vector2(0, 30)
	get_tree().current_scene.get_node("EnemyBullets").add_child(b)
	# SUARA TEMBAK MUSUH
	if shoot_sound:
		shoot_sound.play()

func _on_hitbox_entered(area: Area2D):
	if area.is_in_group("player_bullet"):
		take_damage(1)
		area.queue_free()
	elif area.is_in_group("player_hitbox"):
		var player = area.get_parent()
		if player and player.has_method("take_damage"):
			player.take_damage(1)

func take_damage(amount := 1):
	hp -= amount
	if hp <= 0:
		died.emit()
		queue_free()
