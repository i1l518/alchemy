extends Node
## 시세 이벤트·소문·정보 상인 테스트. 실행: godot --headless --path . res://tests/market_event_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	_test_table()
	_test_calendar()
	_test_rumor()
	_test_price()
	_test_guests()
	await _test_informant()
	print("MARKET DONE, fails=", fails)
	get_tree().quit(fails)


func _start(event := "") -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	Game.market = {"now": event, "ends": 4, "next": "cold_snap", "starts": 9, "heard": false}


func _test_table() -> void:
	var raised := {}
	for e in DB.market_events.values():
		for t in e["up"]:
			raised[t] = true
		check(not e["up"].any(func(t): return e["down"].has(t)), "%s: no tag both ways" % e["id"])
	check(raised.size() == 8, "every tag rises somewhere: %s" % [raised.keys()])


## 여러 번 굴려서 첫 날짜, 간격, 길이, 연달아 같은 것이 없는지 본다.
func _test_calendar() -> void:
	for i in 100:
		Game.reset()
		var starts: Array = []
		var ids: Array = []
		var days := 0
		for day in range(2, 60):
			var before: String = Game.market["now"]
			MarketEvents.new_day(day)
			var now: String = Game.market["now"]
			if now != "":
				days += 1
				if now != before:
					starts.append(day)
					ids.append(now)
		check(starts[0] >= 5 and starts[0] <= 8, "first on day 5-8: %d" % starts[0])
		for k in range(1, starts.size()):
			var gap: int = starts[k] - starts[k - 1]
			check(gap >= 7 and gap <= 10 and ids[k] != ids[k - 1], "gap 7-10, no repeat")
		check(days >= (starts.size() - 1) * 3 and days <= starts.size() * 3, "each lasts 3 days")


func _test_rumor() -> void:
	_start()
	MarketEvents.new_day(6)
	check(not Game.market["heard"], "3 days before: nothing")
	MarketEvents.new_day(7)
	check(Game.market["heard"] and "소문" in Game.today["notes"][-1], "2 days before: rumor")
	# 관련 세력(한파 = 마탑)의 우호도가 높으면 일찍, 다른 세력이면 그대로
	_start()
	Game.affinity["church"] = 100
	check(MarketEvents.rumor_days("cold_snap") == 2, "unrelated faction")
	Game.affinity["tower"] = 30
	check(MarketEvents.rumor_days("cold_snap") == 3, "affinity 30: one day earlier")
	Game.affinity["tower"] = 60
	MarketEvents.new_day(4)
	check(Game.market["heard"], "affinity 60: five days before")


func _test_price() -> void:
	var frost := Game.make_potion("frost", 50)         # 냉기, 기본 7
	var fire := Game.make_potion("fire", 50)           # 온기, 기본 6
	var antidote := Game.make_potion("antidote", 50)   # 해독·치유, 기본 5
	var stimulant := Game.make_potion("stimulant", 50) # 활력·치유, 기본 6
	_start()
	check(PotionMath.price(frost) == 7 and PotionMath.price(fire) == 6, "normal prices")
	_start("early_heat")
	check(PotionMath.price(frost) == 11 and PotionMath.price(fire) == 4 and PotionMath.price(antidote) == 5, "heat: frost 10.5, fire 3.6, antidote same")
	_start("plague")
	check(PotionMath.price(stimulant) == 9, "up beats down on mixed tags")
	_start("early_heat")
	Game.known_recipes.append("frost")
	Game.add_item(frost)
	Selling.try_sell(frost, "blacksmith")
	check(Game.gold == 11, "sold at the event price")


func _test_guests() -> void:
	seed(7)
	_start()
	var normal := _count_guests("hunter")
	_start("cold_snap")
	var cold := _count_guests("hunter")
	_start("early_heat")
	var hot := _count_guests("hunter")
	check(cold > normal * 1.4 and hot < normal * 0.75, "fire guests: %d normal, %d cold, %d hot" % [normal, cold, hot])


func _count_guests(id: String) -> int:
	var n := 0
	for i in 4000:
		if Selling._pick_customer(3) == id:
			n += 1
	return n


func _test_informant() -> void:
	_start()
	check(is_equal_approx(Informant.chance(), 0.1), "fame 0: 10%")
	Game.fame = 20.0
	check(is_equal_approx(Informant.chance(), 0.2), "fame 20: 20%")
	Game.fame = 500.0
	check(is_equal_approx(Informant.chance(), 0.4), "capped at 40%")
	# 확률 100%로 두고 영업: 손님이 다 간 뒤 온다. 화면에서 산다
	var saved: Dictionary = DB.balance["informant"].duplicate()
	DB.balance["informant"]["chance_base"] = 1.0
	DB.balance["informant"]["chance_max"] = 1.0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_start()
	Game.gold = 7
	var guests := Selling.expected_customers()
	Selling.open_shop()
	for i in guests:
		check(Selling.current["type"] == "normal", "guests first")
		Selling.leave()
	check(Selling.current.get("type", "") == "informant" and not Selling.can_close(), "informant comes last")
	await get_tree().process_frame
	var bubble: CustomerBubble = main.current._bubble
	check(bubble.visible and bubble._buy.visible and not bubble._buy.disabled, "buy button shown")
	bubble.bought.emit()
	check(Game.gold == 2 and Game.market["heard"] and Selling.can_close(), "paid 5, learned, left")
	check(main.hud._market.text == "소문" and "한파" in main.hud._market.tooltip_text, "bar shows the rumor")
	Selling.close_shop()
	check(not Informant.will_come(), "nothing new to sell")
	# 돈이 모자라면 못 산다
	_start()
	check(not Informant.buy() and not Game.market["heard"], "no money, no info")
	DB.balance["informant"].merge(saved, true)
	main.queue_free()
