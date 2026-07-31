extends CharacterBody2D

# SIGNAL
# Digunakan untuk memberi tahu UI jika HP berubah
signal hp_changed(current, max_hp)

# NODE REFERENCES
@onready var laser_sound := $Lasersound     # Suara tembakan
@onready var hp_bar := $PlayerHP/Bar        # Bar HP player

# PLAYER STATS
@export var speed := 420.0                  # Kecepatan gerak player
@export var max_hp := 5                     # HP maksimum player
var hp := max_hp                            # HP saat ini

# SHOOTING SETTINGS
@export var bullet_scene: PackedScene       # Scene peluru
@export var shoot_interval := 0.12          # Jeda antar tembakan

@onready var cooldown: Timer = $ShootCooldown  # Timer cooldown tembak
var can_shoot := true                          # Status boleh menembak

# FUNC: READY
# Dipanggil sekali saat node siap
func _ready() -> void:
	# Masukkan player ke dalam group "player"
	add_to_group("player")
	
	# Masukkan hitbox player ke group khusus
	$Hitbox.add_to_group("player_hitbox")

	# Set HP awal ke maksimal
	hp = max_hp
	
	# Kirim signal bahwa HP berubah
	hp_changed.emit(hp, max_hp)
	
	# Update tampilan HP bar
	_update_hp_bar()
	
	# Setup timer cooldown tembak
	cooldown.one_shot = true
	cooldown.wait_time = shoot_interval
	
	# Setelah timer selesai, player boleh menembak lagi
	cooldown.timeout.connect(func(): can_shoot = true)

# FUNC: PHYSICS PROCESS
# Dipanggil setiap frame fisik
func _physics_process(_delta: float) -> void:
	# Ambil input arah (kanan-kiri & atas-bawah)
	var dir := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	).normalized()

	# Set kecepatan player
	velocity = dir * speed
	
	# Gerakkan player
	move_and_slide()

	# Ambil ukuran layar
	var vp := get_viewport_rect().size
	
	# Batasi player agar tidak keluar layar
	global_position.x = clamp(global_position.x, 40.0, vp.x - 40.0)
	global_position.y = clamp(global_position.y, 40.0, vp.y - 40.0)

	# Jika tombol shoot ditekan dan tidak cooldown
	if Input.is_action_pressed("shoot") and can_shoot:
		shoot()

	# FUNC: SHOOT
# Digunakan untuk menembakkan peluru
func shoot():
	# Jika scene peluru belum di-set, hentikan
	if bullet_scene == null:
		return

	# Aktifkan cooldown
	can_shoot = false
	cooldown.start()

	# Mainkan suara laser
	if laser_sound:
		laser_sound.play()

	# Buat instance peluru
	var b = bullet_scene.instantiate()
	
	# Set posisi peluru sedikit di atas player
	b.global_position = global_position + Vector2(0, -45)
	
	# Tambahkan peluru ke node Bullets
	get_parent().get_node("Bullets").add_child(b)

# FUNC: TAKE DAMAGE
# Dipanggil saat player terkena musuh / peluru
func take_damage(amount := 1) -> void:
	# Kurangi HP
	hp -= amount
	
	# Pastikan HP tidak minus
	hp = max(hp, 0)
	
	# Kirim signal perubahan HP
	hp_changed.emit(hp, max_hp)
	
	# Update HP bar
	_update_hp_bar()

	# Efek visual terkena damage (berubah merah)
	modulate = Color(1, 0.5, 0.5)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE

	# Jika HP habis, panggil game over
	if hp <= 0:
		get_tree().call_group("game", "game_over")

# FUNC: UPDATE HP BAR
# Mengatur tampilan bar HP
func _update_hp_bar():
	# Jika HP bar tidak ada, hentikan
	if hp_bar == null:
		return
	
	# Hitung rasio HP
	var ratio := float(hp) / float(max_hp)
	
	# Atur skala HP bar
	hp_bar.scale.x = ratio
