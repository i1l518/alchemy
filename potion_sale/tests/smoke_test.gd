extends Node
## 기능 확인용 스모크 테스트. 실행: godot --headless --path . res://tests/smoke_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	DB.balance["informant"]["chance_max"] = 0.0   # 정보 상인이 우연히 와서 손님 수가 달라지지 않게
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	for s in ["workshop", "bedroom", "outing", "shop"]:
		main.show_screen(s)
		await get_tree().process_frame
	# 전처리 + 제작
	var herb: Dictionary = Game.make_ingredient("red_herb", 60)
	Game.add_item(herb)
	check(Preprocess.check(herb) == "" and Preprocess.check(Game.make_ingredient("forest_honey", 50)) == "", "any tool ok, honey too")
	# 나오는 양 버림: 찌그러진 냄비 0.75 → 1개 넣으면 0개, 최소 2개
	check(Preprocess.output_count("pot", 1) == 0 and Preprocess.min_input("pot") == 2, "yield floor / min input")
	check(Preprocess.output_count("pot", 3) == 2, "3 x 0.75 = 2")
	check(Preprocess.output_count("knife", 10) == 10, "knife gives more")
	var herb2: Dictionary = Game.make_ingredient("red_herb", 40)
	Game.add_item(herb2)
	var picked := Preprocess.pick(herb, 2)
	check(picked.size() == 2 and is_same(picked[0], herb) and picked[1]["quality"] == 50, "pick dragged first, then best")
	var batch := [herb, herb2]
	check(Preprocess.result_quality(batch) == 50, "70 + 50 → 양호 (낮은 쪽)")
	Preprocess.finish_manual(batch, "pot", CraftScore.change(1))
	var cooked: Array = Game.items.filter(func(i): return i["id"] == "red_herb" and i["processed"])
	check(cooked.size() == 1 and cooked[0]["quality"] == 63 and cooked[0]["tool"] == "pot", "pot result 1 @50 + 13")
	check(not Game.items.any(func(i): return is_same(i, herb2)), "inputs consumed")
	herb = cooked[0]
	# 조작 패널: 절구 20바퀴
	var stones: Array = []
	for i in 2:
		stones.append(Game.make_ingredient("fire_stone", 50))
	var mp := ManualPanel.open(main, "mortar", stones.slice(0, 2))
	# 시작 배치는 작업실·침실이 붙어 있어 밤샘 작업 ×0.8 → 16바퀴
	check(mp is CrankPanel and mp.need == HouseLayout.manual_count(20) and mp.need == 16, "crank panel 20 × 0.8 = 16 turns")
	mp.add_progress(mp.need - 0.5)
	check(is_instance_valid(mp) and not mp.is_queued_for_deletion(), "not done just before need")
	mp.queue_free()
	var cp := ManualPanel.open(main, "knife", [Game.make_ingredient("antidote_herb", 50), Game.make_ingredient("antidote_herb", 50)])
	check(cp is ChopPanel, "knife panel")
	check(not cp._close_btn.disabled, "can cancel before the first move")
	cp.chop_at(cp.line_x)
	cp.chop_at(cp.line_x + 100.0)
	check(cp.progress == 2.0 and cp.mistakes == 1 and cp._close_btn.disabled, "off the line = 1 mistake, no cancel")
	check(cp._warning.text != "" and is_equal_approx(cp._warning_timer.time_left, ManualPanel.WARNING_SEC), "warning shown, timer running")
	await get_tree().create_timer(ManualPanel.POP_SEC * 2.0).timeout
	check(cp._warning.scale.is_equal_approx(Vector2.ONE), "pop settles")
	cp.chop_at(cp.line_x + 100.0)
	check(cp._warning.scale.x > 1.5 and cp._warning.text != "", "second mistake pops again")
	cp._warning_timer.start(0.05)
	await cp._warning_timer.timeout
	check(cp._warning.text == "", "warning disappears")
	cp.queue_free()
	# 절구: 한 바퀴를 1초보다 빨리 돌리면 실수
	var turner: CrankPanel = ManualPanel.open(main, "mortar", stones)
	turner.turned_part(1.0, 1.1)
	check(turner.mistakes == 0, "1.1s per turn ok")
	turner.turned_part(1.0, 0.9)
	check(turner.mistakes == 1, "0.9s per turn too fast")
	# 실제로 끌어서 돌리기: 멈춤 없이 세 바퀴면 세 번 다 실수
	turner.mistakes = 0
	turner.grabbing = true
	turner._last = Time.get_ticks_msec()
	for i in 24:
		var move := InputEventMouseMotion.new()
		move.position = CrankPanel.CENTER + Vector2.from_angle(turner.angle + TAU / 8.0) * CrankPanel.HANDLE_R
		turner._area_input(move)
	check(absf(turner.progress - 3.0) < 0.01 and turner.mistakes == 3, "judged once per turn: %.2f turns, %d" % [turner.progress, turner.mistakes])
	turner.queue_free()
	# 제조: 솥에 넣고 완성, 그만두면 돌려받는다
	var raw_honey: Dictionary = Game.items.filter(func(i): return i["id"] == "forest_honey")[0]
	check(PotSession.new().put(raw_honey) != "", "raw honey rejected")
	Preprocess.finish_manual([raw_honey], "knife", CraftScore.change(2))
	var honey: Dictionary = Game.items.filter(func(i): return i["id"] == "forest_honey" and i["processed"])[0]
	var pot_run := PotSession.new("healing")
	check(pot_run.put(herb) == "" and Game.cauldron.size() == 1 and not Game.items.any(func(i): return is_same(i, herb)), "herb in cauldron")
	pot_run.cancel()
	check(Game.cauldron.is_empty() and Game.items.any(func(i): return is_same(i, herb)), "cancel returns herb")
	pot_run.put(herb)
	pot_run.put(honey)
	var r := pot_run.finish()
	check(r["potion"] == "healing" and r["total"] == 60 and r["quality"] == 70, "(63 + 57) / 2 = 60 → 우수: %s" % r)
	var moss: Dictionary = Game.make_ingredient("moon_moss", 50)
	Game.add_item(moss)
	check(Preprocess.dryer_room() == 2, "rope dryer holds 2")
	Preprocess.start_drying([moss])
	check(Game.drying.size() == 1 and Preprocess.dryer_room() == 1, "drying")
	Clock.advance(7 * 60)
	check(not moss["processed"], "not dry after 7h")
	Clock.advance(60)
	check(Game.drying.is_empty() and moss["processed"] and moss["tool"] == "dryer", "dried after 8h")
	# 시장: 다음 등급만
	check(Market.can_buy("mortar_2") and not Market.can_buy("mortar_3"), "market next tier only")
	# 시작 지급품
	check(Game.known_recipes == ["healing", "antidote", "fire"], "start recipes")
	check(Game.items.filter(func(i): return i["kind"] == "potion" and i["id"] == "healing").size() == 2 + 1, "start healing x2 (+1 brewed)")
	# 판매 (증상 → 태그)
	var pot: Dictionary = Game.items.filter(func(i): return i["kind"] == "potion")[0]
	check(Selling.try_sell(pot, "woodcutter") == "", "sell healing")
	check(Game.gold == 5, "gold 5, got %d" % Game.gold)
	var wrong: Dictionary = Game.make_potion("fire", 50)
	Game.add_item(wrong)
	check(Selling.try_sell(wrong, "woodcutter") == "", "wrong potion still sells")
	check(Game.today["wrong_sales"].size() == 1, "wrong sale logged")
	# 판매: 영업 세션 (시간 명세서 5장 v0.3). 시작 배치는 상점이 아무 방과도 안 붙어 손님 보너스 없음
	check(HouseLayout.extra_customers() == 0 and HouseLayout.sleep_minutes() == 8 * 60, "start layout: no customer/sleep change")
	var sell_fame := Game.fame
	Game.fame = 0.0
	var afternoon := Clock.slot == 1   # 앞에서 건조로 8시간 흘러 14:00
	check(afternoon and Selling.expected_customers() == 2, "afternoon fame0 = round(2.4) = 2")
	Game.fame = 100.0
	check(Selling.expected_customers() == 12, "afternoon max fame = 12")
	Game.fame = 0.0
	var t_open := Clock.total_minutes
	Selling.open_shop()
	check(Selling.shop_open and not Clock.is_running(), "session pauses clock")
	check(not Selling.current.is_empty() and Selling.customers_left == 1, "first customer at once, 1 left")
	if Selling.current.get("type", "") == "normal":
		check(PotionMath.tag_known(DB.customers[Selling.current["id"]]["tag"]), "customer tag known")
	Selling.send_away()
	Selling.leave()
	check(Selling.shop_open and not Selling.current.is_empty() and Selling.customers_left == 0, "second customer at once")
	check(Clock.total_minutes == t_open, "no time during session")
	Selling.leave()
	check(Selling.shop_open and Selling.can_close() and Clock.total_minutes == t_open, "last left: waits for close")
	Selling.close_shop()
	check(not Selling.shop_open and Clock.is_running(), "session over, clock runs")
	check(Clock.total_minutes == t_open + Selling.SESSION_MINUTES, "session = 6h")
	# 새벽 명성 0 → 0명, 바로 6시간
	Clock.advance(Clock.minutes_to_dawn() - 6 * 60)   # 00:00
	check(Clock.slot == 3 and Selling.expected_customers() == 0, "dawn fame0 = 0 customers")
	# 새벽 영업은 06:00을 넘긴다: 항의 정산 테스트(아래)를 위해 잘못 판 기록을 잠시 빼 둔다
	var stashed_wrong: Array = Game.today["wrong_sales"].duplicate()
	Game.today["wrong_sales"].clear()
	Clock.slept_today = true
	var t_zero := Clock.total_minutes
	Selling.open_shop()
	check(Selling.can_close() and Clock.total_minutes == t_zero, "0 customers: close right away")
	Selling.close_shop()
	check(not Selling.shop_open and Clock.total_minutes == t_zero + Selling.SESSION_MINUTES, "0 customers: 6h pass")
	Game.fame = sell_fame
	# 의뢰 손님은 첫 손님, 0명이어도 온다
	Game.fame = 0.0
	Clock.advance(Clock.minutes_to_dawn() - 6 * 60)   # 다음 00:00
	Clock.day = CustomRequests.FIRST_DAY
	Clock.slept_today = true
	Game.active_requests.clear()
	check(Selling.expected_customers() == 1, "request makes dawn 0 → 1")
	Selling.open_shop()
	check(Selling.current.get("type", "") == "request", "request comes first")
	CustomRequests.accept(Selling.current["id"])
	Selling.leave()
	Selling.close_shop()
	check(not Selling.shop_open, "request-only session over")
	Game.active_requests.clear()
	Game.fame = sell_fame
	Game.today["wrong_sales"].append_array(stashed_wrong)
	Clock.day = 1
	Clock.slept_today = false
	Clock.set_paused("day_result", false)
	# 의뢰 연쇄
	Game.active_requests.clear()
	check(CustomRequests.due_request() == "", "no request on day 1")
	Clock.day = CustomRequests.FIRST_DAY
	check(CustomRequests.due_request() == "snake_bite", "first request snake_bite")
	var anti: Dictionary = Game.make_potion("antidote", 100)
	Game.add_item(anti)
	var g0 := Game.gold
	CustomRequests.deliver(anti, "snake_bite")
	check(Game.gold == g0 + 10, "request reward gold, got %d" % (Game.gold - g0))
	check(Game.known_recipes.has("sleep") and not Game.known_recipes.has("poison"), "learned sleep only")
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
		if run.battle:
			run.battle.flee()
			run.finish_battle()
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
	check(cave.difficulty(DB.events["deep_entrance"]["choices"][0]) == 20, "miner shortcut -5")
	# HP 0 → 탐험 끝, 재료 잃고 HP 30으로 깨어남
	var fallen := Exploration.new("lava_golem", [])
	fallen.gathered.append(Game.make_ingredient("red_herb", 50))
	Game.set_hp(0)
	fallen.resolve(fallen.current_event()["choices"].filter(func(c): return c["kind"] == "bare")[0], {})
	check(fallen.finished and fallen.gathered.is_empty() and Game.hp == Exploration.COLLAPSE_HP, "collapse: wake with HP 30")
	Game.set_hp(100)
	# 하루 끝 항의 정산 (06:00)
	var fame0 := Game.fame
	var gold0 := Game.gold
	Clock.slept_today = true
	var day0 := Clock.day
	Clock.advance(Clock.minutes_to_dawn())
	check(Clock.day == day0 + 1 and Clock.time_text() == "06:00", "dawn: new day %s" % Clock.time_text())
	check(Game.gold == gold0 - 6 and is_equal_approx(Game.fame, fame0 - 1.5), "complaint settled: gold %d->%d fame %.1f->%.1f" % [gold0, Game.gold, fame0, Game.fame])
	check(Game.today["wrong_sales"].is_empty(), "day log reset")
	# 시간대
	Clock.advance(6 * 60)
	check(Clock.slot == 1 and Clock.slot_name() == "오후", "12:00 = 오후")
	# 잠 8시간, 하루 한 번
	var t0 := Clock.total_minutes
	Clock.sleep()
	check(Clock.total_minutes == t0 + 8 * 60 and Clock.slept_today, "sleep 8h")
	check(not Clock.can_sleep(), "sleep once a day")
	Clock.advance(Clock.minutes_to_dawn())   # 다음 날 06:00 (어제는 잤음)
	check(Clock.time_text() == "06:00" and Clock.needs_sleep(), "new day needs sleep")
	# 마을에서 안 자고 06:00 → 강제로 잠 (잠으로 침), 8시간 지나 14:00
	Clock.advance(Clock.minutes_to_dawn())
	check(Clock.time_text() == "14:00" and Game.hp == 100, "forced sleep at dawn → %s" % Clock.time_text())
	# 탐험 중 06:00 → 기절 (잠으로 안 침, 재료 잃음)
	var fr := Exploration.new("mist_forest", [])
	check(fr.total_minutes() == 180, "forest 3h")
	check(Exploration.new("lava_golem", []).total_minutes() == 360, "boss 6h")
	Clock.advance(Clock.minutes_to_dawn() - 120)   # 04:00, 오늘 안 잠
	check(Clock.would_faint_within(fr.total_minutes()), "departure warning")
	Clock.exploring = true
	fr.gathered.append(Game.make_ingredient("red_herb", 50))
	var d1 := Clock.day
	Clock.advance(Clock.minutes_to_dawn())
	fr.faint()
	Clock.exploring = false
	check(Clock.day == d1 + 1 and fr.gathered.is_empty() and fr.finished, "faint at dawn")
	check(Clock.needs_sleep(), "faint is not sleep")
	main.show_screen("explore", {"run": Exploration.new("lava_golem", [])})
	await get_tree().process_frame
	check(not Clock.is_running(), "clock stops while exploring")
	main.show_screen("shop")
	await get_tree().process_frame
	# 시간: 21일 끝까지
	Game.set_hp(100)
	var guard := 0
	while not Game.ended and guard < 200:
		if Clock.can_sleep():
			Clock.sleep()
		else:
			Clock.advance(Clock.minutes_to_dawn())
		guard += 1
	check(Game.ended and Clock.day == 21, "game ends day 21 (day %d)" % Clock.day)
	check(Game.debt >= int(DB.balance["debt"]["start"]), "interest never lowers debt: %d" % Game.debt)
	await get_tree().process_frame
	await get_tree().process_frame
	print("SMOKE DONE, fails=", fails)
	get_tree().quit(fails)
