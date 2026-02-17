@tool
extends EditorScript

## Run this script in Godot Editor (Script > Run) to generate placeholder sprites.

func _run():
	_create_player_sprite()
	_create_wall_tile()
	_create_floor_tile()
	print("Placeholder sprites created in assets/images/")

func _create_player_sprite():
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Body (blue)
	for x in range(4, 12):
		for y in range(2, 14):
			img.set_pixel(x, y, Color(0.2, 0.4, 0.9))
	# Eyes (white)
	img.set_pixel(6, 5, Color.WHITE)
	img.set_pixel(9, 5, Color.WHITE)
	# Eyes pupil
	img.set_pixel(7, 5, Color.BLACK)
	img.set_pixel(10, 5, Color.BLACK)
	img.save_png("res://assets/images/player.png")

func _create_wall_tile():
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.3, 0.35))
	# Brick pattern
	for x in range(16):
		img.set_pixel(x, 0, Color(0.2, 0.2, 0.25))
		img.set_pixel(x, 7, Color(0.2, 0.2, 0.25))
		img.set_pixel(x, 15, Color(0.2, 0.2, 0.25))
	for y in range(0, 8):
		img.set_pixel(8, y, Color(0.2, 0.2, 0.25))
	for y in range(8, 16):
		img.set_pixel(0, y, Color(0.2, 0.2, 0.25))
	img.save_png("res://assets/images/wall.png")

func _create_floor_tile():
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.15, 0.12, 0.1))
	# Subtle texture dots
	img.set_pixel(3, 3, Color(0.18, 0.15, 0.13))
	img.set_pixel(11, 5, Color(0.18, 0.15, 0.13))
	img.set_pixel(7, 11, Color(0.18, 0.15, 0.13))
	img.set_pixel(13, 13, Color(0.18, 0.15, 0.13))
	img.save_png("res://assets/images/floor.png")
