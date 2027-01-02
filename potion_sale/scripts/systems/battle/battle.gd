class_name Battle
extends RefCounted
## 턴제 전투 한 번 (탐험·전투 명세서 3장). 내가 한 번 행동하면 적이 차례로 행동하고 라운드가 끝난다.
## 화면은 use_skill / throw_potion / drink_potion / flee를 부르고 lines(이번 라운드 글)와 상태를 그린다.
## 경험치: 기술 1번에 그 영역 1. 방어는 공격을 실제로 막았을 때만. 영역마다 전투 1번에 최대 battle_cap. 도망치면 없다.

const WON := "won"
const LOST := "lost"
const FLED := "fled"
const ENDED := "ended"   ## 각성제 심장마비로 게임이 끝남
const POISON_HP := 3

var enemies: Array = []
var bag: Array = []           ## 탐험 가방과 같은 배열. 쓴 물약은 여기서 빠진다
var states := {}              ## 나에게 걸린 상태 (BattleStatus)
var poisoned := false
var result := ""              ## "" = 싸우는 중
var lines: Array[String] = []
var crit_chance: float
var _guard := {}              ## 이번 턴에 쓴 방어 기술
var _guard_paid := false
var _exp := {}


func _init(enemy_ids: Array, bag_items: Array, is_poisoned := false) -> void:
	bag = bag_items
	poisoned = is_poisoned
	crit_chance = float(DB.balance["battle"]["crit_chance"])
	for i in enemy_ids.size():
		enemies.append(EnemyAI.create(enemy_ids[i], i))


func alive() -> Array:
	return enemies.filter(func(e): return e["hp"] > 0)


## 바로 옆에 살아 있는 적 (왼쪽, 오른쪽 하나씩). 쓰러진 적은 건너뛴다.
func neighbors(enemy: Dictionary) -> Array:
	var row := enemies.filter(func(e): return e["hp"] > 0 or is_same(e, enemy))
	var at := 0
	for i in row.size():
		if is_same(row[i], enemy):
			at = i
	var out: Array = []
	if at > 0:
		out.append(row[at - 1])
	if at < row.size() - 1:
		out.append(row[at + 1])
	return out


func say(text: String) -> void:
	lines.append(text)


# ---------------- 내 행동 ----------------

## 쓸 수 없으면 이유, 쓸 수 있으면 "".
static func why_not(skill_id: String) -> String:
	if Game.mp < int(DB.battle_skills[skill_id]["mp"]):
		return "MP가 모자라다."
	return ""


func use_skill(skill_id: String, target := {}) -> void:
	if result != "" or why_not(skill_id) != "":
		return
	_start_turn()
	var skill: Dictionary = DB.battle_skills[skill_id]
	Game.set_mp(Game.mp - int(skill["mp"]))
	if skill["kind"] == "guard":
		_guard = skill
		say("%s 자세를 잡았다." % skill["name"])
	else:
		_attack(skill, target)
		_add_exp(skill["area"])
	_end_turn()


func _attack(skill: Dictionary, target: Dictionary) -> void:
	var power := float(skill["power"])
	if states.has("strong") and skill["school"] == "physical":
		power *= PotionEffects.BUFF
	if states.has("focus") and skill["school"] == "magic":
		power *= PotionEffects.BUFF
	if states.has("weak"):
		power *= 1.0 - EnemyAI.SCREECH_CUT
	var crit := randf() < crit_chance
	if crit:
		power *= float(DB.balance["battle"]["crit_power"])
	say("%s!%s" % [skill["name"], " 치명타!" if crit else ""])
	hurt(target, Damage.to_enemy(power, target, states.has("pierce")))


func throw_potion(potion: Dictionary, target: Dictionary) -> void:
	if result != "" or not PotionEffects.can_throw(potion) or not Game.remove_same(bag, potion):
		return
	_start_turn()
	PotionEffects.throw_at(self, potion, target)
	_end_turn()


