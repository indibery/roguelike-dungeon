extends CanvasLayer

## 게임 오버 화면 - 통계 표시 + 재시작/메인메뉴 버튼

@onready var panel: Control = $Panel
@onready var score_label: Label = $Panel/VBox/ScoreLabel
@onready var level_label: Label = $Panel/VBox/LevelLabel
@onready var kills_label: Label = $Panel/VBox/KillsLabel
@onready var items_label: Label = $Panel/VBox/ItemsLabel
@onready var time_label: Label = $Panel/VBox/TimeLabel
@onready var restart_btn: Button = $Panel/VBox/RestartButton
@onready var menu_btn: Button = $Panel/VBox/MenuButton

func _ready():
	panel.visible = false
	restart_btn.pressed.connect(_on_restart)
	menu_btn.pressed.connect(_on_menu)
	layer = 10

func show_game_over(final_score: int, final_level: int):
	## 하위 호환용 (기존 호출)
	show_game_over_stats({"score": final_score, "level": final_level})

func show_game_over_stats(stats: Dictionary):
	score_label.text = "점수: %d" % stats.get("score", 0)
	level_label.text = "도달 레벨: %d" % stats.get("level", 1)
	kills_label.text = "처치: %d마리" % stats.get("kills", 0)
	items_label.text = "아이템: %d개 사용" % stats.get("items_used", 0)

	# 플레이 시간 포맷 (분:초)
	var play_time: float = stats.get("play_time", 0.0)
	var minutes = int(play_time) / 60
	var seconds = int(play_time) % 60
	time_label.text = "시간: %d:%02d" % [minutes, seconds]

	panel.visible = true

	# 페이드인
	panel.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.5)

func _on_restart():
	get_tree().paused = false
	SceneTransition.change_scene("res://src/Game/game.tscn")

func _on_menu():
	get_tree().paused = false
	SceneTransition.change_scene("res://src/UI/main_menu.tscn")
