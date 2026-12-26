extends Control
## 외출 화면. 가방에 물약(최대 4개)을 담고 탐험지를 골라 출발. 오른쪽은 시장(장비와 레시피 구매).
## 안 잔 채 탐험이 06:00을 넘길 것 같으면 경고하고, 그래도 나갈 수 있다.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

var bag: Array = []
var _bag_row: HBoxContainer
var _dungeon_btns := {}
var _market_box: VBoxContainer
var _market_recipes := false   ## 시장에서 레시피를 보는 중


func _ready() -> void:
	UI.bg("res://art/bg/map.png", Color(0.28, 0.36, 0.3), self)
	UI.label("탐험지", Vector2(16, 62), self, "TitleLabel")
	var y := 76
	for d in DB.dungeons.values():
		var hours: int = int(d["event_minutes"]) * (int(d["draw"]) + (1 if d["fixed_last"] != "" else 0)) / 60
		var b := UI.button("%s  (약 %d시간)" % [d["name"], hours], Vector2(16, y), _depart.bind(d["id"]), self)
		b.size = Vector2(200, 24)
		_dungeon_btns[d["id"]] = b
		y += 30
	UI.heading("가방", "물약을 끌어다 놓기, 최대 %d개" % Game.BAG_SIZE, Vector2(16, 172), self)
	var bag_zone := UI.drop_zone(Rect2(16, 186, 152, 40),
		func(it, src): return src == "inventory" and it["kind"] == "potion" and bag.size() < Game.BAG_SIZE,
		func(it, _src):
			Game.remove_item(it)
			bag.append(it)
			_refresh_bag(),
		self)
	_bag_row = HBoxContainer.new()
	_bag_row.position = Vector2(4, 4)
	bag_zone.add_child(_bag_row)
	UI.button("가방 비우기", Vector2(176, 194), _empty_bag, self)
	var inv := UI.panel(Rect2(16, 232, 608, 120), self)
	UI.label("물약 서랍", Vector2(8, 7), inv, "TitleLabel")
	var grid := ItemGrid.new()
	grid.columns = 17
	grid.filter = func(it): return it["kind"] == "potion"
	grid.position = Vector2(8, 22)
	grid.size = Vector2(592, 90)
	inv.add_child(grid)
	_build_market()
	Game.changed.connect(_refresh_market)



func _exit_tree() -> void:
	_empty_bag()


func _refresh_bag() -> void:
	for c in _bag_row.get_children():
		c.queue_free()
	for it in bag:
		var icon := ItemIcon.create(it, "bag")
		icon.draggable = false
		_bag_row.add_child(icon)


func _empty_bag() -> void:
	for it in bag:
		Game.items.append(it)
	bag.clear()
	Game.changed.emit()
	if is_instance_valid(_bag_row):
		_refresh_bag()


func _depart(dungeon_id: String) -> void:
	if Game.ended:
		return
	var run := Exploration.new(dungeon_id, bag.duplicate())
	if Clock.would_faint_within(run.total_minutes()):
		ConfirmPopup.open(self, "아직 안 잤다. 탐험이 끝나기 전에 날이 밝는다.\n각성제가 없으면 06:00에 쓰러지고, 얻은 재료를 모두 잃는다.\n그래도 나갈까?",
			_go.bind(run), func(): pass, "나간다", "그만둔다")
		return
	_go(run)


func _go(run: Exploration) -> void:
	bag.clear()
	request_screen.emit("explore", {"run": run})


func _build_market() -> void:
	var p := UI.panel(Rect2(392, 52, 232, 174), self)
	UI.label("시장", Vector2(10, 8), p, "TitleLabel")
	var tabs := ButtonGroup.new()
	for tab in [["장비", 138, false], ["레시피", 178, true]]:
		var b := UI.button(tab[0], Vector2(tab[1], 5), _show_market.bind(tab[2]), p, "SmallButton")
		b.toggle_mode = true   # 지금 보는 쪽이 눌린 모양으로 남는다
		b.button_group = tabs
		b.set_pressed_no_signal(tab[2] == _market_recipes)
	_market_box = VBoxContainer.new()
	_market_box.position = Vector2(10, 26)
	_market_box.custom_minimum_size.x = 212
	_market_box.add_theme_constant_override("separation", 1)
	p.add_child(_market_box)
	_refresh_market()


func _show_market(recipes: bool) -> void:
	_market_recipes = recipes
	_refresh_market()


func _refresh_market() -> void:
	if not is_instance_valid(_market_box):
		return
	for c in _market_box.get_children():
		c.queue_free()
	if _market_recipes:
		for p in Market.recipes_for_sale():
			_market_button("%s [%s]  %d gold" % [p["name"], ", ".join(p["tags"]), p["recipe_price"]], p["recipe_price"],
				"만드는 법은 사면 레시피북에 나온다", Market.buy_recipe.bind(p["id"]))
		if _market_box.get_children().all(func(c): return c.is_queued_for_deletion()):
			_market_box.add_child(UI.label("살 수 있는 레시피가 없다.", Vector2.ZERO, null, "MutedLabel"))
		return
	for e in Market.next_items():
		_market_button("%s  %d gold" % [e["name"], e["price"]], e["price"], Market.compare_text(e["id"]), Market.buy.bind(e["id"]))


func _market_button(text: String, price: int, tooltip: String, on_press: Callable) -> void:
	var b := Button.new()
	b.theme_type_variation = "SmallButton"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = text
	b.tooltip_text = tooltip
	b.disabled = Game.gold < price
	b.pressed.connect(on_press)
	_market_box.add_child(b)
