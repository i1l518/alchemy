class_name CustomerBubble
extends Panel
## 손님 말풍선. 손님이 카운터에 있을 때만 보인다.

signal answered   ## "의뢰 받기" 또는 "돌려보내기"를 눌렀다

const RECT := Rect2(130, 30, 380, 84)

var _text: Label
var _button: Button


func _ready() -> void:
	position = RECT.position
	size = RECT.size
	_text = UI.label("", Vector2(8, 6), 10, self)
	_text.size = Vector2(RECT.size.x - 16, 50)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button = UI.button("", Vector2(RECT.size.x - 90, RECT.size.y - 26), answered.emit, self)
	visible = false


## c = Selling.current. 비어 있으면 숨는다.
func show_customer(c: Dictionary) -> void:
	visible = not c.is_empty()
	if c.is_empty():
		return
	if c["type"] == "request":
		var r: Dictionary = DB.custom_requests[c["id"]]
		_text.text = "[의뢰] %s\n\"%s\"" % [r["client"], r["text"]]
		_button.text = "의뢰 받기"
	else:
		_text.text = "%s\n\"%s\"" % [DB.customers[c["id"]]["name"], c["line"]]
		_button.text = "돌려보내기"