func drink_potion(potion: Dictionary) -> void:
	if result != "" or not PotionEffects.can_drink(potion):
		return
	# 전투에서 마신 각성제도 06:00 기절을 막고, 하루 1개·이틀 연속 규칙을 따른다
	if potion["id"] == "stimulant" and not Clock.drink_stimulant():
		return
	Game.remove_same(bag, potion)
	if Game.ended:
		result = ENDED
		return
	_start_turn()
	PotionEffects.drink(self, potion)
	_end_turn()


## 일반 전투에서는 언제나 성공한다.
func flee() -> void:
	if result != "":
		return
	lines.clear()
	say("재빨리 도망쳤다.")
	result = FLED


# ---------------- 라운드 ----------------

func _start_turn() -> void:
	lines.clear()
	_guard = {}
	_guard_paid = false


func _end_turn() -> void:
	if _check_end():
		return
	if poisoned:
		Game.set_hp(Game.hp - POISON_HP)
		say("중독: HP -%d" % POISON_HP)
		if _check_end():
			return
	for e in alive():
		_enemy_turn(e)
		if _check_end():
			return
	for e in alive():
		if e["hp"] > 0 and e["states"].has("poison"):
			hurt(e, e["states"]["poison"]["value"], false)
	if _check_end():
		return
	if states.has("regen"):
		Game.set_hp(Game.hp + PotionEffects.REGEN)
	BattleStatus.tick(states)
	for e in alive():
		BattleStatus.tick(e["states"])


func _enemy_turn(e: Dictionary) -> void:
	var who: String = e["data"]["name"]
	var held := BattleStatus.held(e["states"])
	if held != "":
		say("%s: 움직이지 못한다. (%s)" % [who, held])
		return
	var a := EnemyAI.next_action(e)
	e["step"] += 1
	match a["kind"]:
		"ready":
			say("%s: 힘을 모은다." % who)
			return
		"screech":
			BattleStatus.put(states, "weak", 1, true)
			say("%s: 비명! 다음 턴에 내 위력이 약해진다." % who)
			return
	if e["states"].has("illusion") and randf() < PotionEffects.MISS_CHANCE:
		say("%s: 헛것을 보고 빗나갔다." % who)
		return
	var n := Damage.to_player(EnemyAI.power_of(e, a), a["school"], _guard.get("cut", {}))
	Game.set_hp(Game.hp - n)
	say("%s: %s HP -%d%s" % [who, "강한 공격!" if a["kind"] == "strong" else "공격.", n, " (막음)" if not _guard.is_empty() else ""])
	if a.get("poison", false) and not poisoned:
		poisoned = true
		say("중독됐다!")
	if not _guard.is_empty() and not _guard_paid:
		_guard_paid = true
		_add_exp(_guard["area"])


## 적에게 피해. wakes = 맞은 적이 잠에서 깨나 (독 피해로는 안 깬다).
func hurt(enemy: Dictionary, amount: int, wakes := true) -> void:
	if enemy["hp"] <= 0:
		return
	enemy["hp"] = maxi(0, enemy["hp"] - amount)
	say("%s에게 %d 피해%s" % [enemy["data"]["name"], amount, "" if wakes else " (독)"])
	if wakes:
		enemy["states"].erase("sleep")
	if enemy["hp"] == 0:
		say("%s을(를) 쓰러뜨렸다!" % enemy["data"]["name"])
		_spread_poison(enemy)


## 우수 이상 독 물약: 쓰러진 적의 독이 옆의 적에게 옮는다.
func _spread_poison(enemy: Dictionary) -> void:
	var poison: Dictionary = enemy["states"].get("poison", {})
	var near := neighbors(enemy)
	if poison.get("spread", false) and not near.is_empty():
		BattleStatus.put(near[0]["states"], "poison", PotionEffects.TURNS, false, {"value": poison["value"], "spread": true})
		say("독이 %s에게 옮았다." % near[0]["data"]["name"])


func _add_exp(area: String) -> void:
	_exp[area] = mini(_exp.get(area, 0) + 1, int(DB.balance["growth"]["battle_cap"]))


func _check_end() -> bool:
	if Game.hp <= 0:
		result = LOST
	elif alive().is_empty():
		result = WON
		Game.set_mp(Game.mp + int(DB.balance["battle"]["win_mp"]))
	else:
		return false
	for area in _exp:
		AreaLevel.gain(area, _exp[area])
	return true
