class_name FOV

## Shadowcasting FOV (시야 시스템)
## 플레이어 위치에서 볼 수 있는 타일을 계산합니다.

var visible_tiles: Dictionary = {}   # Vector2i -> true
var explored_tiles: Dictionary = {}  # Vector2i -> true (한번이라도 본 타일)
var map: MapData
var radius: int

func _init(map_data: MapData, view_radius: int = 8):
	map = map_data
	radius = view_radius

func update(origin: Vector2i):
	visible_tiles.clear()
	visible_tiles[origin] = true
	_mark_explored(origin)

	# 8방향 옥탄트 shadowcasting
	for octant in range(8):
		_cast_light(origin, 1, 1.0, 0.0, octant)

func is_visible(pos: Vector2i) -> bool:
	return visible_tiles.has(pos)

func is_explored(pos: Vector2i) -> bool:
	return explored_tiles.has(pos)

func _mark_explored(pos: Vector2i):
	explored_tiles[pos] = true

func _cast_light(origin: Vector2i, row: int, start_slope: float, end_slope: float, octant: int):
	if start_slope < end_slope:
		return

	var next_start_slope = start_slope

	for j in range(row, radius + 1):
		var blocked = false
		var dy = -j
		for dx in range(-j, 1):
			var left_slope = (dx - 0.5) / (dy + 0.5)
			var right_slope = (dx + 0.5) / (dy - 0.5)

			if start_slope < right_slope:
				continue
			if end_slope > left_slope:
				break

			var map_pos = _transform_octant(origin, dx, dy, octant)

			# 범위 내이면 보이는 타일로 표시
			if dx * dx + dy * dy <= radius * radius:
				visible_tiles[map_pos] = true
				_mark_explored(map_pos)

			if blocked:
				if _is_blocking(map_pos):
					next_start_slope = right_slope
					continue
				else:
					blocked = false
					start_slope = next_start_slope
			elif _is_blocking(map_pos):
				blocked = true
				next_start_slope = right_slope
				_cast_light(origin, j + 1, start_slope, left_slope, octant)

		if blocked:
			break

func _is_blocking(pos: Vector2i) -> bool:
	return map.get_tile(pos.x, pos.y) == MapData.Tile.WALL

func _transform_octant(origin: Vector2i, dx: int, dy: int, octant: int) -> Vector2i:
	match octant:
		0: return Vector2i(origin.x + dx, origin.y + dy)
		1: return Vector2i(origin.x + dy, origin.y + dx)
		2: return Vector2i(origin.x - dy, origin.y + dx)
		3: return Vector2i(origin.x - dx, origin.y + dy)
		4: return Vector2i(origin.x - dx, origin.y - dy)
		5: return Vector2i(origin.x - dy, origin.y - dx)
		6: return Vector2i(origin.x + dy, origin.y - dx)
		7: return Vector2i(origin.x + dx, origin.y - dy)
	return origin
