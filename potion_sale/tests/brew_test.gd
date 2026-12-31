extends Node
## 물약 제조·품질 규칙 테스트. 실행: godot --headless --path . res://tests/brew_test.tscn

## 물약마다 만들 수 있는 조합 하나 [재료, 도구]. 확인용이고 게임에는 안 보인다.
const COMBOS := {
	"healing": [["red_herb", "pot"], ["forest_honey", "knife"]],
	"antidote": [["antidote_herb", "knife"], ["red_herb", "pot"]],
	"strength": [["boar_tusk", "knife"], ["forest_honey", "knife"]],
	"stimulant": [["boar_tusk", "knife"], ["red_herb", "pot"]],
	"fire": [["fire_stone", "mortar"], ["moon_moss", "dryer"]],
	"frost": [["frost_crystal", "mortar"], ["forest_honey", "knife"]],
	"poison": [["poison_mushroom", "dryer"], ["red_herb", "pot"]],
	"calm": [["evening_primrose", "knife"], ["forest_honey", "knife"]],
	"sleep": [["evening_primrose", "dryer"], ["moon_moss", "dryer"]],
	"warm_sleep": [["evening_primrose", "dryer"], ["moon_moss", "dryer"], ["fire_stone", "mortar"]],
	"wound": [["poison_mushroom", "knife"], ["antidote_herb", "knife"]],
	"focus": [["clear_leaf", "knife"], ["forest_honey", "knife"]],
	"hallucination": [["dream_mushroom", "knife"], ["antidote_herb", "knife"]],
}

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	Game.reset()
	_test_quality()
	_test_prep_tags()
	_test_combos()
	_test_pot()
	_test_log()
	_test_goal_list()
	_test_count()
	_test_market()
	print("BREW DONE, fails=", fails)
	get_tree().quit(fails)


func _part(id: String, tool: String, quality := 50) -> Dictionary:
	var it: Dictionary = Game.make_ingredient(id, 50)
	it["quality"] = quality
	if tool != "":
		it["processed"] = true
		it["tool"] = tool
	return it


func _own(id: String, tool: String, quality := 50) -> Dictionary:
	var it := _part(id, tool, quality)
	Game.items.append(it)
	return it


func _parts(combo: Array) -> Array:
	return combo.map(func(c): return _part(c[0], c[1]))


func _test_quality() -> void:
	for pair in [[1, 0], [19, 0], [20, 1], [39, 1], [40, 2], [59, 2], [60, 3], [79, 3], [80, 4], [100, 4]]:
		check(Quality.grade_of(pair[0]) == pair[1], "grade of %d" % pair[0])
	check(Quality.snap_down(60.0) == 50 and Quality.snap_down(20.0) == 10 and Quality.snap_down(70.0) == 70, "mixed grades go down")
	check(range(8).map(func(n): return CraftScore.change(n)) == [20, 13, 7, 0, -7, -13, -20, -20], "mistakes → change")
	check([0, 5, 10, 15, -7, -13, -20].map(func(n): return CraftScore.change_text(n))
		== ["그대로", "조금 오름", "오름", "많이 오름", "조금 내림", "내림", "많이 내림"], "change text")
	var low: Array = [Game.make_ingredient("red_herb", 10)]
	var high: Array = [Game.make_ingredient("red_herb", 90)]
	check(Preprocess.finished_quality(low, -20) == 1 and Preprocess.finished_quality(high, 20) == 100, "stays in 1~100")


func _test_prep_tags() -> void:
	var herb: Dictionary = DB.ingredients["red_herb"]["tags"]
	check(PrepTags.apply(herb, "knife") == {"생명": 3, "독성": -1}, "knife keeps")
	check(PrepTags.apply(herb, "mortar") == {"생명": 4, "독성": -1}, "mortar: strongest +1")
	check(PrepTags.apply(herb, "pot") == {"생명": 3, "독성": 0}, "pot: others weaker")
	check(PrepTags.apply(herb, "dryer") == {"생명": 4, "독성": -2}, "dryer: both stronger")
	var frost: Dictionary = DB.ingredients["frost_crystal"]["tags"]
	check(PrepTags.apply(frost, "mortar") == {"온도": -5, "활력": -2}, "mortar: minus main gets stronger")
	check(PrepTags.apply(frost, "pot") == {"온도": -4, "활력": -1}, "pot: minus main kept")
	check(herb == {"생명": 3, "독성": -1}, "data not changed")


func _test_combos() -> void:
	for id in DB.potions:
		if id == "failed":
			continue
		var sum := Crafting.tag_sum(_parts(COMBOS[id]))
		var hits: Array = DB.potions.keys().filter(func(p): return Crafting.matches(p, sum))
		check(hits == [id], "%s: %s → %s" % [id, sum, hits])
	check(Crafting.find_potion(_parts([["fire_stone", "knife"], ["red_herb", "knife"]])) == "", "온기 + 치유는 없는 물약")
	check(Crafting.condition_text("healing") == "생명 3 이상 (치유), 나머지 -2 ~ 2", Crafting.condition_text("healing"))
	check(Crafting.condition_text("calm") == "활력 -5 ~ -3 (진정), 나머지 -2 ~ 2", Crafting.condition_text("calm"))
	check(Crafting.condition_text("sleep") == "활력 -6 이하 (수면), 나머지 -2 ~ 2", Crafting.condition_text("sleep"))
	check(TagAxis.text("독성", -3) == "독성 -3 (해독)" and TagAxis.text("활력", 3) == "활력 +3", "axis text")
	check(not Crafting.matches("healing", {"생명": 3, "온도": -3}), "other axes are limited below too")


