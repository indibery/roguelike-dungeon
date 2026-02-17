class_name Inventory
extends Node

signal item_added(item: ItemData)
signal item_used(item: ItemData)
signal inventory_changed

@export var max_slots: int = 10

var items: Array[ItemData] = []

func add_item(item: ItemData) -> bool:
	if items.size() >= max_slots:
		return false
	items.append(item)
	item_added.emit(item)
	inventory_changed.emit()
	return true

func use_item(index: int, target: Node) -> bool:
	if index < 0 or index >= items.size():
		return false
	var item = items[index]
	var used = _apply_item(item, target)
	if used:
		items.remove_at(index)
		item_used.emit(item)
		inventory_changed.emit()
	return used

func _apply_item(item: ItemData, target: Node) -> bool:
	match item.type:
		ItemData.Type.HEAL:
			var health = target.get_node_or_null("Health") as Health
			if health and health.current_hp < health.max_hp:
				health.heal(item.value)
				# 스프라이트 복원 (피격으로 희미해진 상태 수정)
				if target.has_method("restore_sprite"):
					target.restore_sprite()
				MessageBus.log_heal("플레이어", item.value)
				return true
			return false
		ItemData.Type.WEAPON:
			if target.has_method("boost_attack"):
				target.boost_attack(item.value)
				return true
			return false
		ItemData.Type.SHOES:
			if target.has_method("boost_speed"):
				target.boost_speed(1.0 + item.value / 100.0)  # value=1이면 1.01배
				return true
			return false
	return false
