extends RefCounted
## 7. 균형 중 여러 판을 견주는 것: 성향끼리, 돈 쓰는 방식끼리, 이자를 못 낸 비율, 시세 이벤트 때의 수입.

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
	var event_income := _event_income(logs)
	var parts := {
		"styles": Rating.slope(_gap(styles.values()), good, bad),
		"spending": Rating.slope(_gap(pair), good, bad),
		"average_seized": Rating.slope(seized["average"], targets["average_seized"][0], targets["average_seized"][1]),
		"novice_seized": Rating.band(seized["novice"], targets["novice_seized"]),
		"events": Rating.band(event_income, targets["event_income"]) if event_income >= 0.0 else Rating.SKIP,
	}
	return {"parts": parts, "score": Rating.mean(parts.values()), "styles": styles, "spending": spending, "seized": seized, "event_income": event_income}


## 이벤트 동안의 하루 수입 ÷ 바로 앞뒤 같은 날 수의 하루 수입. 잴 수 없으면 -1.
## 수입이 날로 늘어서 앞과 뒤를 함께 본다. 앞뒤가 다 있는 이벤트만 센다.
static func _event_income(logs: Array) -> float:
	var during := 0.0
	var around := 0.0
	for l in logs:
		var sales: Array = l.income.filter(func(e): return e["tag"] != "의뢰")
		for e in l.events:
			var span: float = e["length"] * PlayLog.DAY
			if e["at"] < span or e["at"] + span * 2.0 > l.end["minutes"]:
				continue
			during += PlayLog.total(PlayLog.between(sales, e["at"], e["at"] + span), "gold")
			around += PlayLog.total(PlayLog.between(sales, e["at"] - span, e["at"]), "gold") / 2.0
			around += PlayLog.total(PlayLog.between(sales, e["at"] + span, e["at"] + span * 2.0), "gold") / 2.0
	return during / around if around > 0.0 else -1.0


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
