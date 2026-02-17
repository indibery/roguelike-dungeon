extends CharacterBody2D

@export var speed: float = 100.0
@export var attack_damage: int = 20

var last_direction: Vector2 = Vector2.RIGHT
var is_attacking: bool = false
var _hurt_tween: Tween = null
var _active_tweens: Array[Tween] = []  # 정리 대상 Tween 추적

const BULLET_SCENE = preload("res://src/Entities/Projectiles/bullet.tscn")
var _korean_font = preload("res://assets/fonts/DungGeunMo.ttf")

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var sprite: Sprite2D = $Sprite2D
@onready var slash_sprite: Sprite2D = $SlashSprite
@onready var inventory: Inventory = $Inventory
@onready var shoot_sound: AudioStreamPlayer = $ShootSound
@onready var hit_sound: AudioStreamPlayer = $HitSound
@onready var death_sound: AudioStreamPlayer = $DeathSound
@onready var correct_sound: AudioStreamPlayer = $CorrectSound
@onready var wrong_sound: AudioStreamPlayer = $WrongSound

func _ready():
	add_to_group("player")
	hitbox.damage = attack_damage
	hitbox.monitoring = false
	slash_sprite.visible = false
	hurtbox.hurt.connect(_on_hurt)
	health.died.connect(_on_died)
	# 기본적으로 오른쪽을 보도록 설정 (스프라이트가 왼쪽을 보고 있으므로 반전)
	sprite.flip_h = true

func _physics_process(_delta):
	if health.is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		last_direction = direction.normalized()
		# 좌우 이동 시 스프라이트 반전 (왼쪽으로 이동하면 flip_h = false, 오른쪽으로 이동하면 flip_h = true)
		if direction.x < 0:
			sprite.flip_h = false  # 왼쪽을 봄
		elif direction.x > 0:
			sprite.flip_h = true   # 오른쪽을 봄

	if not is_attacking:
		velocity = direction.normalized() * speed
	else:
		velocity = Vector2.ZERO

	move_and_slide()

func _unhandled_input(event):
	if health.is_dead:
		return
	if event.is_action_pressed("attack") and not is_attacking:
		_attack()
	# 아이템 사용: 1~9 숫자키
	if event is InputEventKey and event.pressed:
		var slot = event.keycode - KEY_1
		if slot >= 0 and slot < 9:
			inventory.use_item(slot, self)

func _attack():
	is_attacking = true

	# 총알 발사
	var bullet = BULLET_SCENE.instantiate()
	get_parent().add_child(bullet)

	# 플레이어 앞쪽에서 시작
	var spawn_offset = last_direction * 10.0
	bullet.setup(global_position + spawn_offset, last_direction, attack_damage)

	# 발사 사운드 재생
	shoot_sound.play()

	# 발사 애니메이션 (살짝 뒤로 물러났다가 앞으로)
	var shoot_tween = create_tween()
	shoot_tween.tween_property(sprite, "position", -last_direction * 3.0, 0.05).set_trans(Tween.TRANS_QUAD)
	shoot_tween.tween_property(sprite, "position", Vector2.ZERO, 0.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shoot_tween.parallel().tween_property(sprite, "modulate", Color(0.7, 0.9, 1.3), 0.05)
	shoot_tween.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.1)

	await shoot_tween.finished

	# 공격속도 30% 감소 (쿨다운 추가)
	await get_tree().create_timer(0.15).timeout
	is_attacking = false

func _on_hurt(damage: int, _attacker: Node2D):
	health.take_damage(damage)
	MessageBus.log_damage("플레이어", damage)
	hit_sound.play()
	# 이전 피격 트윈이 있으면 먼저 정리
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	# 피격 깜빡임
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(sprite, "modulate", Color(1, 0.3, 0.3), 0.08)
	_hurt_tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

func restore_sprite():
	## 스프라이트 modulate를 원래 상태로 복원 (회복 아이템 사용 시 호출)
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	sprite.modulate = Color.WHITE

