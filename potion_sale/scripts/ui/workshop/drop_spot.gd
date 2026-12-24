class_name DropSpot
extends DropZone
## 배경 그림 위의 보이지 않는 놓기 영역. 여기에 쓸 수 있는 아이템을 끄는 동안 테두리가 뜬다.

const LINE_COLOR := Color(1, 0.85, 0.3)
const LINE_WIDTH := 2.0

var marked := false:      ## 켜 두면 끌지 않아도 테두리가 보인다
	set(value):
		marked = value
		queue_redraw()
## 테두리를 띄울 아이템인가. 비워 두면 accept와 같다. 받아서 안 되는 이유를 알려 주는 곳은 따로 정한다.
var suits: Callable
var _drag_ok := false


func _init() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_drag_ok = shows_line_for(get_viewport().gui_get_drag_data())
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		_drag_ok = false
		queue_redraw()


func shows_line_for(data: Variant) -> bool:
	if not _can_drop_data(Vector2.ZERO, data):
		return false
	return not suits.is_valid() or suits.call(data["item"])


func _draw() -> void:
	if marked or _drag_ok:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-LINE_WIDTH / 2), LINE_COLOR, false, LINE_WIDTH)
