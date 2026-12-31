class_name ManualPanel
extends Control
## 수동 전처리 조작 패널의 공통 부분 (전처리 명세서 3장).
## 화면을 덮고, 도구별 조작(area)을 need번 채우면 완료된다. 실수할수록 재료 품질이 덜 오르거나 내려간다 (CraftScore).
## 첫 조작 전에는 닫으면 취소 (재료는 서랍에 그대로). 첫 조작 뒤에는 닫을 수도, 다른 방으로 갈 수도 없다 (busy).
## 재료 그림은 진행에 따라 3단계로 바뀐다. 그림이 없으면 색 박스 임시 그림.

signal busy(on: bool)   ## 첫 조작에 true, 완료에 false

const BOX := Rect2(150, 44, 340, 272)
const AREA := Rect2(10, 40, 320, 190)
const WARNING_SEC := 2.0   ## 실수 경고가 떠 있는 시간
const WARNING_POS := Vector2(0, 4)   ## 조작 영역 위쪽 가운데. 손을 보는 눈에 바로 들어오게
const WARNING_COLOR := Color("e0705f")
const POP_SCALE := 1.8
const POP_SEC := 0.25
const SHAKE := 5.0
const STAGE_NAMES := {"mortar": ["덩어리", "부스러기", "가루"], "knife": ["통째", "반쯤 썬", "다 썬"], "pot": ["찬물", "데워짐", "끓음"]}

var tool := ""
var batch: Array = []
var need := 1
var progress := 0.0
var area: Control
var mistakes := 0
var _info: Label
var _notice: Label
var _warning: Label
var _warning_timer: Timer
var _pop: Tween
var _started := false
var _done := false
var _close_btn: Button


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
	size = Vector2(640, 360)
	z_index = UI.Z_WINDOW
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	var e := Preprocess.tool_data(tool)
	UI.label("%s — %s %d개 → %d개" % [e["name"], DB.ingredients[batch[0]["id"]]["name"], batch.size(),
		Preprocess.output_count(tool, batch.size())], Vector2(10, 8), box, "TitleLabel")
	_info = UI.label("", Vector2(10, 23), box)
	_notice = UI.label("", Vector2(10, BOX.size.y - 25), box)
	_warning_timer = Timer.new()
	_warning_timer.one_shot = true
	_warning_timer.wait_time = WARNING_SEC
	_warning_timer.timeout.connect(func(): _warning.text = "")
	add_child(_warning_timer)
	area = Control.new()
	area.position = AREA.position
	area.size = AREA.size
	area.clip_contents = true
	area.draw.connect(_draw_area)
	area.gui_input.connect(_area_input)
	box.add_child(area)
	_warning = UI.label("", AREA.position + WARNING_POS, box, "TitleLabel")
	_warning.size = Vector2(AREA.size.x, 16)
	_warning.pivot_offset = _warning.size / 2.0
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.mouse_filter = MOUSE_FILTER_IGNORE
	_warning.add_theme_color_override("font_color", WARNING_COLOR)
	_close_btn = UI.button("닫기 (취소)", Vector2(BOX.size.x - 82, BOX.size.y - 29), queue_free, box)
	_update()


func hint() -> String:
	return ""


func unit() -> String:
	return "번"


func tool_ease() -> int:
	return int(Preprocess.tool_data(tool)["ease"])


## 첫 조작. 이제 취소할 수 없다.
func begin() -> void:
	if _started:
		return
	_started = true
	_close_btn.disabled = true
	busy.emit(true)


func mistake(text: String) -> void:
	if _done:
		return
	begin()
	mistakes += 1
	_show_warning(text)
	_warning_timer.start()   # 또 실수하면 처음부터 다시 잰다
	_update()


## 실수할 때마다 글자가 하얗게 커졌다가 흔들리며 돌아온다. 이미 떠 있어도 처음부터 다시 튄다.
func _show_warning(text: String) -> void:
	if _pop:
		_pop.kill()
	var home := AREA.position + WARNING_POS
	_warning.text = text
	_warning.position = home
	_warning.scale = Vector2.ONE * POP_SCALE
	_warning.modulate = Color(3, 3, 3)
	_pop = create_tween().set_parallel()
	_pop.tween_property(_warning, "scale", Vector2.ONE, POP_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop.tween_property(_warning, "modulate", Color.WHITE, POP_SEC)
	_pop.tween_method(func(t: float): _warning.position.x = home.x + sin(t * TAU * 3.0) * SHAKE * (1.0 - t), 0.0, 1.0, POP_SEC * 1.5)


func add_progress(amount: float) -> void:
	if _done or amount <= 0.0:
		return
	begin()
	progress = minf(progress + amount, need)
	_update()
	if progress >= need - 0.001:
		_done = true
		Preprocess.finish_manual(batch, tool, CraftScore.change(mistakes))
		busy.emit(false)
		queue_free()


func stage() -> int:
	return clampi(int(progress / need * 3.0), 0, 2)


func _update() -> void:
	_info.text = "%s   %d / %d%s   (%s)" % [hint(), int(progress), need, unit(), STAGE_NAMES[tool][stage()]]
	_notice.text = "" if _started else "시작하면 취소할 수 없다"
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
