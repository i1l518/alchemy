extends RefCounted
## 7. 균형: 한 판 안에서의 쏠림(물약, 도구). 여러 판을 견주는 것은 group_balance.gd.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var by_potion := log.income_by_potion()
	var golds := by_potion.values()
	golds.sort()
	var sum := 0.0
	for g in golds:
		sum += g
	var parts := {"top_potion": Rating.SKIP, "best_to_median": Rating.SKIP, "rare": Rating.SKIP, "tool": Rating.SKIP}
	var out := {"parts": parts}
	if sum > 0.0:
		out["top_share"] = golds[-1] / sum
		parts["top_potion"] = Rating.slope(out["top_share"], targets["top_potion_share"][0], targets["top_potion_share"][1])
		out["best_to_median"] = golds[-1] / maxf(1.0, (golds[golds.size() / 2] + golds[(golds.size() - 1) / 2]) / 2.0)
		parts["best_to_median"] = Rating.slope(out["best_to_median"], targets["best_to_median"][0], targets["best_to_median"][1])
		var bottles := {}
		for e in log.income + log.used:
			bottles[e["potion"]] = bottles.get(e["potion"], 0) + 1
		var few := (log.income.size() + log.used.size()) * float(targets["rare_share"])
		var rare := log.learned.filter(func(l): return bottles.get(l["potion"], 0) < few).size()
		out["rare_ratio"] = Rating.ratio(rare, log.learned.size())
		parts["rare"] = Rating.slope(out["rare_ratio"], targets["rare_ratio"][0], targets["rare_ratio"][1])
	var tools := {}
	for p in log.preps:
		tools[p["tool"]] = tools.get(p["tool"], 0) + 1
	if not tools.is_empty():
		out["tool_share"] = tools.values().max() / float(log.preps.size())
		parts["tool"] = Rating.slope(out["tool_share"], targets["tool_share"][0], targets["tool_share"][1])
	out["score"] = Rating.mean(parts.values())
	return out
