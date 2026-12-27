extends Node
## 봇 부품 테스트. 한 판을 돌리지는 않고, 행동 하나씩과 손으로 만든 기록의 점수만 확인한다.
## 실행: godot --headless --path . res://balance_bot/tests/bot_test.tscn

const RunBot := preload("res://balance_bot/run_bot.gd")
const Context := preload("res://balance_bot/player/context.gd")
const Mixes := preload("res://balance_bot/player/mixes.gd")
const Planner := preload("res://balance_bot/player/planner.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const LogFile := preload("res://balance_bot/record/log_file.gd")
const Rating := preload("res://balance_bot/score/curve.gd")
const Cadence := preload("res://balance_bot/score/cadence.gd")
const Feel := preload("res://balance_bot/score/feel.gd")
const Growth := preload("res://balance_bot/score/growth.gd")
const Boredom := preload("res://balance_bot/score/boredom.gd")
const TotalScore := preload("res://balance_bot/score/total_score.gd")
const Disqualify := preload("res://balance_bot/score/disqualify.gd")
const ReportWriter := preload("res://balance_bot/report/report_writer.gd")

var fails := 0
var table := {}
var mixes: Mixes


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	table = RunBot.settings()
	mixes = Mixes.new()
	seed(1)
	_test_mixes()
	_test_actions()
	_test_bookkeeping()
	_test_market()
	_test_curve()
	_test_cadence()
	_test_other_scores()
	_test_pipeline()
	print("BOT DONE, fails=", fails)
	get_tree().quit(fails)


func _bot(skill := 1, style := 2, spending := 0) -> Planner:
	Game.reset()
	Clock.reset()
	Selling.reset()
	Game.debt = 1200   # 계산하기 쉬운 값
	var who := {"skill": table["skills"]["list"][skill], "style": table["styles"]["list"][style],
		"spending": table["spending"]["list"][spending], "seed": 1}
	return Planner.new(Context.new(who, table["minutes"], mixes))


func _test_mixes() -> void:
	check(mixes.impossible().is_empty(), "every potion has a mix: %s" % [mixes.impossible()])
	for pid in mixes.by_potion:
		for group in mixes.by_potion[pid].slice(0, 5):
			var items: Array = group["mixes"][0].map(func(p):
				var it := Game.make_ingredient(p["id"], 50)
				it["tool"] = p["tool"]
				return it)
			check(Crafting.find_potion(items) == pid, "mix table agrees with the game: %s" % pid)


func _test_actions() -> void:
	# 제조: 시작 재료로 물약이 는다
	var bot := _bot()
	var before := Context.potions().size()
	check(bot.brewer.brew(), "can brew from the start kit")
	check(Context.potions().size() > before and bot.ctx.log.brews.size() > 0, "potions made")
	check(Clock.total_minutes > 0 and Game.cauldron.is_empty(), "time spent, cauldron empty")
	# 건조
	Game.add_item(Game.make_ingredient("red_herb", 50))
	check(bot.brewer.hang() and Game.drying.size() == 1, "hangs something to dry")
	# 판매: 첫 아침 손님 2명, 기록과 돈이 맞는다
	bot = _bot()
	bot.seller.open()
	check(not Selling.shop_open and Clock.total_minutes == Selling.SESSION_MINUTES, "one session = 6h")
	check(PlayLog.total(bot.ctx.log.income, "gold") == Game.earned, "income log matches")
	# 탐험: 숲 3시간, 가방 물약은 돌아오거나 쓰였다
	bot = _bot()
	check(bot.gatherer.explore() and Clock.total_minutes == 180 and not Clock.exploring, "forest trip = 3h")
	check(Context.potions().size() + bot.ctx.log.used.size() >= 2, "bag potions accounted for")
	# 돈: 업그레이드 먼저는 사고, 빚 먼저는 갚고, 반반은 반만 갚는다
	bot = _bot(1, 2, 0)
	Game.add_gold(22)
	bot.buyer.manage()
	check(bot.ctx.log.bought.size() == 1 and Game.debt == 1200, "upgrade first buys")
	bot = _bot(1, 2, 1)
	Game.add_gold(12)
	bot.buyer.manage()
	check(bot.ctx.log.bought.is_empty() and Game.debt == 1190 and Game.gold == 2, "debt first repays in tens")
	bot = _bot(1, 2, 2)
	Game.add_gold(40)
	bot.buyer.manage()
	check(Game.debt == 1180 and bot.ctx.log.bought.size() == 1, "half and half")
	# 이자 몫은 남긴다
	bot = _bot(1, 2, 0)
	Clock.day = 7
	Game.add_gold(30)
	bot.buyer.manage()
	check(bot.ctx.log.bought.is_empty(), "keeps 24 for interest")


## 의뢰에 줄 물약은 남기고, 환불한 돈은 수입에서 빼고, 도구는 지금 가진 것만 센다.
func _test_bookkeeping() -> void:
	var bot := _bot()
	Game.items.clear()
	for id in ["antidote", "antidote", "fire"]:
		Game.add_item(Game.make_potion(id, 50))
	Game.active_requests.append({"id": "snake_bite"})
	check(bot.seller._for_sale().size() == 2 and Context.potions().size() == 3, "keeps one bottle for the request")
	bot.ctx.log.income.append({"at": 0, "gold": 6, "potion": "fire", "tag": "치유", "wrong": true})
	bot._on_day_ended({"complaints": [{"refund": 6}], "income": 6})
	check(bot.ctx.log.income[-1]["gold"] == 0, "refund leaves the income")
	check(Planner._tool_worth() == 0, "start tools are worth 0")
	Game.equip["knife"] = "knife_3"
	check(Planner._tool_worth() == 60, "tools now: 20 + 40")


## 소문을 들으면 챙기는 봇은 이틀 전부터 오를 물약을 더 원하고, 서툰 봇은 시작된 뒤에야 원한다.
func _test_market() -> void:
	var wants: Array = []
	for skill in [1, 0]:
		var bot := _bot(skill)
		Game.items.clear()
		Game.fame = 50.0   # 손님이 많아야 올림에 안 묻힌다
		Game.market = {"now": "", "ends": 0, "next": "cold_snap", "starts": 9, "heard": true}
		Clock.day = 6
		var early: int = bot.ctx.shortage()["온기"]
		Clock.day = 7
		var heard: int = bot.ctx.shortage()["온기"]
		Game.market = {"now": "cold_snap", "ends": 12, "next": "plague", "starts": 17, "heard": false}
		wants.append([early, heard, bot.ctx.shortage()["온기"], bot.ctx.outlook_price("fire")])
	check(wants[0][1] > wants[0][0], "average prepares after the rumor: %s" % [wants])
	check(wants[1][1] == wants[1][0] and wants[1][2] > wants[1][1], "novice reacts only when it starts: %s" % [wants])
	check(wants[1][3] == 1.5, "values the raised price")
	# 정보: 이자와 정보 값 두 배가 있어야 산다
	var rich := _bot(1)
	Game.market = {"now": "", "ends": 0, "next": "cold_snap", "starts": 9, "heard": false}
	Game.gold = 33
	rich.seller._hear_out()
	check(not Game.market["heard"], "keeps interest money")
	Game.gold = 34
	rich.seller._hear_out()
	check(Game.market["heard"] and Game.gold == 29 and rich.ctx.log.info.size() == 1, "buys info")


func _test_curve() -> void:
	check(Rating.slope(0.35, 0.3, 0.6) > 0.8 and Rating.slope(0.7, 0.3, 0.6) == 0.0 and Rating.slope(0.1, 0.3, 0.6) == 1.0, "slope down")
	check(is_equal_approx(Rating.slope(0.25, 0.4, 0.1), 0.5), "slope up")
	var b := [1.0, 2.0, 4.0, 8.0]
	check(Rating.band(3.0, b) == 1.0 and is_equal_approx(Rating.band(6.0, b), 0.5) and Rating.band(1.0, b) == 0.0, "band")
	check(Rating.mean([Rating.SKIP, 1.0]) == 1.0 and Rating.mean([]) == Rating.SKIP, "skip ignored")


## 날마다 gold씩 버는 21일짜리 기록.
func _fake(gold: int, who := {}) -> PlayLog:
	var l := PlayLog.new()
	l.who = who if not who.is_empty() else RunBot.all_runs(table, 1)[0]
	for d in 21:
		l.income.append({"at": d * 1440 + 700, "gold": gold, "potion": ["healing", "antidote", "fire"][d % 3], "tag": "치유"})
		l.actions.append({"at": d * 1440 + 700, "key": "sell"})
	for id in ["healing", "antidote", "fire"]:
		l.learned.append({"at": 0, "potion": id})
	l.sleep_minutes = 21 * 480
	l.end = {"minutes": 21 * 1440, "days": 21, "gold": 0, "debt": 1200, "fame": 0.0, "start_debt": 1200, "tools": 0, "reason": "prototype_end"}
	return l


func _test_cadence() -> void:
	var t: Dictionary = table["targets"]
	var poor := Cadence.rate(_fake(0), t)
	check(poor["score"] == 0.0 and poor["gaps"].size() == 1 and not poor["gaps"][0]["reached"], "no income = 0")
	# 가장 싼 것부터: 하루 5 gold면 20 gold가 나흘마다 모인다
	var l := _fake(5)
	var r := Cadence.rate(l, t)
	check(r["gaps"][0]["price"] == 20 and r["gaps"][0]["reached"] and int(r["gaps"][1]["days"]) == 4, "20 gold every 4 days")
	# 이자를 내면 그만큼 늦어진다
	l.interest.append({"at": 5 * 1440, "due": 24, "short": 0})
	check(Cadence.rate(l, t)["gaps"].size() < r["gaps"].size(), "interest slows it down")
	# 의뢰로 받은 도구는 또 살 물건으로 치지 않는다
	l = _fake(5)
	l.gifts.append({"at": 0, "slot": "dryer", "tier": 2})
	check(not Cadence.rate(l, t)["gaps"].any(func(g): return g["next"] == DB.equipment["dryer_2"]["name"]), "gift tool is not a purchase")


func _test_other_scores() -> void:
	var t: Dictionary = table["targets"]
	var l := _fake(5)
	check(Feel.rate(l, t)["score"] == Rating.SKIP, "nothing bought: feel skipped")
	l.bought.append({"at": 1000, "kind": "tool", "id": "mortar_2", "slot": "mortar", "price": 30})
	check(Feel.rate(l, t)["score"] == 0.0, "bought but never used")
	l.preps.append({"at": 1100, "tool": "mortar", "ops": 13, "in": 3, "out": 2, "score": 70})
	check(Feel.rate(l, t)["score"] == 1.0, "used and 15% better")
	check(Growth.rate(l, t)["score"] < 0.1, "flat income")
	check(Boredom.rate(l, t)["repeat"] == 21, "same action 21 times")


## 기록 → 저장 → 읽기 → 채점 → 보고서. 게임은 돌리지 않는다.
func _test_pipeline() -> void:
	var runs := RunBot.all_runs(table, 2)
	check(runs.size() == 54, "27 types x 2 seeds")
	var logs := runs.map(func(w): return _fake(6, w))
	for l in logs:
		if l.who["skill"]["id"] == "average":
			l.interest.append({"at": 7 * 1440, "due": 24, "short": 4})
	for l in logs:   # 이벤트 사흘 동안 수입 1.5배
		l.events.append({"at": 6 * 1440, "id": "plague", "length": 3})
		for d in [6, 7, 8]:
			l.income[d]["gold"] = 9
	var folder := OS.get_user_data_dir().path_join("bot_test")
	DirAccess.make_dir_recursive_absolute(folder)
	check(LogFile.save(folder.path_join("part_0.log.bin"), logs), "save")
	var loaded := LogFile.load_all(folder)
	check(loaded.size() == 54, "load")
	var r := TotalScore.rate(loaded, table)
	check(r["total"] > 0.0 and r["total"] <= 100.0 and r["types"].size() == 27, "total %.1f" % r["total"])
	check(r["group"]["parts"]["styles"] == 1.0 and r["group"]["seized"]["average"] == 1.0, "group compare")
	check(is_equal_approx(r["group"]["event_income"], 1.5) and r["group"]["parts"]["events"] == 1.0, "event income x1.5")
	var bad := Disqualify.reasons(loaded, r["group"], mixes)
	check(bad.size() == 1 and "이자" in bad[0], "only the interest rule fails: %s" % [bad])
	ReportWriter.write(folder, loaded, r, bad, table)
	var text := FileAccess.get_file_as_string(folder.path_join("보고서.md"))
	check(text.contains("총점") and text.contains("치유 물약") and not text.contains("%s"), "report written")
	for f in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(f))
	DirAccess.remove_absolute(folder)
