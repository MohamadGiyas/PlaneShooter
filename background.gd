extends Node2D

@export var speed := 20.0

@onready var bg1 := $BG1
@onready var bg2 := $BG2

var tex_h := 0.0

func _ready():
	tex_h = bg1.texture.get_height()
	bg1.position.y = 0
	bg2.position.y = -tex_h

func _process(delta):
	bg1.position.y += speed * delta
	bg2.position.y += speed * delta

	if bg1.position.y >= tex_h:
		bg1.position.y = bg2.position.y - tex_h

	if bg2.position.y >= tex_h:
		bg2.position.y = bg1.position.y - tex_h
