class_name PotionEffects
## 전투에서 쓰는 물약 (탐험·전투 명세서 4장). 효과는 태그로 정해지고, 방어력을 무시하며 스킬로 오르지 않는다.
## 품질이 우수 이상이면 물약 데이터의 good_effect가 더 붙는다.

const THROW_TAGS := ["온기", "냉기", "독", "상처", "수면", "진정", "환각"]
const DRINK_TAGS := ["치유", "해독", "활력", "집중"]
const GOOD_GRADE := 3        ## 우수
const TURNS := 3
const SLEEP_TURNS := 2
const POISON_RATE := 0.4
const WOUND_RATE := 0.7
const SPLASH_RATE := 0.5
const CALM_CUT := 0.3
const MISS_CHANCE := 0.5     ## 환각
const BUFF := 1.5            ## 활력·집중
const REGEN := 5
const GOOD_TEXT := {
	"splash": "옆의 적에게도 50% 피해", "freeze": "1턴 얼어붙음", "spread": "쓰러지면 독이 옮음",
	"all": "모든 적에게 적용", "regen": "3턴 동안 HP 5씩 더 회복", "pierce": "3턴 동안 방어력 무시",
}


static func can_throw(potion: Dictionary) -> bool:
	return PotionMath.has_any_tag(potion, THROW_TAGS)


static func can_drink(potion: Dictionary) -> bool:
	return PotionMath.has_any_tag(potion, DRINK_TAGS)


static func good_effect(potion: Dictionary) -> String:
	if Quality.grade_of(potion["quality"]) < GOOD_GRADE:
		return ""
	return DB.potions[potion["id"]].get("good_effect", "")


static func throw_at(battle: Battle, potion: Dictionary, target: Dictionary) -> void:
	var tags: Array = DB.potions[potion["id"]]["tags"]
	var power := PotionMath.effect(potion)
	var good := good_effect(potion)
	battle.say("%s을(를) 던졌다." % DB.item_name(potion))
	# 피해를 먼저 준다. 잠든 적은 맞으면 깨기 때문이다
	for element in ["온기", "냉기"]:
		if tags.has(element):
			var near := battle.neighbors(target)
			_hit(battle, target, power, element)
			if good == "splash":
				for e in near:
					_hit(battle, e, power * SPLASH_RATE, element)
	if tags.has("상처"):
		_hit(battle, target, power * WOUND_RATE, "상처")
		BattleStatus.put(target["states"], "wound", TURNS, true)
	if target["hp"] <= 0:
		return
	if tags.has("독"):
		var each := maxi(1, roundi(power * POISON_RATE * Damage.element_factor(target, "독")))
		BattleStatus.put(target["states"], "poison", TURNS, false, {"value": each, "spread": good == "spread"})
	if good == "freeze":
		BattleStatus.put(target["states"], "freeze", 1)
	if tags.has("수면"):
		BattleStatus.put(target["states"], "sleep", SLEEP_TURNS)
	elif tags.has("진정"):
		for e in (battle.alive() if good == "all" else [target]):
			BattleStatus.put(e["states"], "calm", TURNS)
	if tags.has("환각"):
		BattleStatus.put(target["states"], "illusion", TURNS)


static func _hit(battle: Battle, enemy: Dictionary, power: float, element: String) -> void:
	battle.hurt(enemy, maxi(1, roundi(power * Damage.element_factor(enemy, element))))


static func drink(battle: Battle, potion: Dictionary) -> void:
	var tags: Array = DB.potions[potion["id"]]["tags"]
	var good := good_effect(potion)
	battle.say("%s을(를) 마셨다." % DB.item_name(potion))
	if tags.has("치유"):
		var heal := roundi(PotionMath.effect(potion))
		Game.set_hp(Game.hp + heal)
		battle.say("HP +%d" % heal)
	if tags.has("해독") and battle.poisoned:
		battle.poisoned = false
		battle.say("독이 풀렸다.")
	if tags.has("활력"):
		BattleStatus.put(battle.states, "strong", TURNS, true)
	if tags.has("집중"):
		BattleStatus.put(battle.states, "focus", TURNS, true)
	if good == "regen":
		BattleStatus.put(battle.states, "regen", TURNS)
	if good == "pierce":
		BattleStatus.put(battle.states, "pierce", TURNS, true)
