extends Area2D

@export var speed := 900

func _ready():
	add_to_group("player_bullet")
	area_entered.connect(_on_area_entered)

func _physics_process(delta):
	global_position.y -= speed * delta
	if global_position.y < -50:
		queue_free()

func _on_area_entered(area):
	if area.is_in_group("enemy_hitbox"):
		queue_free()
