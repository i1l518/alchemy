extends Node
## 영역 레벨·MP 확인. 실행: godot --headless --path . res://tests/growth_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	Game.reset()
	Clock.reset()
	check(AreaLevel.need(1) == 10 and AreaLevel.need(2) == 12, "need 8 + 2 x level")
	AreaLevel.gain("body", 9)
	check(Game.areas["body"]["level"] == 1, "9 exp: still Lv1")
	AreaLevel.gain("body", 14)
	check(Game.areas["body"] == {"level": 3, "exp": 1, "points": 2}, "23 exp = Lv3 + 1: %s" % Game.areas["body"])
	check(Game.areas["mana"]["level"] == 1 and Game.areas["mana"]["points"] == 0, "points stay in their own area")
	# 가게 행동은 손재주만
	var before: Dictionary = Game.areas["body"].duplicate()
	for i in 2:
		Game.add_item(Game.make_ingredient("red_herb", 50))
	var herbs: Array = Game.items.filter(func(i): return i["id"] == "red_herb").slice(0, 2)
	Preprocess.finish_manual(herbs, "knife", 0)
	check(Game.areas["craft"]["exp"] == 1, "prep +1")
	var moss: Dictionary = Game.make_ingredient("moon_moss", 50)
	Game.add_item(moss)
	Preprocess.start_drying([moss])
	check(Game.areas["craft"]["exp"] == 2, "drying +1")
	var p: Dictionary = Game.make_potion("healing", 50)
	Game.add_item(p)
	Selling.try_sell(p, "woodcutter")
	check(Game.areas["craft"]["exp"] == 3, "sell +1")
	check(Game.areas["body"] == before, "body unchanged by shop work")
	# MP
	Game.set_mp(99)
	check(Game.mp == Game.MAX_MP, "mp clamped")
	Game.set_mp(3)
	Clock.sleep()
	check(Game.mp == Game.MAX_MP, "sleep refills mp")
	Game.reset()
	check(Game.areas["body"]["level"] == 1, "reset")
	print("GROWTH DONE, fails=", fails)
	get_tree().quit(fails)
