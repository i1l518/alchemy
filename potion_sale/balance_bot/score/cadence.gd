extends RefCounted
## 1. 업그레이드 주기: 다음 업그레이드 값만큼 돈을 버는 데 걸린 날짜.
## 실제로 샀는지는 보지 않는다. 번 돈(낸 이자는 뺌)으로 늘 가장 싼 것부터 산다고 치고 잰다.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var target: Array = targets["cadence_days"]
	var gaps := _gaps(log)
	var scores := gaps.filter(func(g): return g["reached"] or g["days"] > target[2]).map(func(g): return Rating.band(g["days"], target))
	return {"score": Rating.mean(scores), "gaps": gaps}


## [{"from", "days", "next": 이름, "price", "reached"}]. 마지막 것은 끝날 때까지 못 모은 구간 (reached = false).
static func _gaps(log: PlayLog) -> Array:
	var money: Array = log.income.map(func(e): return {"at": e["at"], "gold": e["gold"]})
	money.append_array(log.interest.map(func(e): return {"at": e["at"], "gold": -e["due"]}))
	money.sort_custom(func(a, b): return a["at"] < b["at"])
	var bought_ids := log.bought.map(func(b): return b["id"])
	var tiers := {}      # 산 셈 친 등급 {slot: tier}
	var recipes := []    # 산 셈 친 레시피
	var gaps: Array = []
	var purse := 0
	var last := 0.0
	for m in money:
		purse += m["gold"]   # 이자로 모자라면 그만큼 더 벌어야 한다
		var next := _cheapest(log, m["at"], tiers, recipes, bought_ids)
		while not next.is_empty() and purse >= next["price"]:
			purse -= next["price"]
			gaps.append({"from": last, "days": (m["at"] - last) / PlayLog.DAY, "next": next["name"], "price": next["price"], "reached": true})
			last = m["at"]
			if next["slot"] == "":
				recipes.append(next["id"])
			else:
				tiers[next["slot"]] = next["tier"]
			next = _cheapest(log, m["at"], tiers, recipes, bought_ids)
	var end: float = log.end["minutes"]
	var rest := _cheapest(log, end, tiers, recipes, bought_ids)
	if not rest.is_empty():
		gaps.append({"from": last, "days": (end - last) / PlayLog.DAY, "next": rest["name"], "price": rest["price"], "reached": false})
	return gaps


static func _cheapest(log: PlayLog, at: float, tiers: Dictionary, recipes: Array, bought_ids: Array) -> Dictionary:
	for g in log.gifts:
		if g["at"] <= at:
			tiers[g["slot"]] = maxi(tiers.get(g["slot"], 1), g["tier"])
	var best := {}
	for e in DB.equipment.values():
		if e["tier"] == tiers.get(e["slot"], 1) + 1 and (best.is_empty() or e["price"] < best["price"]):
			best = {"id": e["id"], "name": e["name"], "price": int(e["price"]), "slot": e["slot"], "tier": e["tier"]}
	var free := log.learned.filter(func(l): return l["at"] <= at and not bought_ids.has(l["potion"])).map(func(l): return l["potion"])
	for p in DB.potions.values():
		if int(p["recipe_price"]) > 0 and not free.has(p["id"]) and not recipes.has(p["id"]) and (best.is_empty() or p["recipe_price"] < best["price"]):
			best = {"id": p["id"], "name": p["name"] + " 레시피", "price": int(p["recipe_price"]), "slot": "", "tier": 0}
	return best
