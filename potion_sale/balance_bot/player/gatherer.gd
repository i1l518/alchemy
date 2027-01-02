extends RefCounted
## 탐험. 갈 곳과 들고 갈 물약을 고르고, 카드마다 기대값이 가장 큰 선택을 한다.
## 시간이 넘어가는 규칙(각성제, 기절)은 탐험 화면(explore_screen.gd)과 같다.

const Context := preload("res://balance_bot/player/context.gd")
const MIN_HP := {"mist_forest": 45, "lava_cave": 70, "lava_golem": 91}
const CAVE_TAGS := ["온기", "냉기", "독", "상처"]
const HEAL_BELOW := 50
const BOSS := "lava_golem"

var ctx: Context


func _init(context: Context) -> void:
	ctx = context


## 떠난다. 갈 수 없으면 false.
func explore() -> bool:
	var target := _choose()
	if target == "":
		return false
	var bag := _pack(target)
	for p in bag:
		Game.remove_item(p)
	var run := Exploration.new(target, bag)
	ctx.did("explore:" + target)
	Clock.exploring = true
	var fell := false
	while not run.finished and not Game.ended:
		_heal(run)
		var pick := _best_choice(run)
		if not pick["potion"].is_empty():
			ctx.log.used.append({"at": ctx.now(), "potion": pick["potion"]["id"]})
		run.resolve(pick["choice"], pick["potion"])
		if run.battle:   # 아직 전투를 할 줄 몰라서 늘 도망친다 (봇 수정은 따로)
			run.battle.flee()
			run.finish_battle()
		fell = run.finished and run.index < run.deck.size()
		fell = _pass_time(run) or fell
	run.bring_home()
	Clock.exploring = false
	ctx.log.trips.append({"at": ctx.now(), "dungeon": target, "found": run.gathered.size(), "fell": fell})
	return true


## 이벤트 1장만큼 시간을 보낸다. 기절했으면 true.
func _pass_time(run: Exploration) -> bool:
	var m := run.event_minutes()
	if Clock.would_faint_within(m):
		var stim := run.stimulant_in_bag()
		if stim.is_empty() or Clock.stimulant_yesterday:   # 이틀 연속은 안 마신다
			Clock.advance(Clock.minutes_to_dawn())
			run.faint()
			return true
		Game.remove_same(run.bag, stim)
		Clock.drink_stimulant()
	Clock.advance(m)
	return false


# ---------------- 어디로 ----------------

func _choose() -> String:
	if _can_go(BOSS) and not Game.known_recipes.has("warm_sleep") and _boss_ready():
		return BOSS
	var need_cave := ctx.shortage().keys().any(func(t): return CAVE_TAGS.has(t) and _lacks_cave_material(t))
	var helpful := _pack("lava_cave").size()
	if need_cave and _can_go("lava_cave") and helpful >= (1 if int(ctx.style["bag"]) >= 4 else 2):
		return "lava_cave"
	return "mist_forest" if _can_go("mist_forest") else ""


static func _can_go(id: String) -> bool:
	var d: Dictionary = DB.dungeons[id]
	var time: int = int(d["event_minutes"]) * (int(d["draw"]) + (1 if d["fixed_last"] != "" else 0))
	return Game.hp >= MIN_HP[id] and not Clock.would_faint_within(time)


static func _lacks_cave_material(tag: String) -> bool:
	var id: String = {"온기": "fire_stone", "냉기": "frost_crystal", "독": "poison_mushroom", "상처": "poison_mushroom"}[tag]
	return not Game.items.any(func(i): return i["kind"] == "ingredient" and i["id"] == id)


func _boss_ready() -> bool:
	var run := Exploration.new(BOSS, _pack(BOSS))
	if run.bag.size() < 3:
		return false
	var all := 1.0
	for i in 3:
		run.index = i
		all *= _best_rate(run, run.bag[i]) / 100.0
	return pow(all, 1.0 / 3.0) * 100.0 >= float(ctx.style["boss_chance"])


static func _best_rate(run: Exploration, potion: Dictionary) -> int:
	var best := 0
	for c in run.current_event()["choices"]:
		if c["kind"] == "potion" and Exploration.fits(c, potion):
			best = maxi(best, run.chance(c, potion))
	return best


## 그곳 카드에 가장 많이 쓸 수 있는 물약부터 담는다. 같은 태그만 몰지 않는다 (보스는 몰아도 된다).
func _pack(dungeon_id: String) -> Array:
	var size := Game.BAG_SIZE if dungeon_id == BOSS else int(ctx.style["bag"])
	var uses := {}
	var deck: Array = DB.dungeons[dungeon_id]["deck"].duplicate()
	if DB.dungeons[dungeon_id]["fixed_last"] != "":
		deck.append(DB.dungeons[dungeon_id]["fixed_last"])
	for ev in deck:
		for c in DB.events[ev]["choices"]:
			for t in ([c["tag"]] if c["kind"] == "potion" else c.get("tags", [])):
				uses[t] = uses.get(t, 0) + 1
	var left := Context.potions()
	var bag: Array = []
	while bag.size() < size and not left.is_empty():
		var best := {}
		var best_value := 0.0
		for p in left:
			var v := 0.0
			for t in DB.potions[p["id"]]["tags"]:
				v += uses.get(t, 0)
			if dungeon_id != BOSS:
				v /= 1.0 + 2.0 * bag.filter(func(b): return b["id"] == p["id"]).size()
			v *= PotionMath.effect(p) / 30.0
			if v > best_value:
				best = p
				best_value = v
		if best.is_empty():
			break
		bag.append(best)
		Game.remove_same(left, best)
	return bag


# ---------------- 카드 ----------------

func _heal(run: Exploration) -> void:
	if Game.hp >= HEAL_BELOW:
		return
	var heals := Context.with_tag(run.bag, "치유")
	if not heals.is_empty():
		ctx.log.used.append({"at": ctx.now(), "potion": heals[0]["id"]})
		run.drink(heals[0])


func _best_choice(run: Exploration) -> Dictionary:
	var best := {}
	for c in run.current_event()["choices"]:
		var options: Array = run.bag.filter(func(p): return Exploration.fits(c, p)) if Exploration.needs_potion(c) else [{}]
		for p in options:
			var v := _value(run, c, p)
			if best.is_empty() or v > best["value"]:
				best = {"choice": c, "potion": p, "value": v}
	return best


## 기대값 (gold 어림). 처음 보는 부탁은 궁금해서 조금 더 쳐 준다.
func _value(run: Exploration, c: Dictionary, potion: Dictionary) -> float:
	var ev := run.current_event()
	if c["kind"] == "pass" or c["kind"] == "fight":
		return 0.0
	var unit := ctx.average_price() * 0.6
	var rate := run.chance(c, potion) / 100.0
	var gain := 0.0
	for pair in c.get("reward", ev["reward"]):
		gain += pair[1] * unit
	gain += int(c.get("time_material", ev["time_material"])) * unit
	if run.dungeon["boss"] and run.all_success:
		gain += 20.0 * unit
	if c.get("sets_flag", "") != "":
		gain += unit
	var hurt: int = c.get("fail", ev["fail"]).get("hp", 0)
	var loss := hurt * unit * 0.04
	if hurt >= Game.hp:
		loss += (run.gathered.size() + 3) * unit
	var cost := 0.0 if potion.is_empty() else PotionMath.price(potion) * 0.7
	return rate * gain - (1.0 - rate) * loss - cost
