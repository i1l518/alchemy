class_name ManualPanel
extends Control
## 수동 전처리 조작 패널의 공통 부분 (전처리 명세서 3장).
## 화면을 덮고, 도구별 조작(area)을 need번 채우면 완료된다. 실수하면 점수만 깎인다 (CraftScore). 닫으면 취소 (재료는 서랍에 그대로).
## 재료 그림은 진행에 따라 3단계로 바뀐다. 그림이 없으면 색 박스 임시 그림.

const BOX := Rect2(150, 44, 340, 272)
const AREA := Rect2(10, 40, 320, 190)
const STAGE_NAMES := {"mortar": ["덩어리", "부스러기", "가루"], "knife": ["통째", "반쯤 썬", "다 썬"], "pot": ["찬물", "데워짐", "끓음"]}

var tool := ""
var batch: Array = []
var need := 1
var progress := 0.0
var area: Control
var loss := 0.0            ## 실수로 깎인 점수
var _info: Label
var _score: Label
var _warning := ""
var _done := false


static func open(parent: Node, tool_id: String, items: Array) -> ManualPanel:
	var p: ManualPanel
	match tool_id:
		"mortar":
			p = CrankPanel.new()
		"knife":
			p = ChopPanel.new()
		_:
			p = BellowsPanel.new()
	p.tool = tool_id
	p.batch = items
	p.need = HouseLayout.manual_count(int(Preprocess.tool_data(tool_id)["count"]))
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	var e := Preprocess.tool_data(tool)
	UI.label("%s — %s %d개 → %d개" % [e["name"], DB.ingredients[batch[0]["id"]]["name"], batch.size(),
		Preprocess.output_count(tool, batch.size())], Vector2(8, 4), 10, box)
	_info = UI.label("", Vector2(8, 20), 9, box)
	_score = UI.label("", Vector2(8, BOX.size.y - 26), 9, box)
	area = Control.new()
	area.position = AREA.position
	area.size = AREA.size
	area.clip_contents = true
	area.draw.connect(_draw_area)
	area.gui_input.connect(_area_input)
	box.add_child(area)
	UI.button("닫기 (취소)", Vector2(BOX.size.x - 84, BOX.size.y - 30), queue_free, box)
	_update()


func hint() -> String:
	return ""


func unit() -> String:
	return "번"


func tool_ease() -> int:
	return int(Preprocess.tool_data(tool)["ease"])


func mistake(base: float, text: String) -> void:
	if _done:
		return
	loss += CraftScore.loss(base, tool_ease())
	_warning = text
	_update()


func add_progress(amount: float) -> void:
	if _done or amount <= 0.0:
		return
	progress = minf(progress + amount, need)
	_update()
	if progress >= need - 0.001:
		_done = true
		Preprocess.finish_manual(batch, tool, CraftScore.after(loss))
		queue_free()


func stage() -> int:
	return clampi(int(progress / need * 3.0), 0, 2)


func _update() -> void:
	_info.text = "%s   %d / %d%s   (%s)" % [hint(), int(progress), need, unit(), STAGE_NAMES[tool][stage()]]
	_score.text = "손질: %s  %s" % [Quality.name_of(CraftScore.after(loss)), _warning]
	area.queue_redraw()


## 재료 임시 그림: 단계가 오를수록 작게 쪼개진다.
func draw_material(center: Vector2, width: float) -> void:
	var col := ItemIcon.placeholder_color(batch[0]["id"])
	var pieces: int = [1, 3, 7][stage()]
	var w := width / sqrt(pieces)
	for i in pieces:
		var off := Vector2((i % 3 - 1) * w * 0.9, (i / 3 - 1) * w * 0.5) if pieces > 1 else Vector2.ZERO
		area.draw_rect(Rect2(center + off - Vector2(w, w * 0.6) / 2, Vector2(w, w * 0.6)), col)


func _draw_area() -> void:
	pass


func _area_input(_e: InputEvent) -> void:
	pass
