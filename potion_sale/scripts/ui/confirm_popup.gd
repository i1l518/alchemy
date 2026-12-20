class_name ConfirmPopup
extends Control
## 예/아니오 팝업. 화면 전체를 덮어 뒤를 막는다.

const BOX := Rect2(180, 120, 280, 104)

var text := ""
var yes_text := "예"
var no_text := "아니오"
var on_yes: Callable = func(): pass
var on_no: Callable = func(): pass


static func open(parent: Node, msg: String, yes: Callable, no: Callable = func(): pass, yes_label := "예", no_label := "아니오") -> ConfirmPopup:
	var p := ConfirmPopup.new()
	p.text = msg
	p.on_yes = yes
	p.on_no = no
	p.yes_text = yes_label
	p.no_text = no_label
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
	var l := UI.label(text, Vector2(8, 6), 9, box)
	l.size = Vector2(BOX.size.x - 16, 60)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(yes_text, Vector2(40, 72), func():
		queue_free()
		on_yes.call(), box)
	UI.button(no_text, Vector2(160, 72), func():
		queue_free()
		on_no.call(), box)
