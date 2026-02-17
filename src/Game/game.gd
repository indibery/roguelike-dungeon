extends Node2D

const ENEMY_SCENE = preload("res://src/Entities/Actors/enemy.tscn")
const ITEM_PICKUP_SCENE = preload("res://src/Entities/Items/item_pickup.tscn")
const PORTAL_SCENE = preload("res://src/Entities/portal.tscn")
const TILE_SIZE = 16

@export var enemies_per_room: int = 2
@export var fov_radius: int = 8

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var wall_layer: TileMapLayer = $WallLayer
@onready var fog_layer: TileMapLayer = $FogLayer
@onready var player = $Player
@onready var enemies_node = $Enemies
@onready var items_node = $Items
@onready var hud = $HUD
@onready var game_over_ui = $GameOver
@onready var pickup_sound: AudioStreamPlayer = $PickupSound
@onready var portal_sound: AudioStreamPlayer = $PortalSound
@onready var bgm: AudioStreamPlayer = $BGM

var generator: DungeonGenerator
var map: MapData
var fov: FOV
var player_grid_pos: Vector2i = Vector2i.ZERO
var current_level: int = 1
var portal: Node2D = null
var score: int = 0

# 게임 통계
var kills: int = 0
var items_used: int = 0
var play_start_time: float = 0.0

# 아이템 텍스처 프리로드
var tex_potion = preload("res://assets/images/potion_health.png")
var tex_sword = preload("res://assets/images/sword.png")
var tex_shoes = preload("res://assets/images/shoes.png")

func _ready():
	generator = DungeonGenerator.new()
	# 플레이어 사망 시 게임 오버 표시
	var health = player.get_node("Health") as Health
	health.died.connect(_on_player_died)
	# BGM 루프 연결
	bgm.finished.connect(func(): bgm.play())
	# 아이템 줍기 사운드 연결 + 사용 통계 추적
	var inv = player.get_node("Inventory") as Inventory
	inv.item_added.connect(func(_item): pickup_sound.play())
	inv.item_used.connect(func(_item): items_used += 1)
	# 플레이 시간 시작
	play_start_time = Time.get_ticks_msec() / 1000.0
	_generate_dungeon()

func _physics_process(_delta):
	var new_grid_pos = Grid.world_to_grid(player.position)
	if new_grid_pos != player_grid_pos:
		player_grid_pos = new_grid_pos
		_update_fov()

func _unhandled_input(event):
	# F11: 전체화면 토글
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _generate_dungeon():
	floor_layer.clear()
	wall_layer.clear()
	fog_layer.clear()
	_clear_enemies()
	_clear_items()

	map = generator.generate()
	fov = FOV.new(map, fov_radius)
	_render_map()

	var spawn = generator.get_player_spawn()
	player.position = Grid.grid_to_world(spawn)
	player_grid_pos = spawn

	# 플레이어 HP 리셋 (재생성 시)
	var health = player.get_node("Health") as Health
	if health.is_dead:
		health.is_dead = false
		health.current_hp = health.max_hp
		health.health_changed.emit(health.current_hp, health.max_hp)
		player.set_physics_process(true)
		player.get_node("Sprite2D").modulate = Color.WHITE

	_spawn_enemies()
	_spawn_items()
	_spawn_portal()
	_update_fov()

	# HUD 초기화
	hud.setup(player)
	hud.update_level(current_level)
	hud.update_score(score)
	MessageBus.log_msg("던전 레벨 %d에 진입했다!" % current_level, Color(0.5, 0.8, 1))

func _render_map():
	for x in range(map.width):
		for y in range(map.height):
			var pos = Vector2i(x, y)
			match map.get_tile(x, y):
				MapData.Tile.FLOOR:
					floor_layer.set_cell(pos, 0, Vector2i(0, 0))
				MapData.Tile.WALL:
					wall_layer.set_cell(pos, 0, Vector2i(0, 0))
			fog_layer.set_cell(pos, 0, Vector2i(0, 0))

func _update_fov():
	fov.update(player_grid_pos)

	for x in range(map.width):
		for y in range(map.height):
			var pos = Vector2i(x, y)
			if fov.is_visible(pos):
				fog_layer.erase_cell(pos)
			elif fov.is_explored(pos):
				fog_layer.set_cell(pos, 0, Vector2i(0, 0))

	for enemy in enemies_node.get_children():
		var enemy_grid = Grid.world_to_grid(enemy.position)
		enemy.visible = fov.is_visible(enemy_grid)

	for item in items_node.get_children():
		var item_grid = Grid.world_to_grid(item.position)
		item.visible = fov.is_visible(item_grid)

	# 포털 가시성 업데이트
	if portal and is_instance_valid(portal):
		var portal_grid = Grid.world_to_grid(portal.position)
		portal.visible = fov.is_visible(portal_grid)

	# 미니맵 갱신
	hud.update_minimap(map, player_grid_pos, fov)

