extends Control

@onready var start_btn: Button = $CenterContainer/VBoxContainer/StartButton
@onready var controls_btn: Button = $CenterContainer/VBoxContainer/ControlsButton
@onready var quit_btn: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/VBoxContainer/SubtitleLabel
@onready var controls_panel: PanelContainer = $ControlsPanel
@onready var bgm: AudioStreamPlayer = $BGM

var _title_tween: Tween = null

func _ready():
	start_btn.pressed.connect(_on_start)
	controls_btn.pressed.connect(_on_controls)
	quit_btn.pressed.connect(_on_quit)

	# 조작법 패널 닫기
	controls_panel.visible = false

	# BGM 루프
	bgm.finished.connect(func(): bgm.play())

	# 타이틀 애니메이션: 페이드인 + 약간의 스케일 펀치
	title_label.modulate.a = 0.0
	title_label.pivot_offset = title_label.size / 2.0
	title_label.scale = Vector2(0.8, 0.8)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(title_label, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(title_label, "scale", Vector2(1.0, 1.0), 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# 서브타이틀 페이드인 (약간 지연)
	subtitle_label.modulate.a = 0.0
	var sub_tween = create_tween()
	sub_tween.tween_interval(0.5)
	sub_tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.5)

	# 버튼 순차 페이드인 + 슬라이드
	var buttons = [start_btn, controls_btn, quit_btn]
	for btn in buttons:
		btn.modulate.a = 0.0
		btn.pivot_offset = btn.size / 2.0
	var btn_tween = create_tween()
	btn_tween.tween_interval(0.6)
	for btn in buttons:
		btn_tween.tween_property(btn, "modulate:a", 1.0, 0.25)

	# 타이틀 지속 흔들림 (미묘한 wobble)
	await tween.finished
	_start_title_wobble()

	# 버튼 호버 효과 연결
	for btn in buttons:
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))
		btn.focus_entered.connect(_on_button_hover.bind(btn))
		btn.focus_exited.connect(_on_button_unhover.bind(btn))

func _start_title_wobble():
	# 타이틀이 살짝 위아래로 흔들리는 무한 애니메이션
	title_label.pivot_offset = title_label.size / 2.0
	_title_tween = create_tween().set_loops()
	_title_tween.tween_property(title_label, "rotation", deg_to_rad(-1.0), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_title_tween.tween_property(title_label, "rotation", deg_to_rad(1.0), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_button_hover(btn: Button):
	btn.pivot_offset = btn.size / 2.0
	var tween = create_tween()
	tween.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_button_unhover(btn: Button):
	btn.pivot_offset = btn.size / 2.0
	var tween = create_tween()
	tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_start():
	SceneTransition.change_scene("res://src/Game/game.tscn")

func _on_controls():
	controls_panel.visible = !controls_panel.visible

func _on_quit():
	get_tree().quit()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		if controls_panel.visible:
			controls_panel.visible = false

func _exit_tree():
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
