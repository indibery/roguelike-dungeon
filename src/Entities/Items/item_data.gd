class_name ItemData
extends Resource

enum Type { HEAL, WEAPON, SHOES }

@export var name: String = ""
@export var type: Type = Type.HEAL
@export var value: int = 0  # 회복량 / 공격력 추가 / 속도 증가(%)
@export var description: String = ""
@export var icon: Texture2D
