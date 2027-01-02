extends Node
## 일반 전투 확인. 실행: godot --headless --path . res://tests/battle_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func fight(ids: Array, bag: Array = []) -> Battle:
	Game.set_hp(100)
	Game.set_mp(30)
	var b := Battle.new(ids, bag)
	b.crit_chance = 0.0
	return b


func potion(id: String, quality := 50) -> Dictionary:
	return Game.make_potion(id, quality)


func _ready() -> void:
	Game.reset()
	Clock.reset()
	_basics()
	_guards()
	_throws()
	_drinks()
	_endings()
	_cards()
	await _screen()
	print("BATTLE DONE, fails=", fails)
	get_tree().quit(fails)


func _basics() -> void:
	var b := fight(["wolf", "wolf"])
	check(b.enemies[0]["step"] != b.enemies[1]["step"], "same enemies start at different steps")
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 8 and Game.hp == 90, "attack 8, two wolves 5 + 5: hp %d" % Game.hp)
	b.use_skill("attack", b.enemies[0])
	check(b.alive().size() == 1 and Game.hp == 80, "one dead, the other strong 10: hp %d" % Game.hp)
	b = fight(["boar"])
	b.use_skill("mana_bolt", b.enemies[0])
	check(b.enemies[0]["hp"] == 24 and Game.mp == 26, "bolt 12 - def 2, mp 4")
	Game.set_mp(3)
	b.use_skill("mana_bolt", b.enemies[0])
	check(b.enemies[0]["hp"] == 24 and Game.mp == 3 and Game.hp == 93, "no mp: nothing happens")
	b.use_skill("attack", b.enemies[0])
	check(Game.hp == 93, "boar gets ready: no damage")
	check(EnemyAI.intent_text(b.enemies[0]).contains("16"), "charge is announced")
	b.crit_chance = 1.0
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 24 - 6 - 10, "crit 12 - 2")
	b = fight(["fire_bat"])
	b.enemies[0]["step"] = 2
	b.use_skill("guard")
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 20 - 6, "screech: 8 x 0.7 = 6")
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 6, "screech lasts one turn")


func _guards() -> void:
	var b := fight(["wolf"])
	b.enemies[0]["step"] = 2
	b.use_skill("guard")
	check(Game.hp == 95 and b._exp == {"body": 1}, "guard halves 10, exp 1")
	b = fight(["fire_lizard", "fire_lizard"])
	b.use_skill("mana_guard")
	check(Game.hp == 98 and b._exp == {"mana": 1} and Game.mp == 28, "mana guard: 4 → 1 twice, exp once: %d" % Game.hp)
	b = fight(["boar"])
	b.enemies[0]["step"] = 1
	b.use_skill("guard")
	check(b._exp.is_empty(), "nothing blocked: no exp")


func _throws() -> void:
	var b := fight(["fire_lizard", "fire_lizard", "fire_lizard"], [potion("frost")])
	b.throw_potion(b.bag[0], b.enemies[0])
	check(b.enemies[0]["hp"] == 0 and b.bag.is_empty(), "frost 25 x2 on weak, potion used")
	b = fight(["boar", "boar", "boar"], [potion("fire", 70)])
	b.throw_potion(b.bag[0], b.enemies[1])
	check(b.enemies[1]["hp"] == 4 and b.enemies[0]["hp"] == 19 and b.enemies[2]["hp"] == 19, "good fire 30, splash 15, ignores defense")
	b = fight(["boar"], [potion("frost", 70)])
	b.throw_potion(b.bag[0], b.enemies[0])
	check(Game.hp == 100 and not b.enemies[0]["states"].has("freeze"), "good frost freezes one turn")
	b = fight(["wolf"], [potion("sleep")])
	b.throw_potion(b.bag[0], b.enemies[0])
	b.use_skill("guard")
	check(Game.hp == 100, "sleeps two turns")
	b.use_skill("guard")
	check(Game.hp < 100, "then wakes")
	b = fight(["wolf"], [potion("sleep")])
	b.throw_potion(b.bag[0], b.enemies[0])
	b.use_skill("attack", b.enemies[0])
	check(Game.hp == 95, "a hit wakes it")
	b = fight(["boar"], [potion("poison")])
	b.throw_potion(b.bag[0], b.enemies[0])
	check(b.enemies[0]["hp"] == 34 - 12, "poison 40% of 30")
	b.use_skill("guard")
	b.use_skill("guard")
	check(b.result == Battle.WON, "poison ticks 3 times = 36")
	b = fight(["wolf", "boar"], [potion("poison", 70)])
	b.throw_potion(b.bag[0], b.enemies[0])
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 0 and b.enemies[1]["states"].has("poison"), "good poison spreads on death")
	b = fight(["wolf", "wolf"], [potion("calm", 70)])
	b.throw_potion(b.bag[0], b.enemies[0])
	check(b.enemies[1]["states"].has("calm") and Game.hp == 100 - 4 - 4, "good calm hits all: 5 x 0.7 = 4 each, hp %d" % Game.hp)
	b = fight(["boar"], [potion("wound")])
	b.throw_potion(b.bag[0], b.enemies[0])
	b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 34 - 21 - 8, "wound 21, then defense 0")


