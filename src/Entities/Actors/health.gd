class_name Health
extends Node

signal health_changed(current, maximum)
signal died

@export var max_hp: int = 100

var current_hp: int
var is_dead: bool = false

func _ready():
	current_hp = max_hp

func take_damage(amount: int):
	if is_dead:
		return
	current_hp = maxi(current_hp - amount, 0)
	health_changed.emit(current_hp, max_hp)
	if current_hp <= 0:
		is_dead = true
		died.emit()

func heal(amount: int):
	if is_dead:
		return
	current_hp = mini(current_hp + amount, max_hp)
	health_changed.emit(current_hp, max_hp)
