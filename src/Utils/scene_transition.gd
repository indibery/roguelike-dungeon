extends CanvasLayer

## 씬 전환 매니저 (Autoload 싱글턴)
## 페이드 인/아웃 효과로 부드러운 씬 전환을 처리한다.

@onready var color_rect: ColorRect = $ColorRect

var _is_transitioning: bool = false

func _ready():
	layer = 100  # 모든 UI 위에 표시
	color_rect.color = Color.BLACK
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 게임 시작 시 페이드인
	color_rect.modulate.a = 1.0
	_fade_in()

func change_scene(path: String, duration: float = 0.4):
	## 페이드아웃 → 씬 교체 → 페이드인
	if _is_transitioning:
		return
	_is_transitioning = true

	# 전환 중 입력 차단
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	# 페이드아웃 (화면 어두워짐)
	var tween = create_tween()
	tween.tween_property(color_rect, "modulate:a", 1.0, duration)
	await tween.finished

	# 씬 교체
	get_tree().paused = false
	get_tree().change_scene_to_file(path)

	# 한 프레임 대기 (새 씬 로드 완료 보장)
	await get_tree().process_frame

	# 페이드인
	_fade_in(duration)

func _fade_in(duration: float = 0.4):
	var tween = create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, duration)
	await tween.finished
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
