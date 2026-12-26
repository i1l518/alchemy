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
	theme_type_variation = "Bar"
	_text = UI.label("", Vector2(10, 5), self, "TitleLabel")
	_cancel = UI.button("취소", Vector2(RECT.size.x - 44, 2), func(): cancel_pressed.emit(), self, "SmallButton")
	visible = false


## can_cancel = false면 취소 버튼 숨김 (완성 표시 등).
func show_step(text: String, can_cancel := true) -> void:
	visible = text != ""
	_text.text = text
	_cancel.visible = can_cancel
