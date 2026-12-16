extends Node
## 기능 확인용 스모크 테스트. 실행: godot --headless --path . res://tests/smoke_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	for s in ["workshop", "outing", "shop"]:
		main.show_screen(s)
		await get_tree().process_frame
	# 전처리 + 제작
	var herb: Dictionary = Game.make_ingredient("red_herb", 60)
	Game.add_item(herb)
	check(Preprocess.apply(herb, "mortar") != "", "wrong tool rejected")
	check(Preprocess.apply(herb, "pot") == "", "pot preprocess")
	check(herb["processed"], "herb processed")
	var r := Crafting.brew([herb])
	check(r["potion"] == "healing" and r["quality"] == 54, "brew healing q54: %s" % r)
	Game.remove_item(herb)
	var moss: Dictionary = Game.make_ingredient("moon_moss", 50)
	Game.add_item(moss)
	Preprocess.apply(moss, "dryer")
	check(Game.drying.size() == 1, "drying")
	Clock.spend(1)
	check(Game.drying.is_empty() and moss["processed"], "dried after slot")
	# 판매
	var pot: Dictionary = Game.items.filter(func(i): return i["kind"] == "potion")[0]
	check(Selling.try_sell(pot, "woodcutter") == "", "sell healing")
	check(Game.gold == 1, "gold 1, got %d" % Game.gold)
	# 의뢰
	Game.active_requests.clear()
	var ws: Dictionary = Game.make_potion("warm_sleep", 100)
	Game.add_item(ws)
	CustomRequests.deliver(ws, "cold_nights")
	check(Game.gold == 1 + 23, "request reward gold, got %d" % Game.gold)
	# 탐험
	main.show_screen("outing")
	var run := Exploration.new("lava_cave", [Game.make_potion("frost", 50)])
	check(run.deck.size() == 4 and run.deck[3] == "deep_entrance", "cave deck")
	while not run.finished:
		run.resolve(run.current_event()["choices"][0], {})
	run.bring_home()
	main.show_screen("explore", {"run": Exploration.new("lava_golem", [])})
	await get_tree().process_frame
	# 시간: 21일 끝까지
	Game.set_hp(100)
	var guard := 0
	while not Game.ended and guard < 200:
		if Clock.needs_sleep() and Clock.can_spend(1) and Clock.slot == 2:
			Clock.sleep()
		else:
			Clock.spend(1)
		guard += 1
	check(Game.ended and Clock.day == 21, "game ends day 21 (day %d)" % Clock.day)
	check(Game.debt > 500, "interest applied: %d" % Game.debt)
	await get_tree().process_frame
	await get_tree().process_frame
	print("SMOKE DONE, fails=", fails)
	get_tree().quit(fails)
