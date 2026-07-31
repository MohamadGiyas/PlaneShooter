extends Area2D

@export var speed := 400.0
var direction := Vector2.DOWN

func _ready():
	add_to_group("enemy_bullet")
	area_entered.connect(_on_area_entered)

func _physics_process(delta):
	global_position += direction * speed * delta
	if global_position.y > get_viewport_rect().size.y + 50:
		queue_free()

func _on_area_entered(area: Area2D):
	# KENA HITBOX PLAYER
	if area.is_in_group("player_hitbox"):
		var player = area.get_parent()   # AMBIL PLAYER
		if player.has_method("take_damage"):
			player.take_damage(1)
		queue_free()
