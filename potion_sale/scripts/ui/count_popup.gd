class_name CountPopup
extends Control
## 「몇 개 쓸까?」 팝업. 화면 전체를 덮어 뒤를 막고, − n + 로 1~max_value 중 고른다.

const BOX := Rect2(220, 130, 200, 86)

var title := ""
var max_value := 1
var on_ok: Callable = func(_n): pass
var _value := 1
var _num: Label


static func open(parent: Node, text: String, maxv: int, cb: Callable) -> CountPopup:
	var p := CountPopup.new()
	p.title = text
	p.max_value = maxv
	p.on_ok = cb
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	UI.label(title, Vector2(8, 4), 9, box)
	UI.button("−", Vector2(40, 26), func(): _set(_value - 1), box)
	_num = UI.label("", Vector2(88, 28), 12, box)
	UI.button("+", Vector2(136, 26), func(): _set(_value + 1), box)
	UI.button("확인", Vector2(40, 58), func():
		on_ok.call(_value)
		queue_free(), box)
	UI.button("취소", Vector2(112, 58), queue_free, box)
	_set(max_value)


func _set(v: int) -> void:
	_value = clampi(v, 1, max_value)
	_num.text = "%d / %d" % [_value, max_value]
