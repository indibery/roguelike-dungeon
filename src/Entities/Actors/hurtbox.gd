class_name Hurtbox
extends Area2D

## 피격 판정 영역. 이 영역에 Hitbox가 닿으면 데미지를 받음.

signal hurt(damage: int, attacker: Node2D)

@export var invincible_time: float = 0.5

var can_be_hurt: bool = true

func _ready():
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D):
	# 발사체(물방울 등)가 닿으면 데미지 처리
	if area.has_method("get") and area.get("damage") != null:
		var damage_value = area.get("damage")
		take_hit(damage_value, area)

func take_hit(damage: int, attacker: Node2D):
	if not can_be_hurt:
		return
	hurt.emit(damage, attacker)
	_start_invincibility()

func _start_invincibility():
	can_be_hurt = false
	var timer = get_tree().create_timer(invincible_time)
	await timer.timeout
	can_be_hurt = true