func _drinks() -> void:
	var b := fight(["boar"], [potion("strength"), potion("antidote"), potion("stimulant")])
	b.poisoned = true
	b.drink_potion(b.bag[1])
	check(not b.poisoned, "antidote cures")
	b.drink_potion(b.bag[0])
	for i in 3:
		b.use_skill("attack", b.enemies[0])
	check(b.enemies[0]["hp"] == 34 - 30, "strength: 12 - 2 for 3 turns, hp %d" % b.enemies[0]["hp"])
	check(not b.states.has("strong"), "buff over")
	b.drink_potion(b.bag[0])
	check(Clock.stimulant_today, "stimulant counts for the day")
	b = fight(["spider"], [potion("healing", 70), potion("stimulant")])
	b.drink_potion(b.bag[1])
	check(b.bag.size() == 2, "second stimulant today refused")
	Game.set_hp(20)
	b.drink_potion(b.bag[0])
	check(b.poisoned and Game.hp == 20 + 36 - 4 + 5, "heal 36, bite 4, regen 5: %d" % Game.hp)
	b.use_skill("guard")
	check(Game.hp == 57 - 3 - 2 + 5, "poison 3 at my turn end: %d" % Game.hp)
	Clock.reset()


func _endings() -> void:
	Game.areas = AreaLevel.fresh()
	var b := fight(["boar"])
	for i in 6:
		b.use_skill("attack", b.enemies[0])
	check(b.result == Battle.WON and Game.areas["body"]["exp"] == 6, "6 attacks win, 6 exp")
	b = fight(["boar"])
	b.enemies[0]["hp"] = 500
	for i in 8:
		b.use_skill("attack", b.enemies[0])
	check(b._exp["body"] == 6, "exp capped at 6")
	b.flee()
	check(b.result == Battle.FLED and Game.areas["body"]["exp"] == 6, "flee: no exp")
	b = fight(["wolf"])
	Game.set_hp(3)
	b.use_skill("attack", b.enemies[0])
	check(b.result == Battle.LOST, "hp 0 = lost")
	b = fight(["spider"])
	Game.set_mp(10)
	b.enemies[0]["hp"] = 1
	b.use_skill("attack", b.enemies[0])
	check(Game.mp == 15, "win gives 5 mp")


## 탐험 카드와 이어지는 곳.
func _cards() -> void:
	for ev in DB.events.values():
		if ev.has("enemies"):
			var has_fight: bool = ev["choices"].any(func(c): return c["kind"] == "fight")
			check(has_fight and ev["enemies"].all(func(id): return DB.enemies.has(id)), "%s has a fight choice and real enemies" % ev["id"])
	var run := card("trapped_boar", [])
	var fight_choice: Dictionary = run.current_event()["choices"].filter(func(c): return c["kind"] == "fight")[0]
	run.resolve(fight_choice, {})
	check(run.battle != null and run.index == 0, "fight opens a battle, card not over")
	run.battle.enemies[0]["hp"] = 1
	run.battle.crit_chance = 0.0
	run.battle.use_skill("attack", run.battle.enemies[0])
	run.finish_battle()
	check(run.index == 1 and run.battle == null and run.gathered.size() == 2 and run.gathered[0]["quality"] == 50, "win: 2 tusks, 양호")
	run = card("trapped_boar", [])
	run.resolve(fight_choice, {})
	run.battle.flee()
	run.finish_battle()
	check(run.index == 1 and run.gathered.is_empty() and not run.finished, "flee: next card, no reward")
	run = card("trapped_boar", [])
	run.gathered.append(Game.make_ingredient("red_herb", 50))
	run.resolve(fight_choice, {})
	Game.set_hp(1)
	run.battle.use_skill("attack", run.battle.enemies[0])
	run.finish_battle()
	check(run.finished and run.gathered.is_empty() and Game.hp == Exploration.COLLAPSE_HP, "lose: materials gone, HP 30")
	# 물약 판정 실패 → HP 피해 없이 전투
	var opened := false
	for i in 200:
		run = card("wolves", [potion("calm", 10)])
		run.resolve(run.current_event()["choices"][0], run.bag[0])
		if run.battle:
			opened = true
			break
	check(opened and Game.hp == 100 and run.bag.is_empty(), "failed check starts a battle, no hp loss")


func card(id: String, bag: Array) -> Exploration:
	Game.set_hp(100)
	var run := Exploration.new("mist_forest", bag)
	run.deck = [id, "lost_in_mist"]
	return run


## 화면을 눌러서 한 판.
func _screen() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var run := card("wolves", [potion("fire")])
	main.show_screen("explore", {"run": run})
	await get_tree().process_frame
	var screen: Node = main.current
	screen._assign(2, {})
	screen._try()
	check(screen._try_btn.text == "전투 시작", "button says battle start")
	var before := Clock.total_minutes
	screen._try()
	await get_tree().process_frame
	var bs: BattleScreen = screen.get_children().filter(func(c): return c is BattleScreen)[0]
	bs.battle.crit_chance = 0.0
	bs._menu._buttons[0].pressed.emit()
	check(bs._pending.is_valid() and not bs._views[0].disabled, "two enemies: asks for a target")
	bs._views[0].pressed.emit()
	check(bs.battle.enemies[0]["hp"] == 8 and bs._views[0].disabled, "hit the chosen wolf")
	bs._menu._open_potions()
	check(bs._menu._list.get_child_count() == 1 and not bs._log.visible, "fire potion: throw only")
	bs.battle.enemies[0]["hp"] = 0
	bs.battle.enemies[1]["hp"] = 1
	bs._menu._buttons[0].pressed.emit()
	check(bs.battle.result == Battle.WON and bs._next.visible, "one left: hits at once and wins")
	check(Clock.total_minutes == before, "no time passes during the battle")
	bs._next.pressed.emit()
	await get_tree().process_frame
	check(run.index == 1 and run.gathered.size() == 2 and Clock.total_minutes == before + 60, "card over, 1 hour")
	check(screen._try_btn.text == "다음", "back to cards")