func boost_attack(amount: int):
	attack_damage += amount
	hitbox.damage = attack_damage
	MessageBus.log_msg("공격력 %+d! (현재: %d)" % [amount, attack_damage], Color(1, 0.8, 0.3))
	_update_hud_stats()

func boost_defense(amount: int):
	# 무적시간 증가로 방어력 표현
	hurtbox.invincible_time += amount * 0.1
	MessageBus.log_msg("방어력 증가! (무적: %.1f초)" % hurtbox.invincible_time, Color(0.3, 0.7, 1))

func boost_speed(amount: float):
	# 속도 증감 (정답 +3, 오답 -5)
	speed += amount
	# 최대 속도 150 제한
	speed = clamp(speed, 0, 150)
	MessageBus.log_msg("속도 %+.0f! (현재: %.0f)" % [amount, speed], Color(0.3, 1.0, 1.0) if amount > 0 else Color(1.0, 0.3, 0.3))
	_update_hud_stats()

func _update_hud_stats():
	# HUD 스탯 업데이트
	var hud = get_tree().root.get_node_or_null("Game/HUD")
	if hud and hud.has_method("update_stats"):
		hud.update_stats(self)

func flash_effect(is_correct: bool):
	if is_correct:
		correct_sound.play()
		# 정답: 파란색 1회 반짝임
		var flash_color = Color(0.3, 0.5, 1.5)
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", flash_color, 0.1)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		# 스마일 이미지 표시
		_show_emotion_image("res://assets/images/smile.png")
	else:
		wrong_sound.play()
		# 오답: 빨간색-하얀색 2회 반복 (아픈 느낌)
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(2.0, 0.2, 0.2), 0.08)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.08)
		tween.tween_property(sprite, "modulate", Color(2.0, 0.2, 0.2), 0.08)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.08)
		# 슬픈 이미지 표시
		_show_emotion_image("res://assets/images/uu.png")

func _show_speech_bubble(text: String):
	# 말풍선 레이블 생성
	var label = Label.new()
	label.text = text
	label.add_theme_font_override("font", _korean_font)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = Vector2(-15, -25)  # 플레이어 위쪽
	label.z_index = 100
	add_child(label)

	# 애니메이션: 위로 올라가면서 페이드아웃
	var tween = create_tween().set_parallel(true)
	_active_tweens.append(tween)
	tween.tween_property(label, "position:y", -35, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.2)

	# 1초 후 제거 (노드가 유효할 때만)
	await tween.finished
	if is_instance_valid(label):
		label.queue_free()

func _show_emotion_image(image_path: String):
	# 감정 이미지 스프라이트 생성
	var emotion_sprite = Sprite2D.new()
	var texture = load(image_path)
	emotion_sprite.texture = texture
	emotion_sprite.position = Vector2(0, -18)  # 플레이어 위쪽 (더 가깝게)
	emotion_sprite.scale = Vector2(0.7, 0.7)  # 70% 크기
	emotion_sprite.z_index = 100
	add_child(emotion_sprite)

	# 애니메이션: 위로 올라가면서 페이드아웃
	var tween = create_tween().set_parallel(true)
	_active_tweens.append(tween)
	tween.tween_property(emotion_sprite, "position:y", -28, 1.0)
	tween.tween_property(emotion_sprite, "modulate:a", 0.0, 0.8).set_delay(0.2)

	# 1초 후 제거 (노드가 유효할 때만)
	await tween.finished
	if is_instance_valid(emotion_sprite):
		emotion_sprite.queue_free()

func _on_died():
	MessageBus.log_player_died()
	death_sound.play()
	set_physics_process(false)
	# 진행 중인 모든 Tween 정리 (피격, 이모션, 말풍선 등)
	_kill_active_tweens()
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 0, 0, 0.3), 0.5)

func _kill_active_tweens():
	for t in _active_tweens:
		if t and t.is_valid():
			t.kill()
	_active_tweens.clear()
	# 동적 자식 노드도 정리 (말풍선, 이모션 스프라이트)
	for child in get_children():
		if child is Label or (child is Sprite2D and child != sprite and child != slash_sprite):
			child.queue_free()
