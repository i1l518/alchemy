class_name ChopPanel
extends ManualPanel
## 칼: 도마 위에서 위→아래로 드래그하면 한 번 썬다. 한 번 누를 때 한 번만 센다.

const BOARD := Rect2(70, 110, 180, 60)
const CHOP_DIST := 40.0

var _start_y := 0.0
var _pressed := false
var _counted := false
var _knife := Vector2(160, 60)


func hint() -> String:
	return "도마 위에서 위에서 아래로 긋는다"


func _area_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_pressed = e.pressed
		_counted = false
		_start_y = e.position.y
	elif e is InputEventMouseMotion:
		_knife = e.position
		if _pressed and not _counted and e.position.y - _start_y >= CHOP_DIST and BOARD.grow(20).has_point(e.position):
			_counted = true
			add_progress(1.0)
		area.queue_redraw()


func _draw_area() -> void:
	area.draw_rect(BOARD, Color(0.6, 0.45, 0.3))
	area.draw_rect(BOARD, Color(0.3, 0.2, 0.12), false, 2)
	draw_material(BOARD.get_center() - Vector2(0, 6), 50)
	area.draw_rect(Rect2(_knife + Vector2(-3, -40), Vector2(6, 30)), Color(0.4, 0.28, 0.18))
	area.draw_rect(Rect2(_knife + Vector2(-8, -10), Vector2(16, 12)), Color(0.8, 0.82, 0.85))
