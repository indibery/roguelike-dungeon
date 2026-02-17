extends Area2D

signal portal_entered

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_timer: Timer = $AnimationTimer

var rotation_speed: float = 2.0
var pulse_speed: float = 3.0
var base_scale: float = 1.0
var _loop_tween: Tween = null
var _flash_tween: Tween = null

func _ready():
	add_to_group("portal")
	body_entered.connect(_on_body_entered)
	animation_timer.timeout.connect(_on_animation_timeout)
	animation_timer.start()

	# 초기 파티클 효과 (스케일 애니메이션)
	_loop_tween = create_tween().set_loops()
	_loop_tween.tween_property(sprite, "scale", Vector2(1.2, 1.2), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_loop_tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _exit_tree():
	# 무한 루프 Tween 정리 (메모리 누수 방지)
	if _loop_tween and _loop_tween.is_valid():
		_loop_tween.kill()
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

var _particle_timer: float = 0.0

func _process(delta):
	sprite.rotate(rotation_speed * delta)
	# 포탈 주변 떠다니는 빛 파티클
	_particle_timer += delta
	if _particle_timer >= 0.3:
		_particle_timer = 0.0
		_spawn_ambient_particle()

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		# 포털 진입 이펙트
		var tween = create_tween()
		tween.tween_property(body, "modulate:a", 0.0, 0.5)
		await tween.finished

		portal_entered.emit()

		# 플레이어 원상복구
		body.modulate.a = 1.0

func _spawn_ambient_particle():
	## 포탈 주변에 떠오르는 작은 빛 파티클
	var particle = ColorRect.new()
	particle.size = Vector2(1, 1)
	var colors = [Color(0.5, 0.5, 1.0, 0.8), Color(0.7, 0.4, 1.0, 0.8), Color(0.3, 0.7, 1.0, 0.8)]
	particle.color = colors[randi() % colors.size()]
	# 포탈 주변 랜덤 위치에서 시작
	var offset = Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))
	particle.position = offset - Vector2(0.5, 0.5)
	particle.z_index = -1
	add_child(particle)
	# 위로 떠오르며 페이드아웃
	var tween = create_tween().set_parallel(true)
	tween.tween_property(particle, "position:y", offset.y - randf_range(8.0, 14.0), randf_range(0.8, 1.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(particle, "modulate:a", 0.0, randf_range(0.6, 1.2))
	tween.chain().tween_callback(particle.queue_free)

func _on_animation_timeout():
	# 이전 반짝임 Tween 정리 후 새로 생성
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 2.0, 1.0), 0.2)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