func _spawn_enemies():
	var rooms = generator.rooms
	for i in range(1, rooms.size()):
		var room = rooms[i]
		var count = randi_range(1, enemies_per_room)
		for j in range(count):
			var ex = randi_range(room.position.x + 1, room.position.x + room.size.x - 2)
			var ey = randi_range(room.position.y + 1, room.position.y + room.size.y - 2)
			var enemy = ENEMY_SCENE.instantiate()
			enemy.position = Grid.grid_to_world(Vector2i(ex, ey))
			enemy.visible = false
			enemies_node.add_child(enemy)
			# 적이 죽으면 점수 추가
			var health = enemy.get_node_or_null("Health")
			if health:
				health.died.connect(_on_enemy_died)

func _spawn_items():
	var rooms = generator.rooms
	for i in range(1, rooms.size()):
		var room = rooms[i]
		# 각 방에 70% 확률로 아이템 배치
		if randf() > 0.7:
			continue
		var ix = randi_range(room.position.x + 1, room.position.x + room.size.x - 2)
		var iy = randi_range(room.position.y + 1, room.position.y + room.size.y - 2)
		var pickup = ITEM_PICKUP_SCENE.instantiate()
		pickup.position = Grid.grid_to_world(Vector2i(ix, iy))
		pickup.item_data = _random_item()
		pickup.visible = false
		items_node.add_child(pickup)

func _random_item() -> ItemData:
	var item = ItemData.new()
	var roll = randf()
	if roll < 0.25:
		item.name = "Health Potion"
		item.type = ItemData.Type.HEAL
		item.value = 30
		item.description = "HP 30 회복"
		item.icon = tex_potion
	elif roll < 0.6:
		item.name = "Sword"
		item.type = ItemData.Type.WEAPON
		item.value = 1
		item.description = "구구단 도전! (정답: +1, 오답: -1)"
		item.icon = tex_sword
	else:
		item.name = "Shoes"
		item.type = ItemData.Type.SHOES
		item.value = 1
		item.description = "구구단 도전! (정답: 속도+1%, 오답: -1%)"
		item.icon = tex_shoes
	return item

func _spawn_portal():
	# 기존 포털 시그널 해제 후 제거
	if portal != null and is_instance_valid(portal):
		if portal.portal_entered.is_connected(_on_portal_entered):
			portal.portal_entered.disconnect(_on_portal_entered)
		portal.queue_free()

	# 새 포털 생성
	portal = PORTAL_SCENE.instantiate()
	var portal_pos = generator.get_portal_spawn()
	portal.position = Grid.grid_to_world(portal_pos)
	portal.visible = false
	portal.portal_entered.connect(_on_portal_entered)
	add_child(portal)

func _on_portal_entered():
	portal_sound.play()
	# 다음 레벨로 진행
	current_level += 1

	# 난이도 증가 (적 수 증가)
	enemies_per_room = min(2 + (current_level - 1) / 2, 5)

	MessageBus.log_msg("포털에 진입했다! 다음 레벨로...", Color(1.0, 0.8, 1.0))
	await get_tree().create_timer(0.5).timeout

	_generate_dungeon()

func _clear_enemies():
	for child in enemies_node.get_children():
		# 시그널 연결 해제 후 제거 (시그널 누수 방지)
		var health = child.get_node_or_null("Health")
		if health and health.died.is_connected(_on_enemy_died):
			health.died.disconnect(_on_enemy_died)
		child.queue_free()

func _clear_items():
	for child in items_node.get_children():
		child.queue_free()

func player_ref_valid() -> bool:
	return player != null and is_instance_valid(player)

func _on_enemy_died():
	# 레벨에 따른 점수 증가
	# 1레벨: 10점, 2레벨: 15점, 3레벨 이상: 20점
	var points = 10
	if current_level == 2:
		points = 15
	elif current_level >= 3:
		points = 20

	score += points
	kills += 1
	MessageBus.log_msg("+%d 점! (총 %d점)" % [points, score], Color(1.0, 1.0, 0.3))

	# HUD 업데이트
	if hud and hud.has_method("update_score"):
		hud.update_score(score)

func _on_player_died():
	# BGM 페이드아웃
	var bgm_tween = create_tween()
	bgm_tween.tween_property(bgm, "volume_db", -40.0, 1.0)
	# 1초 후 게임 오버 화면 표시
	await get_tree().create_timer(1.0).timeout
	bgm.stop()
	if game_over_ui:
		var play_time = Time.get_ticks_msec() / 1000.0 - play_start_time
		var stats = {
			"score": score,
			"level": current_level,
			"kills": kills,
			"items_used": items_used,
			"play_time": play_time,
		}
		game_over_ui.show_game_over_stats(stats)
