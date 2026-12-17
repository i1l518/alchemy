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
	for s in ["workshop", "brewery", "outing", "shop"]:
		main.show_screen(s)
		await get_tree().process_frame
	# 전처리 + 제작
	var herb: Dictionary = Game.make_ingredient("red_herb", 60)
	Game.add_item(herb)
	check(Preprocess.apply(herb, "mortar") != "", "wrong tool rejected")
	check(Preprocess.apply(herb, "pot") == "", "pot preprocess")
	check(herb["processed"], "herb processed")
	# 제조실 진행: 확정 → 작업대, 취소 → 서랍
	var g := CraftGuide.new()
	check(CraftGuide.max_count("healing") >= 1, "healing brewable")
	g.start("healing", 1, [herb])
	check(g.bench.size() == 1 and not Game.items.any(func(i): return is_same(i, herb)), "herb on bench")
	g.put_in_cauldron(herb)
	check(g.ready_to_brew() and Game.cauldron.size() == 1, "herb in cauldron")
	g.cancel()
	check(Game.cauldron.is_empty() and Game.items.any(func(i): return is_same(i, herb)), "cancel returns herb")
	var r := Crafting.brew([herb])
	check(r["potion"] == "healing" and r["quality"] == 54, "brew healing q54: %s" % r)
	Game.remove_item(herb)
	var moss: Dictionary = Game.make_ingredient("moon_moss", 50)
	Game.add_item(moss)
	Preprocess.apply(moss, "dryer")
	check(Game.drying.size() == 1, "drying")
	Clock.spend(1)
	check(Game.drying.is_empty() and moss["processed"], "dried after slot")
	# 시작 지급품
	check(Game.known_recipes == ["healing", "antidote", "fire"], "start recipes")
	check(Game.items.filter(func(i): return i["kind"] == "potion" and i["id"] == "healing").size() == 2 + 1, "start healing x2 (+1 brewed)")
	# 모르는 레시피 = 실패한 물약
	var shroom: Dictionary = Game.make_ingredient("poison_mushroom", 60)
	shroom["processed"] = true
	check(Crafting.preview([shroom])["potion"] == "failed", "unknown recipe fails")
	# 판매 (증상 → 태그)
	var pot: Dictionary = Game.items.filter(func(i): return i["kind"] == "potion")[0]
	check(Selling.try_sell(pot, "woodcutter") == "", "sell healing")
	check(Game.gold == 1, "gold 1, got %d" % Game.gold)
	var wrong: Dictionary = Game.make_potion("fire", 50)
	Game.add_item(wrong)
	check(Selling.try_sell(wrong, "woodcutter") == "", "wrong potion still sells")
	check(Game.today["wrong_sales"].size() == 1, "wrong sale logged")
	for q in Selling.build_queue():
		if q["type"] == "normal":
			check(PotionMath.tag_known(DB.customers[q["id"]]["tag"]), "customer tag known: %s" % q["id"])
	# 의뢰 연쇄
	Game.active_requests.clear()
	check(CustomRequests.due_request() == "", "no request on day 1")
	Clock.day = CustomRequests.FIRST_DAY
	check(CustomRequests.due_request() == "snake_bite", "first request snake_bite")
	var anti: Dictionary = Game.make_potion("antidote", 100)
	Game.add_item(anti)
	var g0 := Game.gold
	CustomRequests.deliver(anti, "snake_bite")
	check(Game.gold == g0 + 15, "request reward gold, got %d" % (Game.gold - g0))
	check(Game.known_recipes.has("poison") and Game.known_recipes.has("sleep"), "learned poison+sleep")
	check(Crafting.preview([shroom])["potion"] == "poison", "poison now brewable")
	check(CustomRequests.due_request() == "barn_rats", "next request barn_rats")
	Clock.day = 1
	# 탐험
	main.show_screen("outing")
	var run := Exploration.new("lava_cave", [Game.make_potion("frost", 50)])
	check(run.deck.size() == 4 and run.deck[3] == "deep_entrance", "cave deck")
	Game.set_hp(100)
	while not run.finished:
		var ev := run.current_event()
		var pick: Dictionary = ev["choices"].filter(func(c): return not Exploration.needs_potion(c))[0]
		run.resolve(pick, {})
	run.bring_home()
	Game.set_hp(100)
	Game.flags["wolf_calmed"] = true
	var forest := Exploration.new("mist_forest", [])
	check(forest.deck.has("wolf_cub_guide") and forest.deck.size() == 3, "follow-up card forced: %s" % [forest.deck])
	Game.flags["hunter_helped"] = true
	for i in 20:
		check(not Exploration.new("mist_forest", []).deck.has("hunter"), "favor card hidden after flag")
	Game.flags["miner_shortcut"] = true
	var cave := Exploration.new("lava_cave", [])
	cave.index = 3
	check(cave.difficulty(DB.events["deep_entrance"]["choices"][0]) == 25, "miner shortcut -5")
	# 하루 끝 항의 정산
	var fame0 := Game.fame
	var gold0 := Game.gold
	Clock.slot = 3
	Clock.slept_today = true
	Clock.spend(1)
	check(Game.gold == gold0 - 2 and is_equal_approx(Game.fame, fame0 - 1.5), "complaint settled: gold %d->%d fame %.1f->%.1f" % [gold0, Game.gold, fame0, Game.fame])
	check(Game.today["wrong_sales"].is_empty(), "day log reset")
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
