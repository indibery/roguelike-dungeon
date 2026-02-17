extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, RETURN }

@export var speed: float = 30.0
@export var chase_speed: float = 45.0
@export var detect_range: float = 70.0
@export var lose_range: float = 90.0
@export var attack_range: float = 18.0
@export var wander_range: float = 32.0
@export var contact_damage: int = 10

var state: State = State.IDLE
var player: CharacterBody2D
var home_position: Vector2
var wander_target: Vector2
var wander_timer: float = 0.0
var _hurt_tween: Tween = null
var _shake_tween: Tween = null
var _death_tween: Tween = null

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	home_position = position
	wander_target = position
	add_to_group("enemies")
	hitbox.damage = contact_damage
	hurtbox.hurt.connect(_on_hurt)
	health.died.connect(_on_died)

func _physics_process(delta):
	if health.is_dead:
		return

	if not player or not is_instance_valid(player):
		player = null
		_find_player()
		return

	var dist_to_player = position.distance_to(player.position)
	var dist_to_home = position.distance_to(home_position)

	match state:
		State.IDLE:
			_do_idle(delta)
			if dist_to_player < detect_range:
				state = State.CHASE
		State.CHASE:
			_do_chase()
			if dist_to_player < attack_range:
				state = State.ATTACK
			elif dist_to_player > lose_range:
				state = State.RETURN
		State.ATTACK:
			_do_attack()
			if dist_to_player > attack_range * 2.0:
				state = State.CHASE
		State.RETURN:
			_do_return()
			if dist_to_player < detect_range * 0.5:
				state = State.CHASE
			elif dist_to_home < 4.0:
				state = State.IDLE

	_separate_from_others()
	move_and_slide()

func _do_idle(delta):
	wander_timer -= delta
	if wander_timer <= 0:
		wander_timer = randf_range(2.0, 4.0)
		var offset = Vector2(randf_range(-wander_range, wander_range), randf_range(-wander_range, wander_range))
		wander_target = home_position + offset

	var dist = position.distance_to(wander_target)
	if dist > 4.0:
		velocity = position.direction_to(wander_target) * speed * 0.4
	else:
		velocity = Vector2.ZERO

func _do_chase():
	velocity = position.direction_to(player.position) * chase_speed

func _do_attack():
	velocity = position.direction_to(player.position) * chase_speed * 0.1

func _do_return():
	var dist = position.distance_to(home_position)
	if dist > 4.0:
		velocity = position.direction_to(home_position) * speed
	else:
		velocity = Vector2.ZERO

func _separate_from_others():
	var push = Vector2.ZERO
	var neighbors = get_tree().get_nodes_in_group("enemies")
	for other in neighbors:
		if other == self:
			continue
		var dist = position.distance_to(other.position)
		if dist < 16.0 and dist > 0.01:
			push += position.direction_to(other.position) * -1.0 * (16.0 - dist)
	velocity += push * 3.0

func _on_hurt(damage: int, _attacker: Node2D):
	health.take_damage(damage)
	MessageBus.log_damage("슬라임", damage, health.current_hp)

	# 이전 피격 Tween 정리 후 새로 생성
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()

	# 타격감 강화: 더 밝은 빨간색으로 깜빡임
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(sprite, "modulate", Color(2.5, 0.5, 0.5), 0.08)
	_hurt_tween.tween_property(sprite, "modulate", Color.WHITE, 0.12)

	# 살짝 흔들리는 효과
	_shake_tween = create_tween()
	_shake_tween.tween_property(sprite, "scale", Vector2(1.2, 0.8), 0.05)
	_shake_tween.tween_property(sprite, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_ELASTIC)

	# 넉백
	if _attacker:
		var knockback = _attacker.position.direction_to(position) * 80.0
		velocity = knockback

func _on_died():
	MessageBus.log_kill("슬라임")
	set_physics_process(false)
	hitbox.monitoring = false
	hurtbox.can_be_hurt = false
	collision_layer = 0
	collision_mask = 0
	# 진행 중인 피격 Tween 정리
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	# 사망 파티클 스폰 (부모 씬에 추가하여 enemy 삭제 후에도 유지)
	_spawn_death_particles()
	# 사망 애니메이션
	_death_tween = create_tween()
	_death_tween.set_parallel(true)
	_death_tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	_death_tween.tween_property(sprite, "scale", Vector2(1.5, 0.2), 0.4)
	await _death_tween.finished
	queue_free()

func _spawn_death_particles():
	## 사망 시 파편 파티클 (4~6개의 작은 사각형이 튀어나감)
	var parent = get_parent()
	if not parent:
		return
	var particle_count = randi_range(4, 6)
	var colors = [Color(0.3, 0.8, 0.3, 1.0), Color(0.2, 0.6, 0.2, 1.0), Color(0.5, 1.0, 0.3, 1.0)]
	for i in range(particle_count):
		var particle = ColorRect.new()
		particle.size = Vector2(2, 2)
		particle.color = colors[i % colors.size()]
		particle.position = global_position - Vector2(1, 1)
		particle.z_index = 5
		parent.add_child(particle)
		# 랜덤 방향으로 튀어나감
		var angle = randf() * TAU
		var dist = randf_range(12.0, 24.0)
		var target_pos = particle.position + Vector2(cos(angle), sin(angle)) * dist
		var tween = parent.create_tween().set_parallel(true)
		tween.tween_property(particle, "position", target_pos, randf_range(0.3, 0.6)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "modulate:a", 0.0, randf_range(0.4, 0.7))
		tween.tween_property(particle, "position:y", target_pos.y + randf_range(4.0, 8.0), randf_range(0.3, 0.6)).set_delay(0.1)
		# 파티클 자동 제거
		tween.chain().tween_callback(particle.queue_free)

func _exit_tree():
	# 씬 전환 시 Tween 정리
	if _death_tween and _death_tween.is_valid():
		_death_tween.kill()
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()

func _find_player():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
