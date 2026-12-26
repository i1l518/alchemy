class_name CustomerBubble
extends Panel
## 손님 말풍선. 손님이 카운터에 있을 때만 보인다.

signal answered   ## "의뢰 받기" 또는 "돌려보내기"를 눌렀다
signal bought     ## 정보 상인에게 샀다

const RECT := Rect2(130, 30, 380, 84)

var _text: Label
var _button: Button
var _buy: Button


func _ready() -> void:
	position = RECT.position
	size = RECT.size
	z_index = UI.Z_WINDOW   # 알림 글이 말을 가리지 않게
	_text = UI.label("", Vector2(12, 9), self)
	_text.size = Vector2(RECT.size.x - 24, 46)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button = UI.button("", Vector2(RECT.size.x - 74, RECT.size.y - 27), answered.emit, self)
	_buy = UI.button("", Vector2(RECT.size.x - 166, RECT.size.y - 27), bought.emit, self)
	visible = false


## c = Selling.current. 비어 있으면 숨는다.
func show_customer(c: Dictionary) -> void:
	visible = not c.is_empty()
	if c.is_empty():
		return
	_buy.visible = c["type"] == "informant"
	if c["type"] == "informant":
		_text.text = "%s\n\"%s\"" % [Informant.NAME, Informant.LINE]
		_buy.text = "%d gold에 사기" % Informant.price()
		_buy.disabled = Game.gold < Informant.price()
		_button.text = "돌려보내기"
	elif c["type"] == "request":
		var r: Dictionary = DB.custom_requests[c["id"]]
		_text.text = "[의뢰] %s\n\"%s\"" % [r["client"], r["text"]]
		_button.text = "의뢰 받기"
	else:
		_text.text = "%s\n\"%s\"" % [DB.customers[c["id"]]["name"], c["line"]]
		_button.text = "돌려보내기"
