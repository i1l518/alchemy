class_name RecipeBook
extends Control
## 레시피북 패널. 아는 물약마다 [아이콘] 이름 = 재료 아이콘들 [태그] (− n +) [제조 시작].
## 손질된 재료가 모자라면 줄이 흐려지고 버튼이 꺼진다. 개수 칸은 솥 용량이 2 이상일 때만.

const BOX := Rect2(40, 50, 560, 290)

var on_start: Callable = func(_pid, _n): pass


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
	UI.label("레시피북 (아는 레시피 %d개, 손질된 재료만 씀)" % Game.known_recipes.size(), Vector2(8, 4), 10, box)
	UI.button("닫기", Vector2(BOX.size.x - 44, 2), queue_free, box)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 26)
	scroll.size = BOX.size - Vector2(16, 32)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for pid in Game.known_recipes:
		list.add_child(_row(pid))


func _row(pid: String) -> Control:
	var p: Dictionary = DB.potions[pid]
	var maxn := CraftGuide.max_count(pid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(_icon(Game.make_potion(pid, 50)))
	var title := UI.label(p["name"] + " =", Vector2.ZERO, 9)
	title.custom_minimum_size = Vector2(96, 32)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	var ings := HBoxContainer.new()
	ings.custom_minimum_size = Vector2(110, 32)
	for ing in p["recipe"]:
		var it := Game.make_ingredient(ing, 50)
		it["processed"] = true
		var icon := _icon(it)
		if CraftGuide.usable(ing).is_empty():
			icon.modulate = Color(1, 0.4, 0.4, 0.6)
		ings.add_child(icon)
	row.add_child(ings)
	var tags := UI.label("[%s]" % ", ".join(p["tags"]), Vector2.ZERO, 8)
	tags.custom_minimum_size = Vector2(110, 32)
	tags.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tags)
	var n := [1]
	var cap: int = Crafting.cauldron()["capacity"]
	var num := UI.label("", Vector2.ZERO, 9)
	if cap >= 2:
		var minus := UI.button("−", Vector2.ZERO, func():
			n[0] = maxi(1, n[0] - 1)
			num.text = "%d개" % n[0])
		var plus := UI.button("+", Vector2.ZERO, func():
			n[0] = mini(maxi(1, maxn), n[0] + 1)
			num.text = "%d개" % n[0])
		minus.disabled = maxn < 2
		plus.disabled = maxn < 2
		num.text = "1개"
		num.custom_minimum_size = Vector2(26, 0)
		row.add_child(minus)
		row.add_child(num)
		row.add_child(plus)
	var start := UI.button("제조 시작", Vector2.ZERO, func():
		on_start.call(pid, n[0])
		queue_free())
	start.disabled = maxn < 1
	row.add_child(start)
	if maxn < 1:
		title.modulate.a = 0.5
		tags.modulate.a = 0.5
	return row


func _icon(it: Dictionary) -> ItemIcon:
	var icon := ItemIcon.create(it)
	icon.draggable = false
	icon.show_quality = false
	return icon
