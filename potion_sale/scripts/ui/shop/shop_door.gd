class_name ShopDoor
extends TextureButton
## 상점 문. 문짝과 문빛 시트의 프레임을 함께 넘기고, 클릭 자리를 문 모양에 맞춘다.
## (상점 화면·빛 명세서 4장) 누르면 무엇을 할지는 상점 화면이 정한다.

const FRAMES := 5   ## 0 = 닫힘, 4 = 다 열림
const FRAME_SECONDS := 0.08
const CLOSED_RECT := Rect2(464, 66, 74, 142)
const OPEN_RECT := Rect2(464, 48, 156, 174)

@export var sheets: Array[Sprite2D] = []


func _ready() -> void:
	show_frame(0)


func show_frame(frame: int) -> void:
	for sheet in sheets:
		sheet.frame = frame
	var rect := CLOSED_RECT if frame == 0 else OPEN_RECT
	position = rect.position
	size = rect.size


func open() -> void:
	await _play(range(FRAMES))


func close() -> void:
	await _play(range(FRAMES - 1, -1, -1))


## 마우스를 올렸을 때 글. 비우면 누를 수 없는 때라는 뜻으로 손 모양도 뺀다.
func set_hint(text: String) -> void:
	tooltip_text = text
	mouse_default_cursor_shape = CURSOR_ARROW if text == "" else CURSOR_POINTING_HAND


func _play(frames: Array) -> void:
	var tween := create_tween()
	for f in frames:
		tween.tween_callback(show_frame.bind(f))
		tween.tween_interval(FRAME_SECONDS)
	await tween.finished
