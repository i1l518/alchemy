class_name DropSlot
extends PanelContainer
## 끌어온 것을 받는 자리 (도구, 솥, 손님, 던전).
## accepts에 든 kind만 받는다. 드래그가 시작되면 받을 수 있는 자리가 밝게 빛난다.

signal item_dropped(data: Dictionary)

@export var slot_name := ""
@export var accepts: PackedStringArray = []

const BORDER := Color("5a5470")
const BORDER_HIGHLIGHT := Color("f5d76e")

var _style := StyleBoxFlat.new()
var _label := Label.new()


func _ready() -> void:
	# 만든 쪽에서 크기를 정했으면 그대로 둔다.
	custom_minimum_size.x = maxf(custom_minimum_size.x, 72)
	custom_minimum_size.y = maxf(custom_minimum_size.y, 56)
	_style.bg_color = Color("2e2a38")
	_style.border_color = BORDER
	_style.set_border_width_all(1)
	add_theme_stylebox_override("panel", _style)

	_label.text = slot_name
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_label)


## 긴 글(손님 사연 등)을 줄바꿈해 보여주는 넓은 자리로 만든다.
func use_wrap(width: float) -> void:
	custom_minimum_size.x = width
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style.set_content_margin_all(6)


## 자리 이름 아래에 상태 줄을 붙인다. (예: "건조 중 2개")
func set_detail(detail: String) -> void:
	_label.text = slot_name if detail == "" else "%s\n%s" % [slot_name, detail]


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and accepts.has(data.get("kind", ""))


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_dropped.emit(data)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			if is_visible_in_tree() and _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data()):
				_style.border_color = BORDER_HIGHLIGHT
				_style.set_border_width_all(2)
		NOTIFICATION_DRAG_END:
			_style.border_color = BORDER
			_style.set_border_width_all(1)
