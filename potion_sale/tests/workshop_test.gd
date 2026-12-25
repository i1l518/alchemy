extends Node
## 작업실 화면 테스트. 실행: godot --headless --path . res://tests/workshop_test.tscn

var fails := 0
var main: Node


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main.show_screen("workshop")
	await get_tree().process_frame
	_test_light()
	_test_window()
	_test_tool_lines()
	_test_drying_text()
	await _test_brewing()
	await _test_leave_while_brewing()
	print("WORKSHOP DONE, fails=", fails)
	get_tree().quit(fails)


func _test_light() -> void:
	var light: RoomLight = main.current.light
	check(light.sun_layers.size() == 1 and light.sunset_layers.size() == 1 and light.night_layers.size() == 6
		and light.outside_textures.size() == 4, "scene layers connected")
	light.show_at(12 * 60)
	check(is_equal_approx(light.sun_layers[0].modulate.a, 1.0) and light.lamp.frame == 0, "noon")
	light.show_at(21 * 60)
	check(is_equal_approx(light.night_layers[5].modulate.a, 1.0) and light.lamp.frame == 1, "night, lamp on")
	light.follow_clock()


func _test_window() -> void:
	var room: Control = main.current
	check(GameWindow.is_open(room.ingredient_window), "ingredient window open on enter")
	room._toggle_ingredients()
	check(not GameWindow.is_open(room.ingredient_window), "button closes it")
	room._toggle_ingredients()


func _spot(tool: String) -> ToolSpot:
	return main.current.get_children().filter(func(c): return c is ToolSpot and c.tool == tool)[0]


## 테두리는 맞는 도구에만, 개수가 충분할 때만. 놓기는 다 받아서 이유를 알려 준다.
func _test_tool_lines() -> void:
	var saved := Game.items.duplicate()
	Game.items.clear()
	var herb: Dictionary = Game.make_ingredient("red_herb", 50)
	Game.items.append(herb)
	var data := {"item": herb, "source": "inventory"}
	check(not _spot("pot").shows_line_for(data), "1 herb: not enough for pot")
	Game.items.append(Game.make_ingredient("red_herb", 50))
	check(_spot("pot").shows_line_for(data), "2 herbs: pot marked")
	for tool in ["knife", "mortar", "dryer"]:
		check(not _spot(tool).shows_line_for(data), "%s not marked for herb" % tool)
		check(_spot(tool)._can_drop_data(Vector2.ZERO, data), "%s still takes drop to explain" % tool)
	Game.items = saved


func _test_drying_text() -> void:
	var saved := Game.drying.duplicate()
	Game.drying.clear()
	for minutes in [300, 100, 400, 200]:
		Game.drying.append({"items": [Game.make_ingredient("moon_moss", 50)], "quality": 50, "work_left": float(minutes)})   # 시작 배치: 작업실 햇빛 0칸 → 남은 양 = 남은 분
	var spot := _spot("dryer")
	spot._refresh()
	var lines := spot._times.text.split("\n")
	check(lines.size() == 4 and "1:40" in lines[0] and "5:00" in lines[2] and lines[3] == "외 1묶음", "soonest 3 + rest: %s" % [lines])
	check("6:40" in spot.tooltip_text, "tooltip lists all")
	Game.drying = saved
	spot._refresh()


## 손질된 붉은 약초로 치유 물약 제조를 시작한다.
func _start_healing() -> Dictionary:
	var herb: Dictionary = Game.make_ingredient("red_herb", 60)
	herb["processed"] = true
	Game.add_item(herb)
	main.current.station.guide.start("healing", 1, [herb])
	return herb


func _test_brewing() -> void:
	var room: Control = main.current
	var potions := _potion_count()
	var herb := _start_healing()
	check(room.station._tray.visible and not GameWindow.is_open(room.ingredient_window), "tray replaces ingredient window")
	check(room._ingredient_button.disabled and room.station._spot.marked, "no preprocessing, cauldron marked")
	check(not room.station._brew_btn.get_global_rect().intersects(room.station._spot.get_global_rect()), "button does not cover cauldron")
	room.station.guide.put_in_cauldron(herb)
	check(room.station.sheets[0].frame == 1 and not room.station._brew_btn.disabled, "cauldron filled")
	room.station._brew()
	check(_potion_count() == potions + 1, "potion made")
	check(room.station.sheets[0].frame == 0 and not room.station._tray.visible, "cauldron empty again")
	check(room.station._guide_bar.visible, "done text shown")
	check(GameWindow.is_open(room.ingredient_window), "ingredient window back")
	await get_tree().process_frame


func _test_leave_while_brewing() -> void:
	var herb := _start_healing()
	main.current.station.guide.put_in_cauldron(herb)
	main.show_screen("shop")
	await get_tree().process_frame
	await get_tree().process_frame
	check(Game.cauldron.is_empty() and Game.items.any(func(i): return is_same(i, herb)), "leaving returns ingredients")


func _potion_count() -> int:
	return Game.items.filter(func(i): return i["kind"] == "potion" and i["id"] == "healing").size()
