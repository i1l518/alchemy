extends RefCounted
## 3. 수입 성장: 3일 평균 수입이 새 최고를 못 넘긴 날이 얼마나 길었나 + 끝 7일이 첫 7일보다 얼마나 버나.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const SPAN := 3
const WEEK := 7


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var daily := daily_income(log)
	var best := 0.0
	var flat := 0
	var longest := 0
	for i in range(SPAN - 1, daily.size()):
		var part := daily.slice(maxi(0, i - SPAN + 1), i + 1)
		var mean := Rating.mean(part)
		flat += 1
		if mean > best * 1.02:
			best = mean
			flat = 0
		longest = maxi(longest, flat)
	var early := Rating.mean(daily.slice(0, WEEK))
	var late := Rating.mean(daily.slice(-WEEK))
	var grown: float = late / early if early > 0.0 else (targets["growth_ratio"][1] if late > 0.0 else 0.0)
	var score := (Rating.slope(longest, targets["growth_flat_days"][0], targets["growth_flat_days"][1])
		+ Rating.slope(grown, targets["growth_ratio"][1], targets["growth_ratio"][0])) / 2.0
	return {"score": score if best > 0.0 else 0.0, "flat_days": longest, "early": early, "late": late}


static func daily_income(log: PlayLog) -> Array:
	var out: Array = []
	out.resize(ceili(log.days()))
	out.fill(0.0)
	for e in log.income:
		out[mini(int(e["at"] / PlayLog.DAY), out.size() - 1)] += e["gold"]
	return out
