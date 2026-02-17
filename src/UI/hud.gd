extends CanvasLayer

## HUD - HP바, 스탯, 인벤토리 슬롯, 메시지 로그, 미니맵

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/TopBar/HPBar
@onready var hp_label: Label = $MarginContainer/VBoxContainer/TopBar/HPBar/HPLabel
@onready var atk_label: Label = $MarginContainer/VBoxContainer/TopBar/StatsBox/ATKLabel
@onready var def_label: Label = $MarginContainer/VBoxContainer/TopBar/StatsBox/SPDLabel
@onready var level_label: Label = $MarginContainer/VBoxContainer/TopBar/LevelLabel
@onready var score_label: Label = $ScorePanel/ScoreLabel
@onready var inv_container: HBoxContainer = $MarginContainer/VBoxContainer/TopBar/InvSlots
@onready var msg_container: VBoxContainer = $MessagePanel/MessageList
@onready var minimap_rect: TextureRect = $MinimapPanel/MinimapTexture

var player_ref: CharacterBody2D
var max_messages: int = 6
var _minimap_img: Image = null
var _minimap_tex: ImageTexture = null

func _ready():
	MessageBus.message_logged.connect(_on_message_logged)

var _health_ref: Health
var _inv_ref: Inventory

func setup(player: CharacterBody2D):
	player_ref = player
	var health = player.get_node("Health") as Health
	var inventory = player.get_node("Inventory") as Inventory

	# HP 바 초기값
	hp_bar.max_value = health.max_hp
	hp_bar.value = health.current_hp
	_update_hp_label(health.current_hp, health.max_hp)

	# 이전 시그널 해제 (중복 방지)
	if _health_ref and _health_ref.health_changed.is_connected(_on_health_changed):
		_health_ref.health_changed.disconnect(_on_health_changed)
		_health_ref.died.disconnect(_on_player_died)

	# 시그널 연결
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_player_died)
	_health_ref = health

	# 인벤토리 시그널 (중복 연결 방지)
	if _inv_ref != inventory:
		# 이전 연결 해제
		if _inv_ref:
			if _inv_ref.inventory_changed.is_connected(_on_inventory_changed):
				_inv_ref.inventory_changed.disconnect(_on_inventory_changed)
			if _inv_ref.item_added.is_connected(_on_item_added):
				_inv_ref.item_added.disconnect(_on_item_added)
			if _inv_ref.item_used.is_connected(_on_item_used):
				_inv_ref.item_used.disconnect(_on_item_used)
		_inv_ref = inventory
		inventory.inventory_changed.connect(_on_inventory_changed)
		inventory.item_added.connect(_on_item_added)
		inventory.item_used.connect(_on_item_used)

	# 스탯 초기값
	atk_label.text = "ATK %d" % player.attack_damage
	def_label.text = "SPD %.0f" % player.speed

	# 인벤토리 초기화
	_update_inventory(inventory)

	# HP 바 색상 초기화
	hp_bar.modulate = Color.WHITE

func _on_health_changed(current: int, maximum: int):
	# 부드러운 HP 바 애니메이션
	var tween = create_tween()
	tween.tween_property(hp_bar, "value", current, 0.3).set_trans(Tween.TRANS_QUAD)
	_update_hp_label(current, maximum)

	# HP 낮을 때 빨간색으로
	if current <= maximum * 0.3:
		hp_bar.modulate = Color(1, 0.3, 0.3)
	elif current <= maximum * 0.6:
		hp_bar.modulate = Color(1, 0.8, 0.3)
	else:
		hp_bar.modulate = Color.WHITE

func _update_hp_label(current: int, maximum: int):
	hp_label.text = "%d / %d" % [current, maximum]

func _on_player_died():
	# player.gd에서 이미 MessageBus.log_player_died() 호출함
	pass

func _on_message_logged(text: String, color: Color):
	var label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 9)
	msg_container.add_child(label)

	# 최대 메시지 수 제한
	while msg_container.get_child_count() > max_messages:
		var old = msg_container.get_child(0)
		msg_container.remove_child(old)
		old.queue_free()

	# 새 메시지 페이드인
	label.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.2)

func _update_inventory(inventory: Inventory):
	# 슬롯 UI 갱신
	for i in range(inv_container.get_child_count()):
		var slot = inv_container.get_child(i)
		var icon = slot.get_node("Icon") as TextureRect
		var num = slot.get_node("Num") as Label
		if i < inventory.items.size():
			icon.texture = inventory.items[i].icon
			icon.visible = true
		else:
			icon.texture = null
			icon.visible = false
		num.text = str(i + 1)

	# 스탯 업데이트 (무기/신발 사용 후)
	if player_ref:
		atk_label.text = "ATK %d" % player_ref.attack_damage
		def_label.text = "SPD %.0f" % player_ref.speed

func update_minimap(map_data: MapData, player_pos: Vector2i, fov: FOV):
	# 미니맵 이미지 (재사용하여 GC 부담 감소)
	var w = map_data.width
	var h = map_data.height

	# 크기가 바뀌었을 때만 새로 생성
	if _minimap_img == null or _minimap_img.get_width() != w or _minimap_img.get_height() != h:
		_minimap_img = Image.create(w, h, false, Image.FORMAT_RGBA8)
		_minimap_tex = ImageTexture.create_from_image(_minimap_img)
		minimap_rect.texture = _minimap_tex

	_minimap_img.fill(Color(0, 0, 0, 0.8))

	for x in range(w):
		for y in range(h):
			var pos = Vector2i(x, y)
			if fov.is_explored(pos) or fov.is_visible(pos):
				var tile = map_data.get_tile(x, y)
				if tile == MapData.Tile.FLOOR:
					if fov.is_visible(pos):
						_minimap_img.set_pixel(x, y, Color(0.4, 0.4, 0.5, 0.9))
					else:
						_minimap_img.set_pixel(x, y, Color(0.2, 0.2, 0.25, 0.7))
				elif tile == MapData.Tile.WALL:
					if fov.is_visible(pos):
						_minimap_img.set_pixel(x, y, Color(0.6, 0.5, 0.4, 0.9))
					else:
						_minimap_img.set_pixel(x, y, Color(0.3, 0.25, 0.2, 0.7))

	# 플레이어 위치 (밝은 점)
	if player_pos.x >= 0 and player_pos.x < w and player_pos.y >= 0 and player_pos.y < h:
		_minimap_img.set_pixel(player_pos.x, player_pos.y, Color(0.2, 0.8, 1.0))

	_minimap_tex.update(_minimap_img)

func update_level(level: int):
	if level_label:
		level_label.text = "Level %d" % level

func update_stats(player: CharacterBody2D):
	# 플레이어 스탯 즉시 업데이트
	atk_label.text = "ATK %d" % player.attack_damage
	def_label.text = "SPD %.0f" % player.speed

func update_score(new_score: int):
	# 점수 업데이트
	if score_label:
		score_label.text = "점수: %d" % new_score

# 인벤토리 시그널 콜백 (disconnect 가능하도록 명명 함수 사용)
func _on_inventory_changed():
	if _inv_ref:
		_update_inventory(_inv_ref)

func _on_item_added(item):
	MessageBus.log_item(item.name)

func _on_item_used(item):
	MessageBus.log_item_used(item.name)
