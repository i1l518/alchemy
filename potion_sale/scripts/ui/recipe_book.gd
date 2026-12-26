class_name RecipeBook
extends Control
## 레시피북 패널. 아는 물약마다 [아이콘] 이름, 태그 조건, [제조 시작], 그 아래에 제조 기록 (품질 높은 순).
## 기록을 눌러 고르고 「제조 시작」을 누르면 그 기록의 재료를 따라 만들 수 있다.

const BOX := Rect2(40, 50, 560, 290)

var on_start: Callable = func(_pid, _record): pass


static func open(parent: Node, cb: Callable) -> RecipeBook:
	var b := RecipeBook.new()
	b.on_start = cb
	parent.add_child(b)
	return b


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	box.add_theme_stylebox_override("panel", GameWindow.back_style())
	UI.label("레시피북 (아는 레시피 %d개)" % Game.known_recipes.size(), Vector2(8, 4), 10, box)
	UI.button("닫기", Vector2(BOX.size.x - 44, 2), queue_free, box)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 26)
	scroll.size = BOX.size - Vector2(16, 32)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for pid in Game.known_recipes:
		list.add_child(_entry(pid))


func _entry(pid: String) -> Control:
	var entry := VBoxContainer.new()
	entry.add_theme_constant_override("separation", 2)
	var picked := [{}]   # 고른 기록
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var icon := ItemIcon.create(Game.make_potion(pid, 50))
	icon.draggable = false
	icon.show_quality = false
	row.add_child(icon)
	var title := UI.label("%s\n%s" % [DB.potions[pid]["name"], Crafting.condition_text(pid)], Vector2.ZERO, 9)
	title.custom_minimum_size = Vector2(420, 32)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	row.add_child(UI.button("제조 시작", Vector2.ZERO, func():
		on_start.call(pid, picked[0])
		queue_free()))
	entry.add_child(row)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for record in BrewLog.records(pid):
		entry.add_child(_record_button(record, group, picked))
	return entry


## 누르면 고르고, 다시 누르면 푼다. 글자색은 품질 단계 색.
func _record_button(record: Dictionary, group: ButtonGroup, picked: Array) -> Button:
	var b := Button.new()
	b.text = BrewLog.text(record)
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 9)
	b.add_theme_color_override("font_color", Quality.color_of(record["quality"]).lightened(0.3))
	b.tooltip_text = "누르고 「제조 시작」을 누르면 이 기록대로 재료가 나온다"
	b.toggled.connect(func(on):
		if on:
			picked[0] = record
		elif is_same(picked[0], record):
			picked[0] = {})
	return b
