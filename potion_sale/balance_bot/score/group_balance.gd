extends RefCounted
## 7. 균형 중 여러 판을 견주는 것: 성향끼리, 돈 쓰는 방식끼리, 이자를 못 낸 비율.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")


static func rate(logs: Array, targets: Dictionary) -> Dictionary:
	var styles := _means(logs, "style", func(l: PlayLog): return PlayLog.total(l.income, "gold"))
	var spending := _means(logs, "spending", func(l: PlayLog): return l.worth_gained())
	var seized := {}
	for skill in ["novice", "average", "expert"]:
		seized[skill] = _short_share(logs.filter(func(l): return l.who["skill"]["id"] == skill))
	var pair := [spending.get("upgrade", 0.0), spending.get("debt", 0.0)]
	var good: float = targets["group_gap"][0]
	var bad: float = targets["group_gap"][1]
	var parts := {
		"styles": Rating.slope(_gap(styles.values()), good, bad),
		"spending": Rating.slope(_gap(pair), good, bad),
		"average_seized": Rating.slope(seized["average"], targets["average_seized"][0], targets["average_seized"][1]),
		"novice_seized": Rating.band(seized["novice"], targets["novice_seized"]),
	}
	return {"parts": parts, "score": Rating.mean(parts.values()), "styles": styles, "spending": spending, "seized": seized}


## {유형 id: 평균}.
static func _means(logs: Array, key: String, measure: Callable) -> Dictionary:
	var lists := {}
	for l in logs:
		var id: String = l.who[key]["id"]
		if not lists.has(id):
			lists[id] = []
		lists[id].append(float(measure.call(l)))
	var out := {}
	for id in lists:
		var sum := 0.0
		for v in lists[id]:
			sum += v
		out[id] = sum / lists[id].size()
	return out


## 가장 좋은 것과 나쁜 것의 차이 비율 (0~1). 값이 음수여도 1을 넘지 않는다.
static func _gap(values: Array) -> float:
	var high: float = values.max()
	var low: float = values.min()
	var size := maxf(absf(high), absf(low))
	return clampf((high - low) / size, 0.0, 1.0) if size > 0.0 else 0.0


static func _short_share(logs: Array) -> float:
	var weeks := 0
	var short := 0
	for l in logs:
		weeks += l.interest.size()
		short += l.interest.filter(func(e): return e["short"] > 0).size()
	return short / float(weeks) if weeks > 0 else 0.0
