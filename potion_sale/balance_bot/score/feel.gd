extends RefCounted
## 2. 업그레이드 체감: 산 뒤 3일 안에 실제로 써서 15% 이상 좋아진 구매의 비율.
## 수입은 날마다 들쭉날쭉해서, 산 물건 때문에 좋아진 것만 본다. 산 게 없으면 채점하지 않는다.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const WINDOW := 3 * 1440
const MAX_DULL_ROW := 2      ## 안 느껴지는 구매가 이보다 많이 이어지면 감점
const DULL_ROW_FACTOR := 0.7


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var results: Array = []
	for b in log.bought:
		if b["at"] + PlayLog.DAY <= log.end["minutes"]:   # 끝나기 직전에 산 것은 알 수 없다
			results.append({"id": b["id"], "felt": _felt(log, b, float(targets["feel_gain"]))})
	if results.is_empty():
		return {"score": Rating.SKIP, "results": []}
	var felt := results.filter(func(r): return r["felt"]).size() / float(results.size())
	var score := Rating.slope(felt, targets["feel_ratio"][1], targets["feel_ratio"][0])
	if _longest_dull(results) > MAX_DULL_ROW:
		score *= DULL_ROW_FACTOR
	return {"score": score, "felt": felt, "results": results}


static func _longest_dull(results: Array) -> int:
	var longest := 0
	var row := 0
	for r in results:
		row = 0 if r["felt"] else row + 1
		longest = maxi(longest, row)
	return longest


static func _felt(log: PlayLog, b: Dictionary, gain: float) -> bool:
	var from: int = b["at"]
	var to := from + WINDOW
	if b["kind"] == "recipe":
		var after := PlayLog.between(log.income, from, to)
		var mine := after.filter(func(e): return e["potion"] == b["id"])
		return not mine.is_empty() and PlayLog.total(mine, "gold") >= PlayLog.total(after, "gold") * gain
	var new: Dictionary = DB.equipment[b["id"]]
	var old := _tier_below(new)
	if b["slot"] == "cauldron":
		return PlayLog.between(log.brews, from, to).any(func(e): return e["count"] > old["capacity"])
	var uses := PlayLog.between(log.preps, from, to).filter(func(p): return p["tool"] == b["slot"])
	if uses.is_empty():
		return false
	if b["slot"] == "dryer":
		return uses.any(func(p): return p["in"] > old["capacity"]) or new["dry_minutes"] <= old["dry_minutes"] * (1.0 - gain)
	return new["count"] / new["yield"] <= old["count"] / old["yield"] * (1.0 - gain)


static func _tier_below(e: Dictionary) -> Dictionary:
	for other in DB.equipment.values():
		if other["slot"] == e["slot"] and other["tier"] == e["tier"] - 1:
			return other
	return e
