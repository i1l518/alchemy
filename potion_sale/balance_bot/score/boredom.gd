extends RefCounted
## 8. 지루함: 할 일 없이 기다린 비율 + 똑같은 행동이 이어진 횟수 (시장과 잠은 세지 않는다).

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const NOT_COUNTED := ["buy", "sleep"]


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var awake := maxf(1.0, log.end["minutes"] - log.sleep_minutes)
	var idle := log.idle_minutes / awake
	var longest := 0
	var row := 0
	var last := ""
	for a in log.actions:
		if NOT_COUNTED.has(a["key"]):
			continue
		row = row + 1 if a["key"] == last else 1
		last = a["key"]
		longest = maxi(longest, row)
	var score := (Rating.slope(idle, targets["idle_ratio"][0], targets["idle_ratio"][1])
		+ Rating.slope(longest, targets["repeat"][0], targets["repeat"][1])) / 2.0
	return {"score": score, "idle": idle, "repeat": longest}
