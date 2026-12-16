extends Control
## 외출 화면. 가방에 물약(최대 4개)을 담고 탐험지를 골라 출발. 오른쪽은 시장(장비 구매, 칸 안 씀).

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

var bag: Array = []
var _bag_row: HBoxContainer
var _dungeon_btns := {}
var _market_box: VBoxContainer


func _ready() -> void:
	UI.bg("res://art/bg/map.png", Color(0.28, 0.36, 0.3), self)
	UI.label("탐험지", Vector2(16, 58), 11, self)
	var y := 76
	for d in DB.dungeons.values():
		var b := UI.button("%s  (%d칸)" % [d["name"], d["cost"]], Vector2(16, y), _depart.bind(d["id"]), self)
		b.size = Vector2(200, 24)
		_dungeon_btns[d["id"]] = b
		y += 30
	UI.label("가방 (물약을 끌어다 놓기, 최대 %d개)" % Game.BAG_SIZE, Vector2(16, 172), 9, self)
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
	UI.label("물약 서랍", Vector2(6, 2), 9, inv)
	var grid := ItemGrid.new()
	grid.columns = 17
	grid.filter = func(it): return it["kind"] == "potion"
	grid.position = Vector2(6, 16)
	grid.size = Vector2(596, 100)
	inv.add_child(grid)
	_build_market()
	Game.changed.connect(_refresh_market)
	Clock.time_changed.connect(_refresh_dungeons)
	_refresh_dungeons()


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


func _refresh_dungeons() -> void:
	for id in _dungeon_btns:
		_dungeon_btns[id].disabled = not Clock.can_spend(DB.dungeons[id]["cost"])


func _depart(dungeon_id: String) -> void:
	if not Clock.can_spend(DB.dungeons[dungeon_id]["cost"]):
		Game.notify("시간이 모자란다. (잠 잘 칸이 남아야 함)")
		return
	var run := Exploration.new(dungeon_id, bag.duplicate())
	bag.clear()
	request_screen.emit("explore", {"run": run})


func _build_market() -> void:
	var p := UI.panel(Rect2(392, 52, 232, 174), self)
	UI.label("시장 - 장비", Vector2(6, 2), 10, p)
	_market_box = VBoxContainer.new()
	_market_box.position = Vector2(6, 20)
	_market_box.add_theme_constant_override("separation", 1)
	p.add_child(_market_box)
	_refresh_market()


func _refresh_market() -> void:
	if not is_instance_valid(_market_box):
		return
	for c in _market_box.get_children():
		c.queue_free()
	for e in DB.equipment.values():
		if e["price"] <= 0:
			continue
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 9)
		var owned: bool = not Market.can_buy(e["id"])
		b.text = "%s  %d gold%s" % [e["name"], e["price"], "  (보유)" if owned else ""]
		b.disabled = owned
		b.pressed.connect(Market.buy.bind(e["id"]))
		_market_box.add_child(b)
