class_name DayResult
extends Control
## 하루 결과 창 (06:00). 떠 있는 동안 시계가 멈춘다. 얻은 재료, 돈·명성 변화, 잘못 준 물약 항의, 그 밖의 일.
## 화면 위에 덮어 띄우고 "확인"을 누르면 닫힌다.

const RECT := Rect2(120, 40, 400, 280)

var summary: Dictionary


static func create(s: Dictionary) -> DayResult:
	var d := DayResult.new()
	d.summary = s
	return d


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = UI.Z_RESULT
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(640, 360)
	add_child(dim)
	var p := UI.panel(RECT, self)
	UI.label("%d일차 결과" % summary["day"], Vector2(12, 10), p, "TitleLabel")
	var body := UI.label(_body_text(), Vector2(12, 30), p)
	body.size = Vector2(RECT.size.x - 24, RECT.size.y - 66)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.clip_text = true
	UI.button("확인", Vector2(RECT.size.x - 46, RECT.size.y - 30), queue_free, p, "PrimaryButton")


func _exit_tree() -> void:
	if get_parent() and get_parent().get_children().filter(func(c): return c is DayResult and c != self).is_empty():
		Clock.set_paused("day_result", false)


func _body_text() -> String:
	var s := summary
	var lines: Array = []
	lines.append("돈: %d → %d gold  (판매·의뢰 수입 +%d)" % [s["gold_start"], s["gold_end"], s["income"]])
	lines.append("명성: %.1f → %.1f" % [s["fame_start"], s["fame_end"]])
	var got: Array = []
	for id in s["gathered"]:
		got.append("%s ×%d" % [DB.ingredients[id]["name"], s["gathered"][id]])
	lines.append("얻은 재료: %s" % (", ".join(got) if not got.is_empty() else "없음"))
	if not s["complaints"].is_empty():
		lines.append("")
		lines.append("항의가 들어왔다! (증상에 안 맞는 물약)")
		for c in s["complaints"]:
			lines.append("  %s: %s → -%d gold, 명성 -%.1f" % [c["customer"], c["potion"], c["refund"], c["fame"]])
	if not s["notes"].is_empty():
		lines.append("")
		for n in s["notes"]:
			lines.append(n)
	return "\n".join(lines)
