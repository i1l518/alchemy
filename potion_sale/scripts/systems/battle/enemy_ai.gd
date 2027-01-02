class_name EnemyAI
## 적의 행동. actions를 차례로 되풀이한다. 행동을 못 한 턴에는 순서가 넘어가지 않는다.

const SCREECH_CUT := 0.3   ## 비명: 내 다음 턴 위력 감소


## 같은 적이 여럿이면 시작 순서를 어긋나게 해서 강한 공격이 한 턴에 몰리지 않게 한다.
static func create(id: String, place: int) -> Dictionary:
	var data: Dictionary = DB.enemies[id]
	return {"data": data, "hp": int(data["hp"]), "states": {}, "step": place}


static func next_action(enemy: Dictionary) -> Dictionary:
	var actions: Array = enemy["data"]["actions"]
	return actions[enemy["step"] % actions.size()]


## 예고 글 (적 머리 위).
static func intent_text(enemy: Dictionary) -> String:
	var held := BattleStatus.held(enemy["states"])
	if held != "":
		return held
	var a := next_action(enemy)
	match a["kind"]:
		"ready":
			return "힘을 모은다"
		"screech":
			return "비명"
	return "%s%s %d" % ["강한 " if a["kind"] == "strong" else "", "마법" if a["school"] == "magic" else "물리", roundi(power_of(enemy, a))]


static func power_of(enemy: Dictionary, action: Dictionary) -> float:
	var p := float(action["power"])
	if enemy["states"].has("calm"):
		p *= 1.0 - PotionEffects.CALM_CUT
	return p
