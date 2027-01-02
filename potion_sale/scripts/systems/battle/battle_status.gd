class_name BattleStatus
## 전투 중에 걸린 상태. 상태 모음 = {이름: {"turns", "fresh", "value", ...}}. 라운드가 끝날 때 1턴씩 줄어든다.
## fresh = 다음 내 턴부터 세야 하는 상태 (내 강화, 적 방어력 0). 걸린 라운드에는 줄지 않는다.

const NAMES := {
	"sleep": "잠듦", "freeze": "얼음", "calm": "진정", "illusion": "환각", "poison": "독", "wound": "방어 0",
	"strong": "물리 강화", "focus": "마법 강화", "pierce": "방어 무시", "regen": "회복", "weak": "약해짐",
}
const HOLDS := ["sleep", "freeze"]   ## 행동을 못 하게 하는 상태


static func put(states: Dictionary, id: String, turns: int, fresh := false, more := {}) -> void:
	var s := {"turns": turns, "fresh": fresh}
	s.merge(more)
	states[id] = s


static func held(states: Dictionary) -> String:
	for id in HOLDS:
		if states.has(id):
			return NAMES[id]
	return ""


static func tick(states: Dictionary) -> void:
	for id in states.keys():
		var s: Dictionary = states[id]
		if s["fresh"]:
			s["fresh"] = false
			continue
		s["turns"] -= 1
		if s["turns"] <= 0:
			states.erase(id)


## "독 3 · 진정 2"
static func text(states: Dictionary) -> String:
	var out: Array[String] = []
	for id in states:
		out.append("%s %d" % [NAMES[id], states[id]["turns"]])
	return " · ".join(out)
