extends Control
## 공방: 재료를 도구에 끌어다 손질하고, 솥에 넣어 물약을 끓인다.

const PREPPED_BORDER := Color("f5d76e")

var _material_flow: HFlowContainer
var _potion_flow: HFlowContainer
var _rack: DropSlot
var _cauldron: DropSlot
var _cauldron_text: Label
var _book: PanelContainer
var _book_text: Label


func _ready() -> void:
	var box := UI.screen_layout(self, "공방")

	UI.caption(box, "재료 (금색 테두리 = 손질 완료)")
	_material_flow = UI.flow(box)

	var bench := HBoxContainer.new()
	bench.add_theme_constant_override("separation", 6)
	box.add_child(bench)
	for tool in DB.TOOLS:
		var s := UI.slot(DB.TOOLS[tool].name, ["material"])
		s.item_dropped.connect(func(data: Dictionary) -> void: Game.prep(data.id, data.prepped, tool))
		bench.add_child(s)
		if tool == "rack":
			_rack = s

	var spacer := Control.new()
	spacer.custom_minimum_size.x = 12
	bench.add_child(spacer)

	_cauldron = UI.slot(DB.CAULDRONS[Game.cauldron_grade].name, ["material"])
	_cauldron.custom_minimum_size.x = 96
	_cauldron.item_dropped.connect(func(data: Dictionary) -> void: Game.put_in_cauldron(data.id, data.prepped))
	bench.add_child(_cauldron)

	var buttons := VBoxContainer.new()
	bench.add_child(buttons)
	buttons.add_child(UI.button("끓이기", Game.brew))
	buttons.add_child(UI.button("비우기", Game.empty_cauldron))

	_cauldron_text = UI.caption(box, "")

	UI.caption(box, "물약")
	_potion_flow = UI.flow(box)

	_build_recipe_book()
	Game.inventory_changed.connect(_refresh)
	_refresh()


func _build_recipe_book() -> void:
	var open := UI.button("레시피 책", func() -> void: _book.visible = not _book.visible)
	open.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 8)
	add_child(open)

	_book = PanelContainer.new()
	_book.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE, PRESET_MODE_MINSIZE, 8)
	_book.offset_top = 36
	_book.visible = false
	add_child(_book)
	_book_text = Label.new()
	_book_text.add_theme_font_size_override("font_size", 10)
	_book.add_child(_book_text)


func _refresh() -> void:
	UI.clear(_material_flow)
	for g in Game.material_groups():
		var m: Dictionary = DB.MATERIALS[g.id]
		var it := UI.item("material", g.id, m.name, m.color)
		it.subtitle = "x%d Q%d" % [g.count, g.best]
		it.payload = {"prepped": g.prepped}
		if g.prepped:
			it.border_color = PREPPED_BORDER
		_material_flow.add_child(it)

	UI.clear(_potion_flow)
	for g in Game.potion_groups():
		var p: Dictionary = DB.POTIONS[g.id]
		var it := UI.item("potion", g.id, p.name, p.color)
		it.subtitle = "x%d Q%d" % [g.count, g.best]
		_potion_flow.add_child(it)

	var names: Array[String] = []
	for m in Game.cauldron:
		names.append(DB.MATERIALS[m.id].name + ("" if m.prepped else "(날것)"))
	_cauldron.set_detail("%d/%d" % [Game.cauldron.size(), DB.CAULDRON_CAPACITY])
	_cauldron_text.text = "솥 안: " + (", ".join(names) if not names.is_empty() else "비어 있음")

	var lines: Array[String] = []
	for pid in Game.known_recipes:
		lines.append(DB.recipe_text(pid))
	_book_text.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if Game.drying.is_empty():
		_rack.set_detail("")
		return
	var soonest := INF
	for d in Game.drying:
		soonest = minf(soonest, d.left)
	_rack.set_detail("%d개 %d초" % [Game.drying.size(), ceili(soonest)])
