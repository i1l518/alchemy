class_name Damage
## 피해 계산 (탐험·전투 명세서 3장).

const WEAK := 2.0
const RESIST := 0.5


static func element_factor(enemy: Dictionary, element: String) -> float:
	if enemy["data"]["weak"].has(element):
		return WEAK
	if enemy["data"]["resist"].has(element):
		return RESIST
	return 1.0


## 적이 입는 피해 = 위력 × 배율 - 방어력 (최소 1).
static func to_enemy(power: float, enemy: Dictionary, pierce := false) -> int:
	var defense: int = 0 if pierce or enemy["states"].has("wound") else int(enemy["data"]["defense"])
	return maxi(1, roundi(power) - defense)


## 내가 입는 피해. guard = 이번 턴에 쓴 방어 기술의 감소율 {"physical", "magic"}, 안 막았으면 {}.
static func to_player(power: float, school: String, guard: Dictionary) -> int:
	return maxi(1, roundi(power * (1.0 - float(guard.get(school, 0.0)))))
