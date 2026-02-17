extends CanvasLayer

## 일시정지 메뉴 - ESC로 토글

@onready var panel: Control = $Panel
@onready var resume_btn: Button = $Panel/VBox/ResumeButton
@onready var menu_btn: Button = $Panel/VBox/MenuButton
@onready var quit_btn: Button = $Panel/VBox/QuitButton

func _ready():
	panel.visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	resume_btn.pressed.connect(_on_resume)
	menu_btn.pressed.connect(_on_menu)
	quit_btn.pressed.connect(_on_quit)
	layer = 10

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()

func toggle_pause():
	var is_paused = !get_tree().paused
	get_tree().paused = is_paused
	panel.visible = is_paused

func _on_resume():
	toggle_pause()

func _on_menu():
	get_tree().paused = false
	SceneTransition.change_scene("res://src/UI/main_menu.tscn")

func _on_quit():
	get_tree().quit()
