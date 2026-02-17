extends Area2D

## 맵에 떨어진 아이템. 플레이어가 접촉하면 줍는다.

@export var item_data: ItemData

@onready var sprite: Sprite2D = $Sprite2D
@onready var question_label: Label = $QuestionLabel
@onready var question_bg: PanelContainer = $QuestionBG

var num1: int = 0
var num2: int = 0
var correct_answer: int = 0
var user_answer: int = 0
var _is_picked_up: bool = false
var _bob_tween: Tween = null

func _ready():
	body_entered.connect(_on_body_entered)
	if item_data and item_data.icon:
		sprite.texture = item_data.icon

	# 칼/신발은 구구단 문제 생성
	if item_data and (item_data.type == ItemData.Type.WEAPON or item_data.type == ItemData.Type.SHOES):
		_generate_quiz()
	else:
		question_label.visible = false
		question_bg.visible = false

	# 살짝 위아래로 흔들리는 애니메이션
	_bob_tween = create_tween().set_loops()
	_bob_tween.tween_property(sprite, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	_bob_tween.tween_property(sprite, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)

func _exit_tree():
	# 무한 루프 Tween 정리 (메모리 누수 방지)
	if _bob_tween and _bob_tween.is_valid():
		_bob_tween.kill()

func _generate_quiz():
	# 랜덤 구구단 문제 생성 (2~9단)
	num1 = randi_range(2, 9)
	num2 = randi_range(2, 9)
	correct_answer = num1 * num2

	# 60% 정답, 40% 오답
	var shown_answer: int
	if randf() < 0.6:
		# 정답 표시
		shown_answer = correct_answer
	else:
		# 오답 표시 (정답 ±1~3)
		var offset = randi_range(1, 3)
		if randf() < 0.5:
			shown_answer = correct_answer + offset
		else:
			shown_answer = max(1, correct_answer - offset)

	user_answer = shown_answer
	question_label.text = "%d×%d=%d" % [num1, num2, shown_answer]
	question_label.visible = true
	question_bg.visible = true

func _unhandled_input(event):
	# 아이템이 보일 때만 숫자 입력 받기
	if not visible or not question_label.visible:
		return

	if event is InputEventKey and event.pressed:
		# 0~9 숫자 키 입력
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			var digit = event.keycode - KEY_0
			user_answer = user_answer * 10 + digit
			question_label.text = "%d×%d=%d" % [num1, num2, user_answer]
			get_viewport().set_input_as_handled()

		# Backspace: 마지막 자리 지우기
		elif event.keycode == KEY_BACKSPACE:
			user_answer = user_answer / 10
			if user_answer == 0:
				question_label.text = "%d×%d=?" % [num1, num2]
			else:
				question_label.text = "%d×%d=%d" % [num1, num2, user_answer]
			get_viewport().set_input_as_handled()

func _physics_process(_delta):
	# body_entered는 최초 접촉 시에만 발동하므로,
	# 겹쳐 있는 동안 지속적으로 줍기를 시도한다 (인벤토리 풀일 때 재시도)
	if _is_picked_up:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_try_pickup(body)
			break

func _on_body_entered(body):
	if body.is_in_group("player"):
		_try_pickup(body)

func _try_pickup(body):
	if _is_picked_up:
		return
	# 포션은 인벤토리에 추가
	if item_data.type == ItemData.Type.HEAL:
		var inv = body.get_node_or_null("Inventory") as Inventory
		if inv and inv.add_item(item_data):
			_is_picked_up = true
			_pickup_effect()

	# 칼/신발은 정답 확인 후 즉시 적용
	elif item_data.type == ItemData.Type.WEAPON or item_data.type == ItemData.Type.SHOES:
		var is_correct = (user_answer == correct_answer)
		_apply_item_effect(body, is_correct)
		_is_picked_up = true
		_pickup_effect()

func _pickup_effect():
	# 줍기 이펙트
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.15)
	tween.tween_property(sprite, "position:y", -8.0, 0.15)
	await tween.finished
	queue_free()

func _apply_item_effect(player: Node2D, is_correct: bool):
	if item_data.type == ItemData.Type.WEAPON:
		# 칼: 정답 +2, 오답 -3
		var bonus = 2 if is_correct else -3
		player.boost_attack(bonus)
		player.flash_effect(is_correct)
		MessageBus.log_msg("공격력 %+d! (정답: %s)" % [bonus, "✓" if is_correct else "✗"],
			Color(0.3, 1.0, 0.3) if is_correct else Color(1.0, 0.3, 0.3))

	elif item_data.type == ItemData.Type.SHOES:
		# 신발: 정답 +3 속도, 오답 -5 속도
		var bonus = 3 if is_correct else -5
		player.boost_speed(bonus)
		player.flash_effect(is_correct)
