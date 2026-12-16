class_name Exploration
extends RefCounted
## 탐험 한 번. 이벤트 카드를 순서대로 풀고, 성공하면 재료를 얻는다.
## 판정 성공률 = 50% + (효과 − 난이도) × 2%  (5~95%), 맨몸 25%. 중독이면 다음 판정 -10%.
## 재료 품질 = 성공률 ± 10 (맨몸 -10). HP가 0이 되면 탐험이 끝나고 이번에 얻은 재료를 잃는다.

const BARE_CHANCE := 25
const POISON_PENALTY := 10

var dungeon: Dictionary
var deck: Array = []
var index := 0
var bag: Array = []           ## 들고 온 물약
var gathered: Array = []      ## 이번 탐험에서 얻은 재료
var poisoned := false
var all_success := true
var finished := false


func _init(dungeon_id: String, bag_items: Array) -> void:
	dungeon = DB.dungeons[dungeon_id]
	bag = bag_items
	var pool: Array = dungeon["deck"].duplicate()
	if not dungeon["boss"]:
		pool.shuffle()
	deck = pool.slice(0, dungeon["draw"])
	if dungeon["fixed_last"] != "":
		deck.append(dungeon["fixed_last"])


func current_event() -> Dictionary:
	return DB.events[deck[index]]


## potion == {} 이면 맨몸.
func chance(choice: Dictionary, potion: Dictionary) -> int:
	var c: float
	if potion.is_empty():
		c = BARE_CHANCE
	else:
		var eff := PotionMath.effect(potion)
		if current_event()["element"] == "fire" and choice["tag"] == "냉기":
			eff *= 2.0
		c = 50.0 + (eff - choice["diff"]) * 2.0
	if poisoned:
		c -= POISON_PENALTY
	return clampi(roundi(c), 5, 95)


## 판정. 결과 문장 반환.
func resolve(choice: Dictionary, potion: Dictionary) -> String:
	var ev := current_event()
	var rate := chance(choice, potion)
	if not potion.is_empty():
		Game.remove_same(bag, potion)
	poisoned = false
	var roll := randi_range(1, 100)
	var lines: Array = []
	if roll <= rate:
		lines.append("성공! (%d%%)" % rate)
		var q := rate + randi_range(-10, 10) - (10 if potion.is_empty() else 0)
		for pair in ev["reward"]:
			var n: int = pair[1]
			if DB.ingredients[pair[0]].get("rich_slots", []).has(Clock.slot):
				n += 1
			_gain(pair[0], n, q, lines)
		if ev["time_material"]:
			_gain(_time_material(), 1, q, lines)
	else:
		all_success = false
		lines.append("실패... (%d%%)" % rate)
		var f: Dictionary = ev["fail"]
		if f.has("hp"):
			Game.set_hp(Game.hp - f["hp"])
			lines.append("HP -%d" % f["hp"])
		if f.get("poison", false):
			poisoned = true
			lines.append("중독됐다! 다음 판정 -10%")
		if f.has("lose_ingredient") and not gathered.is_empty():
			var lost: Dictionary = gathered.pop_at(randi() % gathered.size())
			lines.append("%s을(를) 잃어버렸다." % DB.item_name(lost))
	index += 1
	if Game.hp <= 0:
		finished = true
		lines.append("쓰러졌다! 겨우 공방으로 돌아왔다.")
		if not gathered.is_empty():
			gathered.clear()
			lines.append("이번 탐험에서 얻은 재료를 모두 잃어버렸다.")
	elif index >= deck.size():
		finished = true
		_finish_boss(lines)
	return "\n".join(lines)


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
	Game.add_fame(dungeon["boss_fame"])
	lines.append("용암 골렘을 쓰러뜨렸다! 명성 +%d" % dungeon["boss_fame"])


func _gain(id: String, n: int, q: int, lines: Array) -> void:
	for i in n:
		gathered.append(Game.make_ingredient(id, q))
	lines.append("%s ×%d 획득 (품질 %d)" % [DB.ingredients[id]["name"], n, clampi(q, 1, 100)])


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
	for p in bag:
		Game.items.append(p)
	Game.changed.emit()
