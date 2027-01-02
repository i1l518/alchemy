class_name Exploration
extends RefCounted
## 탐험 한 번. 이벤트 카드를 순서대로 풀고, 성공하면 재료를 얻는다. (탐험 이벤트 초안.md)
## 선택지 종류: potion(태그 물약으로 판정) / bare(맨몸 25%) / give(물약을 주면 성공, 판정 없음)
##              / free(그냥 받음) / pass(지나치기) / fight(싸우기)
## 적이 있는 카드(enemies)는 싸우기를 고르거나 물약 판정에 실패하면 battle이 생긴다. 전투가 끝나면 finish_battle을 부른다.
## 판정 성공률 = 50% + (효과 − 난이도) × 2%  (5~95%), 맨몸 25%. 중독이면 다음 판정 -10%.
## 재료 품질 = 성공률이 들어가는 단계 (무작위 없음). give는 준 물약 품질, free는 FREE_QUALITY.
## HP가 0이 되면 탐험이 끝나고 이번에 얻은 재료를 잃는다. 공방에서 HP 30으로 깨어난다.
## 이벤트 1장 = 게임 시간 event_minutes (보통 1시간, 보스 2시간). 안 잔 채 06:00이 되면 기절 (시간 명세서 4장).
## 표식(Game.flags)은 탐험이 끝나도 남는다. 표식이 생기면 그 후속 카드가 다음 탐험에 반드시 1장 나온다.

const BARE_CHANCE := 25
const POISON_PENALTY := 10
const FREE_QUALITY := 50
const COLLAPSE_HP := 30       ## HP 0으로 쓰러진 뒤 공방에서 깨어날 때의 HP

var dungeon: Dictionary
var deck: Array = []
var index := 0
var bag: Array = []           ## 들고 온 물약
var gathered: Array = []      ## 이번 탐험에서 얻은 재료
var poisoned := false
var all_success := true
var finished := false
var battle: Battle            ## 싸우는 중이면 그 전투, 아니면 null
var _fight := {}              ## 이 카드의 싸우기 선택지


func _init(dungeon_id: String, bag_items: Array) -> void:
	dungeon = DB.dungeons[dungeon_id]
	bag = bag_items
	if dungeon["boss"]:
		deck = dungeon["deck"].slice(0, dungeon["draw"])
	else:
		deck = _build_deck()
	if dungeon["fixed_last"] != "":
		deck.append(dungeon["fixed_last"])


func _build_deck() -> Array:
	var follows: Array = dungeon["follow"].filter(_follow_open)
	var base: Array = dungeon["deck"].filter(func(id): return not _hidden(id))
	var out: Array = []
	if not follows.is_empty():
		out.append(follows[0])     ## 열린 후속 카드 1장은 반드시
	var pool: Array = base + follows.slice(1)
	pool.shuffle()
	for id in pool:
		if out.size() >= dungeon["draw"]:
			break
		out.append(id)
	out.shuffle()
	return out


func _follow_open(id: String) -> bool:
	var ev: Dictionary = DB.events[id]
	return Game.flags.has(ev["requires_flag"]) and not Game.flags.has("seen:" + id)


func _hidden(id: String) -> bool:
	var f: String = DB.events[id]["hide_if_flag"]
	return f != "" and Game.flags.has(f)


func event_minutes() -> int:
	return int(dungeon["event_minutes"])


func total_minutes() -> int:
	return deck.size() * event_minutes()


func stimulant_in_bag() -> Dictionary:
	for p in bag:
		if p["id"] == "stimulant":
			return p
	return {}


## 기절: 이번 탐험에서 얻은 재료를 모두 잃고 끝난다. 들고 간 물약은 돌아온다.
## (명성별 결과는 탐험 가방·기절 명세서 승인 후)
func faint() -> String:
	finished = true
	gathered.clear()
	return "날이 밝아 온다... 눈앞이 캄캄해지며 쓰러졌다.\n눈을 떠 보니 공방이다. 이번 탐험에서 얻은 재료를 모두 잃었다."


func current_event() -> Dictionary:
	return DB.events[deck[index]]


static func needs_potion(choice: Dictionary) -> bool:
	return choice["kind"] == "potion" or choice["kind"] == "give"


## 이 선택지에 이 물약을 쓸 수 있나.
static func fits(choice: Dictionary, potion: Dictionary) -> bool:
	match choice["kind"]:
		"potion":
			return PotionMath.has_tag(potion, choice["tag"])
		"give":
			return PotionMath.has_any_tag(potion, choice["tags"])
	return false


func difficulty(choice: Dictionary) -> int:
	var d: int = choice.get("diff", 0)
	var ev := current_event()
	if ev.get("easier_flag", "") != "" and Game.flags.has(ev["easier_flag"]):
		d -= int(ev["easier_amount"])
	return d


## 성공률 (%). give·free·pass는 100. potion == {} 이면 맨몸.
func chance(choice: Dictionary, potion: Dictionary) -> int:
	var c: float
	match choice["kind"]:
		"give", "free", "pass", "fight":
			return 100
		"bare":
			c = BARE_CHANCE
		_:
			var eff := PotionMath.effect(potion)
			if current_event()["element"] == "fire" and choice["tag"] == "냉기":
				eff *= 2.0
			c = 50.0 + (eff - difficulty(choice)) * 2.0
	if poisoned:
		c -= POISON_PENALTY
	return clampi(roundi(c), 5, 95)


