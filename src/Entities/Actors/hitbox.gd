class_name Hitbox
extends Area2D

## 공격 판정 영역. Hurtbox와 겹치면 데미지를 준다.

@export var damage: int = 10

func _ready():
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D):
	if area is Hurtbox:
		area.take_hit(damage, get_parent())
