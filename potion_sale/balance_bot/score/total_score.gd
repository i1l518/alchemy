extends RefCounted
## 항목 점수를 모아 총점을 낸다. 같은 유형의 여러 판은 먼저 평균 낸다.
## 총점 = 유형 평균 × 0.7 + 가장 낮은 유형 × 0.3. 채점 안 한 항목은 빼고 100점으로 환산.

const Rating := preload("res://balance_bot/score/curve.gd")
const GroupBalance := preload("res://balance_bot/score/group_balance.gd")
const ITEMS := {
	"cadence": preload("res://balance_bot/score/cadence.gd"),
	"feel": preload("res://balance_bot/score/feel.gd"),
	"growth": preload("res://balance_bot/score/growth.gd"),
	"chore": preload("res://balance_bot/score/chore.gd"),
	"ending": preload("res://balance_bot/score/ending.gd"),
	"variety": preload("res://balance_bot/score/variety.gd"),
	"balance": preload("res://balance_bot/score/balance.gd"),
	"boredom": preload("res://balance_bot/score/boredom.gd"),
}


## {"total", "items": {항목: 0~1 또는 SKIP}, "types": {이름: {"total", "items"}}, "runs": [{항목: 결과}], "group"}
static func rate(logs: Array, settings: Dictionary) -> Dictionary:
	var targets: Dictionary = settings["targets"]
	var weights: Dictionary = settings["weights"]
	var group := GroupBalance.rate(logs, targets)
	var runs: Array = []
	var by_type := {}
	for l in logs:
		var r := {}
		for item in ITEMS:
			r[item] = ITEMS[item].rate(l, targets)
		# 한 판의 쏠림과 여러 판의 견줌을 부분마다 같은 비중으로 합친다
		r["balance"]["score"] = Rating.mean(r["balance"]["parts"].values() + group["parts"].values())
		runs.append(r)
		if not by_type.has(l.name()):
			by_type[l.name()] = []
		by_type[l.name()].append(r)
	var types := {}
	for t in by_type:
		var items := {}
		for item in ITEMS:
			items[item] = Rating.mean(by_type[t].map(func(r): return r[item]["score"]))
		types[t] = {"items": items, "total": _weighted(items, weights)}
	var totals := types.values().map(func(t): return t["total"])
	var overall := {}
	for item in ITEMS:
		overall[item] = Rating.mean(types.values().map(func(t): return t["items"][item]))
	var share: Dictionary = settings["total"]
	return {"total": Rating.mean(totals) * share["average_share"] + totals.min() * share["worst_share"],
		"items": overall, "types": types, "runs": runs, "group": group}


static func _weighted(items: Dictionary, weights: Dictionary) -> float:
	var sum := 0.0
	var full := 0.0
	for item in items:
		if items[item] != Rating.SKIP:
			sum += items[item] * weights[item]
			full += weights[item]
	return 100.0 * sum / full if full > 0.0 else 0.0
