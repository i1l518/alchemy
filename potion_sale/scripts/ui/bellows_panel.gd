class_name BellowsPanel
extends ManualPanel
## 냄비: 풀무를 누르면 불이 세지고 가만두면 약해진다. 누른 뒤 불이 알맞은 구간에 있어야 한다.
## 횟수를 채우면 끓어서 완료.

const POT := Rect2(110, 40, 100, 60)
const BELLOWS := Rect2(120, 130, 80, 40)
const GAUGE := Rect2(240, 40, 16, 130)
const HEAT_START := 0.5
const HEAT_UP := 0.15
const COOL_PER_SEC := 0.3
const GOOD_CENTER := 0.6
const GOOD_HALF := 0.15
const HEAT_LOSS := 6.0

var heat := HEAT_START
var _begun := false   ## 처음 누를 때까지는 불이 식지 않는다
var _squeeze := false


func hint() -> String:
	return "불이 초록 구간에 있게 풀무를 누른다"


func _good_half() -> float:
	return GOOD_HALF * CraftScore.tolerance(tool_ease())


func _process(delta: float) -> void:
	if _begun:
		heat = maxf(0.0, heat - COOL_PER_SEC * delta)
		area.queue_redraw()


func _area_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_squeeze = e.pressed and BELLOWS.has_point(e.position)
		if _squeeze:
			press()
		area.queue_redraw()


func press() -> void:
	_begun = true
	heat = minf(1.0, heat + HEAT_UP)
	if absf(heat - GOOD_CENTER) > _good_half() + 0.001:
		mistake(HEAT_LOSS, "불이 너무 세다!" if heat > GOOD_CENTER else "불이 너무 약하다!")
	add_progress(1.0)


func _draw_area() -> void:
	area.draw_rect(Rect2(POT.position.x + 10, POT.end.y, POT.size.x - 20, 20), Color(1.0, 0.45 + heat * 0.3, 0.1, 0.3 + heat * 0.7))
	area.draw_rect(POT, Color(0.3, 0.3, 0.32))
	draw_material(POT.get_center() - Vector2(0, 10), 40)
	var b := BELLOWS.grow(-4) if _squeeze else BELLOWS
	area.draw_rect(b, Color(0.55, 0.35, 0.2))
	area.draw_rect(GAUGE, Color(0.15, 0.1, 0.1))
	var top := minf(1.0, GOOD_CENTER + _good_half())
	var low := maxf(0.0, GOOD_CENTER - _good_half())
	area.draw_rect(Rect2(GAUGE.position.x, GAUGE.end.y - GAUGE.size.y * top, GAUGE.size.x, GAUGE.size.y * (top - low)), Color("557064"))
	var h := GAUGE.size.y * heat
	area.draw_rect(Rect2(GAUGE.position.x + 5, GAUGE.end.y - h, GAUGE.size.x - 10, h), Color(1.0, 0.5, 0.15))
