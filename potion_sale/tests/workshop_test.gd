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
	_test_panel_lock()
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


## 테두리는 개수가 충분할 때만, 손질 안 한 재료에만. 놓기는 다 받아서 이유를 알려 준다.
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
		check(_spot(tool).shows_line_for(data), "%s takes herb too" % tool)
	# 기록을 고르면 그 도구로 손질한 재료만, 「모든 재료 보기」면 전부
	Game.items.append(Game.make_ingredient("fire_stone", 50))
	var record := {"parts": [{"id": "red_herb", "tool": "pot"}], "quality": 50}
	var window := ToolWindow.create("pot", Rect2(286, 172, 144, 76), record)
	main.current.add_child(window)
	check(window.shown_items().size() == 2, "recorded herb only")
	window._on_show_all(true)
	check(window.shown_items().size() == 3, "all raw ingredients")
	window.close()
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


## 첫 조작부터 완료까지 다른 방으로 못 간다.
func _test_panel_lock() -> void:
	var saved := Game.items.duplicate()
	_spot("knife")._open_panel([Game.make_ingredient("red_herb", 50)])
	var panel: ManualPanel = main.current.get_children().filter(func(c): return c is ManualPanel)[0]
	check(not main.hud.locked, "free before the first move")
	panel.add_progress(1.0)
	check(main.hud.locked, "locked after the first move")
	panel.add_progress(panel.need)
	check(not main.hud.locked, "free when done")
	Game.items = saved


## 손질된 붉은 약초와 숲 꿀을 주고 레시피북에서 치유 물약을 고른 상태로 만든다. [약초, 꿀]
func _start_healing() -> Array:
	var herb: Dictionary = Game.make_ingredient("red_herb", 50)
	herb["processed"] = true
	herb["tool"] = "pot"
	var honey: Dictionary = Game.make_ingredient("forest_honey", 50)
	honey["processed"] = true
	honey["tool"] = "knife"
	Game.add_item(herb)
	Game.add_item(honey)
	main.current.station.set_goal("healing")
	return [herb, honey]


func _test_brewing() -> void:
	var room: Control = main.current
	var potions := _potion_count()
	var picked := _start_healing()
	check(room.station._guide_bar.visible and room.station._spot.marked, "guide shown, cauldron marked")
	var pot: PotPanel = room.station.open_pot()
	pot._put(picked[0])
	check(room.station.sheets[0].frame == 1 and pot._finish_btn.disabled, "one ingredient: cannot finish")
	pot._put(picked[1])
	check(not pot._finish_btn.disabled, "two ingredients: can finish")
	pot._finish()
	pot._close()
	check(_potion_count() == potions + 1, "potion made")
	check(BrewLog.records("healing").size() == 1, "recorded")
	check(room.station.sheets[0].frame == 0 and room.station.goal == "", "cauldron empty, goal done")
	await get_tree().process_frame


func _test_leave_while_brewing() -> void:
	var herb: Dictionary = _start_healing()[0]
	main.current.station.open_pot()._put(herb)
	main.show_screen("shop")
	await get_tree().process_frame
	await get_tree().process_frame
	check(Game.cauldron.is_empty() and Game.items.any(func(i): return is_same(i, herb)), "leaving returns ingredients")


func _potion_count() -> int:
	return Game.items.filter(func(i): return i["kind"] == "potion" and i["id"] == "healing").size()