func _test_pot() -> void:
	Game.items.clear()
	var s := PotSession.new()
	check(s.put(Game.make_ingredient("red_herb", 50)) != "", "raw ingredient rejected")
	var herb := _own("red_herb", "pot")
	check(s.put(herb) == "" and s.put(_own("red_herb", "pot")) != "", "same part twice rejected")
	check(s.put(_own("red_herb", "knife")) != "", "same ingredient, other tool rejected too")
	s.take_out(herb)
	check(Game.cauldron.is_empty() and Game.items.size() == 3, "taken out")
	s.put(herb)
	check(s.put(_own("forest_honey", "knife")) == "" and s.combo_text() == "치유 물약", s.combo_text())
	s.cancel()
	check(Game.cauldron.is_empty() and Game.items.size() == 4, "cancel returns all")
	s.put(herb)
	s.put(_own("poison_mushroom", "dryer", 69))
	check(s.combo_text() == "모르는 조합", "name hidden without recipe")
	var r := s.finish()
	check(r["potion"] == "poison" and r["total"] == 60 and r["quality"] == 70, "(50 + 69) / 2 = 59.5 → 60 → 우수: %s" % r)
	check(not Game.known_recipes.has("poison") and BrewLog.records("poison").is_empty(), "not learned, not recorded")
	s.put(_own("fire_stone", "mortar"))
	s.put(_own("red_herb", "pot"))
	r = s.finish()
	check(r["potion"] == "failed" and r["quality"] == 10 and BrewLog.records("failed").is_empty(), "failed potion: %s" % r)


func _test_log() -> void:
	Game.brew_log = {}
	var a := _parts([["red_herb", "pot"], ["forest_honey", "knife"]])
	var a_swapped := _parts([["forest_honey", "knife"], ["red_herb", "pot"]])
	var b := _parts([["red_herb", "knife"], ["forest_honey", "knife"]])
	BrewLog.add("healing", a, 50)
	BrewLog.add("healing", b, 70)
	BrewLog.add("healing", a_swapped, 30)
	var list := BrewLog.records("healing")
	check(list.map(func(r): return r["quality"]) == [70, 50], "best first, worse repeat ignored: %s" % [list])
	BrewLog.add("healing", a_swapped, 90)
	list = BrewLog.records("healing")
	check(list.map(func(r): return r["quality"]) == [90, 70], "better repeat replaces: %s" % [list])
	check(BrewLog.text(list[0]) == "최상: 숲 꿀(칼) + 붉은 약초(냄비)", BrewLog.text(list[0]))
	check(BrewLog.ids_for_tool(list[0], "pot") == ["red_herb"] and BrewLog.ids_for_tool(list[0], "knife") == ["forest_honey"] and BrewLog.ids_for_tool(list[0], "mortar").is_empty(), "ids for tool")


func _test_goal_list() -> void:
	Game.items.clear()
	for p in [["red_herb", "pot"], ["red_herb", "knife"], ["forest_honey", "knife"], ["moon_moss", "dryer"], ["boar_tusk", "knife"]]:
		_own(p[0], p[1])
	Game.items.append(Game.make_ingredient("red_herb", 50))
	var ids: Array = PotSession.new("calm").usable().map(func(i): return i["id"])
	check(ids == ["forest_honey", "moon_moss", "boar_tusk"], "calm: 활력이 + 나 - 로 있는 재료: %s" % [ids])
	check(PotSession.new("calm").usable(true).size() == 5 and PotSession.new().usable().size() == 5, "all processed")
	var record := {"parts": [{"id": "red_herb", "tool": "pot"}, {"id": "forest_honey", "tool": "knife"}], "quality": 50}
	check(PotSession.new("healing", record).usable().size() == 2, "recorded parts only")


func _test_count() -> void:
	Game.items.clear()
	Game.equip["cauldron"] = "copper_cauldron"
	var s := PotSession.new()
	for i in 2:
		_own("red_herb", "pot")
		_own("forest_honey", "knife")
	s.put(Game.items[0])
	check(s.set_count(3) != "" and s.count == 1, "only 2 herbs")
	check(s.set_count(2) == "" and Game.cauldron.size() == 2, "herbs follow the count")
	s.put(Game.items[0])
	check(Game.cauldron.size() == 4 and Game.items.is_empty(), "2 of each")
	s.set_count(1)
	check(Game.cauldron.size() == 2 and Game.items.size() == 2, "extras go back")
	s.set_count(2)
	var r := s.finish()
	check(r["count"] == 2 and Game.items.size() == 2, "2 potions")
	Game.equip["cauldron"] = "old_cauldron"


func _test_market() -> void:
	check(not Market.recipes_for_sale().any(func(p): return p["id"] in ["healing", "warm_sleep", "failed"]), "not for sale")
	Game.gold = 30
	Market.buy_recipe("sleep")
	check(Game.gold == 0 and Game.known_recipes.has("sleep"), "recipe bought")
	Market.buy_recipe("frost")
	check(not Game.known_recipes.has("frost"), "no money")
	# 모든 등급은 앞 등급보다 하나 이상 좋다 (표에 등급 순서대로 있다)
	for e in DB.equipment.values():
		if e["tier"] > 1:
			check(Market.compare_text(e["id"]).split("\n").size() > 1, "%s better" % e["id"])
			Game.equip[e["slot"]] = e["id"]
	Game.reset()
