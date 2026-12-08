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
var _shop_panel: PanelContainer
var _shop_rows: VBoxContainer
var _shop_key := ""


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


## 오른쪽 위 [장비] [레시피 책] 버튼과, 누르면 열리는 패널
func _build_recipe_book() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 8)
	top.grow_horizontal = GROW_DIRECTION_BEGIN
	add_child(top)
	top.add_child(UI.button("장비", func() -> void: _toggle_panel(_shop_panel)))
	top.add_child(UI.button("레시피 책", func() -> void: _toggle_panel(_book)))

	_book = _make_panel()
	_book_text = Label.new()
	_book_text.add_theme_font_size_override("font_size", 10)
	_book.add_child(_book_text)

	_shop_panel = _make_panel()
	_shop_rows = VBoxContainer.new()
	_shop_panel.add_child(_shop_rows)
	# 구매 버튼을 누르는 도중에 그 버튼을 지우지 않도록 한 프레임 미룬다.
	Game.stats_changed.connect(_refresh_shop, CONNECT_DEFERRED)
	Game.inventory_changed.connect(_refresh_shop, CONNECT_DEFERRED)


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 320
	panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE, PRESET_MODE_MINSIZE, 8)
	panel.grow_horizontal = GROW_DIRECTION_BEGIN
	panel.offset_top = 36
	panel.offset_bottom = -8
	var style := StyleBoxFlat.new()
	style.bg_color = Color("26222e")
	style.border_color = Color("5a5470")
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.visible = false
	add_child(panel)
	return panel


func _toggle_panel(panel: PanelContainer) -> void:
	var open := not panel.visible
	_book.visible = false
	_shop_panel.visible = false
	panel.visible = open
	_refresh_shop()


## 장비 상점: 다음 등급 솥과, 아직 안 산 좋은 도구. 열려 있을 때만 다시 그린다.
func _refresh_shop() -> void:
	if not _shop_panel.visible:
		_shop_key = ""
		return
	# 피로도 때문에 stats_changed가 매 프레임 오므로, 돈이나 장비가 바뀔 때만 다시 만든다.
	var key := "%d/%d/%s" % [Game.gold, Game.cauldron_grade, Game.tool_grades]
	if key == _shop_key:
		return
	_shop_key = key
	UI.clear(_shop_rows)
	UI.caption(_shop_rows, "장비 상점 (가진 돈 %d gold)" % Game.gold)

	var pot: Dictionary = DB.CAULDRONS[Game.cauldron_grade]
	var next := Game.next_cauldron()
	if next.is_empty():
		_shop_row("%s (최고 등급)" % pot.name, 0, Callable())
	else:
		_shop_row("%s → %s\n한 번에 %d개 → %d개, 품질 x%.2f → x%.2f" % [
			pot.name, next.name, pot.yield, next.yield, pot.mult, next.mult], next.price, Game.buy_cauldron)

	for tool in DB.TOOLS:
		var grade: int = Game.tool_grades[tool]
		var name: String = DB.TOOLS[tool].name
		if grade + 1 >= DB.TOOL_GRADES.size():
			_shop_row("좋은 %s (보유)" % name, 0, Callable())
		else:
			var up: Dictionary = DB.TOOL_GRADES[grade + 1]
			_shop_row("%s %s: 손질하면 품질 +%d" % [up.name, name, up.bonus], up.price, Game.buy_tool.bind(tool))


func _shop_row(text: String, price: int, on_buy: Callable) -> void:
	var row := HBoxContainer.new()
	_shop_rows.add_child(row)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 10)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	if on_buy.is_valid():
		var b := UI.button("%d gold" % price, on_buy)
		b.disabled = Game.gold < price
		row.add_child(b)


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
	_cauldron.slot_name = DB.CAULDRONS[Game.cauldron_grade].name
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