## 선택지를 실행한다. 결과 문장 반환.
func resolve(choice: Dictionary, potion: Dictionary) -> String:
	var ev := current_event()
	var kind: String = choice["kind"]
	var rolls := kind == "potion" or kind == "bare"
	var rate := chance(choice, potion)
	if not potion.is_empty():
		Game.remove_same(bag, potion)
	if rolls:
		poisoned = false
	Game.flags["seen:" + ev["id"]] = true
	var lines: Array = []
	if kind == "fight":
		lines.append(choice["text"])
		_start_battle(ev)
		return "\n".join(lines)
	if kind == "pass":
		lines.append(choice["text"])
	elif not rolls or randi_range(1, 100) <= rate:
		lines.append(choice["text"])
		if rolls:
			lines.append("성공! (%d%%)" % rate)
		_give_reward(ev, choice, potion, rate, lines)
		var flag: String = choice.get("sets_flag", "")
		if flag != "":
			Game.flags[flag] = true
	else:
		all_success = false
		lines.append(choice["fail_text"])
		lines.append("실패... (%d%%)" % rate)
		if ev.has("enemies"):
			_start_battle(ev)
			return "\n".join(lines)
		_apply_fail(choice.get("fail", ev["fail"]), lines)
	_end_card(lines)
	return "\n".join(lines)


func _start_battle(ev: Dictionary) -> void:
	_fight = ev["choices"].filter(func(c): return c["kind"] == "fight")[0]
	battle = Battle.new(ev["enemies"], bag, poisoned)


## 전투가 끝난 뒤. 이기면 싸우기 보상(양호), 도망치면 보상 없이 다음 카드, 지면 HP 0과 같다.
func finish_battle() -> String:
	var lines: Array = []
	poisoned = battle.poisoned
	if battle.result == Battle.WON:
		lines.append(_fight["win_text"])
		_give_reward(current_event(), _fight, {}, 100, lines)
	elif battle.result == Battle.FLED:
		lines.append("뒤도 돌아보지 않고 달렸다. 여기서는 아무것도 얻지 못했다.")
	battle = null
	_end_card(lines)
	return "\n".join(lines)


## 카드 1장이 끝났다. HP가 0이면 쓰러지고, 마지막 카드였으면 탐험이 끝난다.
func _end_card(lines: Array) -> void:
	index += 1
	if Game.hp <= 0:
		finished = true
		Game.set_hp(COLLAPSE_HP)
		lines.append("쓰러졌다! 눈을 떠 보니 공방이다. (HP %d)" % COLLAPSE_HP)
		if not gathered.is_empty():
			gathered.clear()
			lines.append("이번 탐험에서 얻은 재료를 모두 잃어버렸다.")
	elif index >= deck.size():
		finished = true
		_finish_boss(lines)


func _give_reward(ev: Dictionary, choice: Dictionary, potion: Dictionary, rate: int, lines: Array) -> void:
	var q: int
	match choice["kind"]:
		"give":
			q = potion["quality"] if choice.get("quality", "") == "potion" else FREE_QUALITY
		"free", "fight":
			q = FREE_QUALITY
		_:
			q = rate
	AreaLevel.did("gather")
	var reward: Array = choice.get("reward", ev["reward"])
	for pair in reward:
		var n: int = pair[1]
		if DB.ingredients[pair[0]].get("rich_slots", []).has(Clock.slot):
			n += 1
		_gain(pair[0], n, q, lines)
	var tm: int = choice.get("time_material", ev["time_material"])
	if tm > 0:
		_gain(_time_material(), tm, q, lines)


func _apply_fail(f: Dictionary, lines: Array) -> void:
	if f.has("hp"):
		Game.set_hp(Game.hp - f["hp"])
		lines.append("HP -%d" % f["hp"])
	if f.get("poison", false):
		poisoned = true
		lines.append("중독됐다! 다음 판정 -10%")
	if f.has("lose_ingredient") and not gathered.is_empty():
		var lost: Dictionary = gathered.pop_at(randi() % gathered.size())
		lines.append("%s을(를) 잃어버렸다." % DB.item_name(lost))


func drink(potion: Dictionary) -> String:
	if not PotionMath.has_tag(potion, "치유"):
		return "이건 지금 마셔도 소용없다."
	Game.remove_same(bag, potion)
	var heal := roundi(PotionMath.effect(potion))
	Game.set_hp(Game.hp + heal)
	if potion["id"] == "antidote":
		poisoned = false
	return "%s을(를) 마셨다. HP +%d" % [DB.item_name(potion), heal]


func _finish_boss(lines: Array) -> void:
	if not dungeon["boss"] or not all_success:
		return
	for pair in dungeon["boss_reward"]:
		_gain(pair[0], pair[1], 80, lines)
	lines.append("용암 골렘을 쓰러뜨렸다!")
	for pid in dungeon.get("boss_recipes", []):
		if Game.learn_recipe(pid):
			lines.append("핵 밑에 깔린 그을린 양피지... %s 레시피를 배웠다!" % DB.potions[pid]["name"])
			Game.today["notes"].append("레시피 배움: %s" % DB.potions[pid]["name"])


func _gain(id: String, n: int, q: int, lines: Array) -> void:
	for i in n:
		gathered.append(Game.make_ingredient(id, q))
	lines.append("%s ×%d 획득 (%s)" % [DB.ingredients[id]["name"], n, Quality.name_of(q)])


func _time_material() -> String:
	match Clock.slot:
		0, 1:
			return "antidote_herb"
		2:
			return "evening_primrose"
		_:
			return "moon_moss"


## 탐험 끝: 재료와 남은 물약을 서랍에 넣는다.
func bring_home() -> void:
	for item in gathered:
		Game.items.append(item)
		Game.log_gathered(item["id"])
	for p in bag:
		Game.items.append(p)
	Game.changed.emit()
