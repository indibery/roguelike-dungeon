class_name MapData

enum Tile { EMPTY, FLOOR, WALL }

var width: int
var height: int
var tiles: Array  # 2D array of Tile enum

func _init(w: int, h: int):
	width = w
	height = h
	tiles = []
	for x in range(width):
		var col = []
		col.resize(height)
		col.fill(Tile.WALL)
		tiles.append(col)

func set_tile(x: int, y: int, tile: Tile):
	if x >= 0 and x < width and y >= 0 and y < height:
		tiles[x][y] = tile

func get_tile(x: int, y: int) -> Tile:
	if x >= 0 and x < width and y >= 0 and y < height:
		return tiles[x][y]
	return Tile.WALL

func is_walkable(x: int, y: int) -> bool:
	return get_tile(x, y) == Tile.FLOOR

func carve_rect(rect: Rect2i):
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			set_tile(x, y, Tile.FLOOR)

func carve_h_tunnel(x1: int, x2: int, y: int, width: int = 3):
	var half = width / 2
	for x in range(mini(x1, x2), maxi(x1, x2) + 1):
		for dy in range(-half, half + 1):
			set_tile(x, y + dy, Tile.FLOOR)

func carve_v_tunnel(y1: int, y2: int, x: int, width: int = 3):
	var half = width / 2
	for y in range(mini(y1, y2), maxi(y1, y2) + 1):
		for dx in range(-half, half + 1):
			set_tile(x + dx, y, Tile.FLOOR)
