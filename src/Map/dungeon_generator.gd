class_name DungeonGenerator

## BSP (Binary Space Partitioning) 던전 생성기
## 맵을 재귀적으로 분할하여 방과 복도를 생성합니다.

@export var map_width: int = 50
@export var map_height: int = 40
@export var min_room_size: int = 5
@export var max_room_size: int = 12
@export var min_leaf_size: int = 8
@export var room_padding: int = 1

var map_data: MapData
var rooms: Array[Rect2i] = []

func generate() -> MapData:
	map_data = MapData.new(map_width, map_height)
	rooms.clear()

	# BSP 분할 시작
	var root = {"rect": Rect2i(1, 1, map_width - 2, map_height - 2)}
	_split(root)
	_create_rooms(root)
	_create_corridors(root)

	# 외벽 보장
	_ensure_borders()

	return map_data

func _split(leaf: Dictionary):
	# 이미 충분히 작으면 분할 중지
	var rect: Rect2i = leaf["rect"]
	if rect.size.x <= min_leaf_size * 2 and rect.size.y <= min_leaf_size * 2:
		return

	# 분할 방향 결정
	var split_h: bool
	if rect.size.x > rect.size.y * 1.25:
		split_h = false  # 세로로 분할 (너비가 넓으면)
	elif rect.size.y > rect.size.x * 1.25:
		split_h = true   # 가로로 분할 (높이가 높으면)
	else:
		split_h = randf() > 0.5

	var max_split: int
	if split_h:
		max_split = rect.size.y - min_leaf_size
	else:
		max_split = rect.size.x - min_leaf_size

	if max_split <= min_leaf_size:
		return

	var split_pos = randi_range(min_leaf_size, max_split)

	var left_rect: Rect2i
	var right_rect: Rect2i

	if split_h:
		left_rect = Rect2i(rect.position.x, rect.position.y, rect.size.x, split_pos)
		right_rect = Rect2i(rect.position.x, rect.position.y + split_pos, rect.size.x, rect.size.y - split_pos)
	else:
		left_rect = Rect2i(rect.position.x, rect.position.y, split_pos, rect.size.y)
		right_rect = Rect2i(rect.position.x + split_pos, rect.position.y, rect.size.x - split_pos, rect.size.y)

	leaf["left"] = {"rect": left_rect}
	leaf["right"] = {"rect": right_rect}

	_split(leaf["left"])
	_split(leaf["right"])

func _create_rooms(leaf: Dictionary):
	# 리프 노드에만 방 생성
	if leaf.has("left"):
		_create_rooms(leaf["left"])
		_create_rooms(leaf["right"])
		return

	var rect: Rect2i = leaf["rect"]
	var room_w = randi_range(min_room_size, mini(max_room_size, rect.size.x - room_padding * 2))
	var room_h = randi_range(min_room_size, mini(max_room_size, rect.size.y - room_padding * 2))
	var room_x = randi_range(rect.position.x + room_padding, rect.position.x + rect.size.x - room_w - room_padding)
	var room_y = randi_range(rect.position.y + room_padding, rect.position.y + rect.size.y - room_h - room_padding)

	var room = Rect2i(room_x, room_y, room_w, room_h)
	leaf["room"] = room
	rooms.append(room)
	map_data.carve_rect(room)

func _create_corridors(leaf: Dictionary):
	if not leaf.has("left"):
		return

	_create_corridors(leaf["left"])
	_create_corridors(leaf["right"])

	var left_center = _get_room_center(leaf["left"])
	var right_center = _get_room_center(leaf["right"])

	if left_center == Vector2i.ZERO or right_center == Vector2i.ZERO:
		return

	# L자형 복도: 가로 → 세로 또는 세로 → 가로
	if randf() > 0.5:
		map_data.carve_h_tunnel(left_center.x, right_center.x, left_center.y)
		map_data.carve_v_tunnel(left_center.y, right_center.y, right_center.x)
	else:
		map_data.carve_v_tunnel(left_center.y, right_center.y, left_center.x)
		map_data.carve_h_tunnel(left_center.x, right_center.x, right_center.y)

func _get_room_center(leaf: Dictionary) -> Vector2i:
	if leaf.has("room"):
		var room: Rect2i = leaf["room"]
		return Vector2i(room.position.x + room.size.x / 2, room.position.y + room.size.y / 2)
	# 자식에서 방 찾기
	if leaf.has("left"):
		var left_center = _get_room_center(leaf["left"])
		if left_center != Vector2i.ZERO:
			return left_center
	if leaf.has("right"):
		return _get_room_center(leaf["right"])
	return Vector2i.ZERO

func _ensure_borders():
	for x in range(map_data.width):
		map_data.set_tile(x, 0, MapData.Tile.WALL)
		map_data.set_tile(x, map_data.height - 1, MapData.Tile.WALL)
	for y in range(map_data.height):
		map_data.set_tile(0, y, MapData.Tile.WALL)
		map_data.set_tile(map_data.width - 1, y, MapData.Tile.WALL)

func get_player_spawn() -> Vector2i:
	if rooms.size() > 0:
		var room = rooms[0]
		return Vector2i(room.position.x + room.size.x / 2, room.position.y + room.size.y / 2)
	return Vector2i(map_width / 2, map_height / 2)

func get_portal_spawn() -> Vector2i:
	# 플레이어 시작 위치에서 가장 먼 방에 포털 배치
	if rooms.size() == 0:
		return Vector2i(map_width / 2, map_height / 2)

	var player_spawn = get_player_spawn()
	var farthest_room = rooms[0]
	var max_distance = 0.0

	# 가장 먼 방 찾기
	for room in rooms:
		var room_center = Vector2i(room.position.x + room.size.x / 2, room.position.y + room.size.y / 2)
		var distance = player_spawn.distance_to(room_center)
		if distance > max_distance:
			max_distance = distance
			farthest_room = room

	# 가장 먼 방의 중앙에 포털 배치
	return Vector2i(farthest_room.position.x + farthest_room.size.x / 2,
					farthest_room.position.y + farthest_room.size.y / 2)
