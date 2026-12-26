class_name PotPanel
extends Control
## 솥 화면 (물약 제조·품질 명세서 2장). 재료를 넣고 빼며 태그 합계를 맞춘 뒤 「완성」을 누른다.
## 레시피로 만들 때는 조건과 제조 기록이 보이고, 고른 기록의 재료나 그 물약의 태그가 있는 재료만 나온다 (「모든 재료」로 전부 볼 수 있다).
## 「그만두기」나 방 이동 = 넣은 재료를 모두 돌려받는다.

signal finished(result: Dictionary)

const BOX := Rect2(32, 40, 576, 312)
const POT_AREA := Rect2(190, 26, 200, 130)
const INSIDE_POS := Vector2(204, 162)
const SIDE_X := 404.0
const LIST_Y := 226.0
const OK_COLOR := Color("6eaa78")
const BAD_COLOR := Color("c38890")

var session: PotSession
var _box: Panel
var _area: DropZone
var _inside: HBoxContainer
var _tags: VBoxContainer
var _combo: Label
var _count_text: Label
var _finish_btn: Button
var _grid: ItemGrid
var _show_all := false
var _done := false


static func open(parent: Node, goal := "", plan := {}) -> PotPanel:
	var p := PotPanel.new()
	p.session = PotSession.new(goal, plan)
	parent.add_child(p)
	return p


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = size
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	_box = UI.panel(BOX, self)
	_box.add_theme_stylebox_override("panel", GameWindow.back_style())
	_build_goal()
	_build_pot()
	_build_side()
	_build_list()
	session.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	session.changed.disconnect(_refresh)
	if not _done:
		session.cancel()


