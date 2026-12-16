class_name GuideBar
extends Panel
## 화면 위쪽 안내 줄. 지금 해야 할 일 한 줄 + 「취소」. 빈 글이면 숨는다.

signal cancel_pressed

const RECT := Rect2(16, 62, 608, 22)

var _text: Label
var _cancel: Button


func _ready() -> void:
	position = RECT.position
	size = RECT.size
	_text = UI.label("", Vector2(6, 3), 10, self)
	_text.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	_cancel = UI.button("취소", Vector2(RECT.size.x - 40, 1), func(): cancel_pressed.emit(), self)
	_cancel.add_theme_font_size_override("font_size", 9)
	visible = false


## can_cancel = false면 취소 버튼 숨김 (완성 표시 등).
func show_step(text: String, can_cancel := true) -> void:
	visible = text != ""
	_text.text = text
	_cancel.visible = can_cancel
