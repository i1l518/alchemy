extends Node
## 각 화면 캡처. 실행: godot --path . res://tests/screenshots.tscn -- <출력 폴더>


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	for id in ["red_herb", "fire_stone", "moon_moss", "forest_honey"]:
		Game.add_item(Game.make_ingredient(id, 55))
	for id in ["healing", "healing", "frost", "sleep", "stimulant"]:
		Game.add_item(Game.make_potion(id, 60))
	CustomRequests.accept("snake_bite")
	var shots := [["shop", {}], ["workshop", {}], ["bedroom", {}], ["outing", {}],
		["explore", {"run": Exploration.new("mist_forest", [Game.make_potion("calm", 50)])}]]
	for s in shots:
		main.show_screen(s[0], s[1])
		await _wait()
		_save(out, s[0])
	var fight := Battle.new(["fire_lizard", "fire_lizard", "fire_lizard"], [Game.make_potion("frost", 70), Game.make_potion("poison", 50), Game.make_potion("stimulant", 50)])
	var battle := BattleScreen.open(main.current, fight, "", Color(0.35, 0.16, 0.12))
	await _wait()
	_save(out, "battle")
	battle._do(fight.throw_potion.bind(fight.bag[1], fight.enemies[1]))
	await get_tree().create_timer(0.4).timeout
	_save(out, "battle_round")
	battle._menu._open_potions()
	await _wait()
	_save(out, "battle_potions")
	main.show_screen("shop")
	await _wait()
	main.current._toggle_potions()
	await main.current._start_session()
	await _wait()
	_save(out, "shop_selling")
	main.hud._toggle_ledger()
	await _wait()
	_save(out, "shop_ledger")
	Selling.reset()
	Clock.set_paused(Selling.PAUSE_REASON, false)
	main.show_screen("workshop")
	await _wait()
	ManualPanel.open(main.current, "mortar", [Game.make_ingredient("fire_stone", 50), Game.make_ingredient("fire_stone", 50)]).add_progress(8)
	await _wait()
	_save(out, "panel_crank")
	var crank: ManualPanel = main.current.get_children().filter(func(c): return c is ManualPanel)[0]
	crank.mistake("너무 빠르다!")
	await _wait()
	_save(out, "panel_mistake_pop")
	await get_tree().create_timer(0.6).timeout
	_save(out, "panel_mistake")
	main.show_screen("workshop")
	await _wait()
	ManualPanel.open(main.current, "knife", [Game.make_ingredient("antidote_herb", 50)]).add_progress(3)
	await _wait()
	_save(out, "panel_chop")
	main.show_screen("workshop")
	await _wait()
	ManualPanel.open(main.current, "pot", [Game.make_ingredient("red_herb", 50)]).add_progress(14)
	await _wait()
	_save(out, "panel_bellows")
	main.show_screen("workshop")
	await _wait()
	var herb: Dictionary = Game.make_ingredient("red_herb", 60)
	herb["processed"] = true
	herb["tool"] = "pot"
	var honey: Dictionary = Game.make_ingredient("forest_honey", 50)
	honey["processed"] = true
	honey["tool"] = "knife"
	Game.add_item(herb)
	Game.add_item(honey)
	main.current.station.set_goal("healing")
	var pot: PotPanel = main.current.station.open_pot()
	pot._put(herb)
	Clock.advance(15 * 60)
	for child in main.get_children():
		if child is DayResult:
			child.free()
	await _wait()
	_save(out, "workshop_brewing")
	get_tree().quit()


func _wait() -> void:
	for i in 4:
		await get_tree().process_frame


func _save(dir: String, name: String) -> void:
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))
