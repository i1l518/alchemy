extends RefCounted
## 6. 물약 종류 수: 배운 물약 중 실제로 팔거나 탐험에서 쓴 종류의 비율.
## 등급 규칙(1.5배)은 고급 물약이 게임에 들어오면 더한다.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var used := {}
	for e in log.income + log.used:
		used[e["potion"]] = true
	var share := Rating.ratio(used.size(), log.learned.size())
	return {"score": Rating.slope(share, targets["variety_used"][1], targets["variety_used"][0]),
		"known": log.learned.size(), "used": used.size()}
