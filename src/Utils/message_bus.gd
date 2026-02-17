extends Node

## 전역 메시지 버스 - 게임 이벤트를 UI에 전달

signal message_logged(text: String, color: Color)

func log_msg(text: String, color: Color = Color.WHITE):
	message_logged.emit(text, color)

func log_damage(target_name: String, damage: int, remaining_hp: int = -1):
	if remaining_hp >= 0:
		log_msg("%s에게 %d 데미지! (HP %d)" % [target_name, damage, remaining_hp], Color(1, 0.6, 0.3))
	else:
		log_msg("%s에게 %d 데미지!" % [target_name, damage], Color(1, 0.6, 0.3))

func log_heal(target_name: String, amount: int):
	log_msg("%s HP %d 회복!" % [target_name, amount], Color(0.3, 1, 0.3))

func log_item(item_name: String):
	log_msg("%s 획득!" % item_name, Color(1, 1, 0.3))

func log_item_used(item_name: String):
	log_msg("%s 사용!" % item_name, Color(0.6, 0.9, 1))

func log_kill(target_name: String):
	log_msg("%s 처치!" % target_name, Color(1, 0.3, 0.3))

func log_player_died():
	log_msg("사망했습니다...", Color(1, 0, 0))
