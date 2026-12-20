class_name CrankPanel
extends ManualPanel
## 절구: 손잡이를 잡고 원을 그리며 돌린다. 시계 방향만 바퀴로 센다. 손을 떼면 멈추고, 다시 잡으면 이어서.

const CENTER := Vector2(160, 98)
const BOWL_R := 56.0
const HANDLE_R := 48.0
const KNOB_R := 9.0
const GRAB_R := 18.0

var angle := -PI / 2
var grabbing := false


func hint() -> String:
	return "손잡이를 잡고 시계 방향으로 돌린다"


func unit() -> String:
	return "바퀴"


func _knob_pos() -> Vector2:
	return CENTER + Vector2.from_angle(angle) * HANDLE_R


func _area_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		grabbing = e.pressed and e.position.distance_to(_knob_pos()) <= GRAB_R
		area.queue_redraw()
	elif e is InputEventMouseMotion and grabbing:
		var a: float = (e.position - CENTER).angle()
		var d: float = wrapf(a - angle, -PI, PI)
		angle = a
		if d > 0.0:
			add_progress(d / TAU)
		area.queue_redraw()


func _draw_area() -> void:
	area.draw_circle(CENTER, BOWL_R + 4, Color(0.25, 0.17, 0.12))
	area.draw_circle(CENTER, BOWL_R, Color(0.55, 0.4, 0.28))
	draw_material(CENTER, 40)
	area.draw_line(CENTER, _knob_pos(), Color(0.35, 0.24, 0.16), 4)
	area.draw_circle(_knob_pos(), KNOB_R, Color(0.9, 0.75, 0.45) if grabbing else Color(0.75, 0.58, 0.35))
