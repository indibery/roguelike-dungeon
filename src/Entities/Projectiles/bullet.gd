extends Area2D

## 플레이어가 발사하는 총알 발사체

@export var speed: float = 180.0
@export var damage: int = 25
@export var max_distance: float = 24.0  # 캐릭터 1.5명 정도 거리

var direction: Vector2 = Vector2.RIGHT
var traveled_distance: float = 0.0
var _is_destroying: bool = false
var _destroy_tween: Tween = null

@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta):
	var movement = direction * speed * delta
	position += movement
	traveled_distance += movement.length()

	# 최대 거리 도달 시 소멸
	if traveled_distance >= max_distance:
		_destroy()

func setup(start_pos: Vector2, dir: Vector2, dmg: int):
	position = start_pos
	direction = dir.normalized()
	damage = dmg
	rotation = direction.angle()

func _on_body_entered(body: Node2D):
	# 벽에 부딪히면 소멸
	if body.is_in_group("wall"):
		_destroy()

func _on_area_entered(area: Area2D):
	# 적의 Hurtbox에 맞으면 소멸 (데미지는 Hurtbox에서 처리)
	if area is Hurtbox:
		_create_hit_effect()
		_destroy()

func _create_hit_effect():
	# 타격 시 총알이 터지는 이펙트 (크기 변화 없이 밝게만)
	if _is_destroying:
		return
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 2.0, 2.5, 1.0), 0.05)

func _destroy():
	if _is_destroying:
		return
	_is_destroying = true
	set_physics_process(false)  # 이동 중단
	# 크기 변화 없이 페이드아웃만
	_destroy_tween = create_tween().set_parallel(true)
	_destroy_tween.tween_property(sprite, "modulate", Color(1.5, 2.0, 2.5, 1.0), 0.03)
	_destroy_tween.tween_property(sprite, "modulate:a", 0.0, 0.05)
	await _destroy_tween.finished
	queue_free()

func _exit_tree():
	# 씬 전환 시 Tween 정리
	if _destroy_tween and _destroy_tween.is_valid():
		_destroy_tween.kill()
