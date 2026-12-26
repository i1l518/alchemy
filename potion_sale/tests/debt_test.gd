extends Node
## 빚·이자·몰수 테스트. 실행: godot --headless --path . res://tests/debt_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	_test_interest()
	_test_seizure()
	_test_calendar()
	print("DEBT DONE, fails=", fails)
	get_tree().quit(fails)


func _start(gold: int, equip := {}) -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	Game.gold = gold
	Game.debt = 1200   # 계산하기 쉬운 값. 실제 처음 빚은 data/balance.tres
	Game.equip.merge(equip, true)


func _test_interest() -> void:
	Game.reset()
	check(Game.debt == int(DB.balance["debt"]["start"]), "start debt from data")
	_start(30)
	check(Game.debt == 1200 and DebtSystem.interest() == 24, "1200 x 2%% = 24")
	DebtSystem.end_day(6)
	check(Game.gold == 30, "day 6: nothing")
	DebtSystem.end_day(7)
	check(Game.gold == 6 and Game.debt == 1200, "day 7: pay cash, debt stays")
	DebtSystem.repay(6)
	check(Game.gold == 0 and Game.debt == 1194, "repay lowers debt")
	Game.debt = 0
	DebtSystem.end_day(14)
	check(Game.gold == 0 and Game.debt == 0, "no debt, no interest")


func _test_seizure() -> void:
	# 기본 도구뿐: 모자란 만큼 빚
	_start(10)
	DebtSystem.end_day(7)
	check(Game.gold == 0 and Game.debt == 1214 and Game.equip == Game.START_EQUIP, "nothing to seize → debt +14")
	# 가장 비싼 도구 반값, 한 등급 아래로, 남는 돈은 돌려줌
	_start(4, {"mortar": "mortar_4", "knife": "knife_3"})
	DebtSystem.end_day(7)
	check(Game.equip["mortar"] == "mortar_3" and Game.equip["knife"] == "knife_3", "priciest drops one tier")
	check(Game.gold == 5 and Game.debt == 1200, "short 20, worth 25 → 5 back: %d" % Game.gold)
	# 하나로 모자라면 계속: 24 - (12 + 5 + 5) = 2 → 빚
	_start(0, {"mortar": "mortar_3", "knife": "knife_2"})
	DebtSystem.end_day(7)
	check(Game.equip == Game.START_EQUIP and Game.gold == 0 and Game.debt == 1202, "repeat, rest to debt: %d" % Game.debt)
	# 건조대가 내려가도 널어 둔 재료는 남고 자리는 0
	_start(0, {"dryer": "dryer_2"})
	for i in 4:
		Game.add_item(Game.make_ingredient("red_herb", 50))
	Preprocess.start_drying(Game.items.filter(func(it): return it["id"] == "red_herb").slice(0, 4))
	DebtSystem.end_day(7)
	check(Game.equip["dryer"] == "dryer_1" and Preprocess.dryer_room() == 0 and Game.drying.size() == 1, "dryer over capacity is ok")


func _test_calendar() -> void:
	check(DebtSystem.days_left(1) == 6 and DebtSystem.days_left(5) == 2 and DebtSystem.days_left(7) == 0, "days left")
	_start(100)
	var notes := {}
	Game.day_ended.connect(func(s): notes[s["day"]] = s["notes"].filter(func(n): return "이자" in n))   # 시세 이벤트 글은 뺀다
	while not Game.ended:
		if Clock.can_sleep():
			Clock.sleep()
		else:
			Clock.advance(Clock.minutes_to_dawn())
	check(Clock.day == 21 and Game.gold == 100 - 24 * 3 and Game.debt == 1200, "3 payments in 21 days: %d" % Game.gold)
	check(notes[3].is_empty() and notes[4].size() == 1 and notes[7].size() == 1, "warned from two days before")