func _build_goal() -> void:
	var title := "직접 만들기"
	var text := "태그 합계에 따라\n물약이 정해진다."
	if session.goal != "":
		title = DB.potions[session.goal]["name"]
		text = "조건\n%s\n\n%s" % [Crafting.condition_text(session.goal), _record_text()]
	UI.label(title, Vector2(8, 5), 10, _box)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 28)
	scroll.size = Vector2(178, 172)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var l := UI.label(text, Vector2.ZERO, 9)
	l.custom_minimum_size = Vector2(166, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(l)


## 고른 기록이 있으면 그것만, 없으면 이 물약의 기록 전부 (품질 높은 순).
func _record_text() -> String:
	if not session.plan.is_empty():
		return "고른 기록\n%s" % BrewLog.text(session.plan)
	var list := BrewLog.records(session.goal)
	if list.is_empty():
		return "제조 기록\n아직 없다."
	return "제조 기록\n%s" % "\n".join(list.map(BrewLog.text))


func _build_pot() -> void:
	_area = DropZone.new()
	_area.position = POT_AREA.position
	_area.size = POT_AREA.size
	_area.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_area.accept = func(_it, src): return src == "pot" and not _done
	_area.on_drop = func(it, _src): _put(it)
	_area.draw.connect(_draw_pot)
	_box.add_child(_area)
	_inside = HBoxContainer.new()
	_inside.position = INSIDE_POS
	_inside.add_theme_constant_override("separation", 4)
	_box.add_child(_inside)


func _build_side() -> void:
	_tags = VBoxContainer.new()
	_tags.position = Vector2(SIDE_X, 8)
	_tags.add_theme_constant_override("separation", 0)
	_box.add_child(_tags)
	_combo = UI.label("", Vector2(SIDE_X, 130), 9, _box)
	UI.button("−", Vector2(SIDE_X, 148), _set_count.bind(-1), _box)
	_count_text = UI.label("", Vector2(SIDE_X + 26, 152), 9, _box)
	UI.button("+", Vector2(SIDE_X + 60, 148), _set_count.bind(1), _box)
	_finish_btn = UI.button("완성", Vector2(SIDE_X, 176), _finish, _box)
	UI.button("그만두기", Vector2(SIDE_X + 60, 176), _close, _box)


func _build_list() -> void:
	UI.label("재료 (솥에 끌어다 놓기)", Vector2(8, LIST_Y - 18), 9, _box)
	if session.goal != "":
		var all := CheckBox.new()
		all.text = "모든 재료"
		all.position = Vector2(160, LIST_Y - 22)
		all.add_theme_font_size_override("font_size", 9)
		all.focus_mode = FOCUS_NONE
		all.toggled.connect(_on_show_all)
		_box.add_child(all)
	_grid = ItemGrid.new()
	_grid.source = "pot"
	_grid.pool = func(): return session.usable(_show_all)
	_grid.columns = 16
	_grid.position = Vector2(8, LIST_Y)
	_grid.size = Vector2(BOX.size.x - 16, BOX.size.y - LIST_Y - 6)
	_box.add_child(_grid)


func _on_show_all(on: bool) -> void:
	_show_all = on
	_grid.refresh()


func _put(item: Dictionary) -> void:
	_explain(session.put(item))


func _set_count(step: int) -> void:
	_explain(session.set_count(session.count + step))


func _explain(reason: String) -> void:
	if reason != "":
		Game.notify(reason)


func _refresh() -> void:
	if _done:
		return
	_refresh_inside()
	_refresh_tags()
	_combo.text = "→ %s" % session.combo_text()
	_count_text.text = "%d개" % session.count
	_finish_btn.disabled = not session.can_finish()
	_area.queue_redraw()


## 솥에 든 재료. 누르면 뺀다.
func _refresh_inside() -> void:
	for c in _inside.get_children():
		c.queue_free()
	for item in Crafting.one_set(Game.cauldron):
		var b := Button.new()
		b.custom_minimum_size = ItemIcon.SIZE + Vector2(6, 6)
		b.focus_mode = FOCUS_NONE
		var icon := ItemIcon.create(item)
		icon.passive = true
		icon.position = Vector2(3, 3)
		b.add_child(icon)
		b.tooltip_text = "%s\n누르면 뺀다" % icon.describe()
		b.pressed.connect(session.take_out.bind(item))
		_inside.add_child(b)


## 태그 합계. 레시피로 만들 때는 조건에 맞는 태그는 초록, 안 맞는 태그는 붉게.
func _refresh_tags() -> void:
	for c in _tags.get_children():
		c.queue_free()
	_tags.add_child(UI.label("태그 합계", Vector2.ZERO, 9))
	var sum := Crafting.tag_sum(Game.cauldron)
	if session.goal != "":
		for t in DB.potions[session.goal]["ranges"]:
			sum[t] = sum.get(t, 0)
	for t in sum:
		var l := UI.label("%s %+d" % [t, sum[t]], Vector2.ZERO, 9)
		if session.goal != "":
			l.add_theme_color_override("font_color", OK_COLOR if Crafting.tag_ok(session.goal, t, sum[t]) else BAD_COLOR)
		_tags.add_child(l)


func _finish() -> void:
	if _done or not session.can_finish():
		return
	_done = true
	var r := session.finish()
	_show_result(r)
	finished.emit(r)


## 재료와 손질의 단계를 함께 보여 준다. 점수는 계산에만 쓰고 보여 주지 않는다.
func _show_result(r: Dictionary) -> void:
	for c in _box.get_children():
		c.queue_free()
	var text := "%s ×%d\n\n" % [DB.potions[r["potion"]]["name"], r["count"]]
	if r["potion"] == "failed":
		text += "재료가 서로 어울리지 않았다."
	else:
		text += "재료 %s" % Quality.name_of(r["material"])
		if r["prep"] >= 0:
			text += " · 손질 %s" % Quality.name_of(r["prep"])
		text += "\n→ %s" % Quality.name_of(r["quality"])
	var l := UI.label(text, Vector2(0, 90), 10, _box)
	l.size = Vector2(BOX.size.x, 100)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.button("확인", Vector2(BOX.size.x / 2 - 18, 210), _close, _box)


func _close() -> void:
	queue_free()   # 완성하지 않았으면 _exit_tree에서 재료를 돌려준다


## 솥 임시 그림.
func _draw_pot() -> void:
	var mid := POT_AREA.size.x / 2
	_area.draw_rect(Rect2(mid - 60, 114, 120, 12), Color("9a4f50"))
	_area.draw_rect(Rect2(mid - 70, 38, 140, 78), Color("5d6872"))
	_area.draw_rect(Rect2(mid - 78, 30, 156, 12), Color("433455"))
	var parts := Crafting.one_set(Game.cauldron)
	var liquid := Color("7ca1c0") if parts.is_empty() else ItemIcon.placeholder_color(parts.back()["id"])
	_area.draw_rect(Rect2(mid - 70, 32, 140, 6), liquid)
