class_name CountPopup
extends Control
## 「몇 개 쓸까?」 팝업. 화면 전체를 덮어 뒤를 막고, − n + 로 min_value~max_value 중 고른다.
## describe(n)이 있으면 숫자 아래에 설명(예: 결과 개수)을 보여 준다.

const BOX := Rect2(200, 108, 240, 134)

var title := ""
var max_value := 1
var min_value := 1
var describe: Callable
var on_ok: Callable = func(_n): pass
var _value := 1
var _num: Label
var _desc: Label


static func open(parent: Node, text: String, maxv: int, cb: Callable, minv := 1, desc: Callable = Callable()) -> CountPopup:
	var p := CountPopup.new()
	p.title = text
	p.max_value = maxv
	p.min_value = minv
	p.describe = desc
	p.on_ok = cb
	parent.add_child(p)
	return p


func _ready() -> void:
	size = Vector2(640, 360)
	z_index = UI.Z_WINDOW
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	UI.label(title, Vector2(10, 8), box, "TitleLabel")
	UI.button("−", Vector2(66, 25), func(): _set_value(_value - 1), box)
	_num = UI.label("", Vector2(88, 29), box)
	_num.size.x = 64
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.button("+", Vector2(152, 25), func(): _set_value(_value + 1), box)
	_desc = UI.label("", Vector2(10, 52), box)
	UI.button("확인", Vector2(76, 105), func():
		on_ok.call(_value)
		queue_free(), box, "PrimaryButton")
	UI.button("취소", Vector2(128, 105), queue_free, box)
	_set_value(max_value)


func _set_value(v: int) -> void:
	_value = clampi(v, min_value, max_value)
	_num.text = "%d / %d" % [_value, max_value]
	if describe.is_valid():
		_desc.text = describe.call(_value)
