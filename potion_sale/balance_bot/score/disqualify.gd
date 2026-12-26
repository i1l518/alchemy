extends RefCounted
## 탈락 조건 (밸런스 봇 명세서 4장). 이유를 돌려준다. 비어 있으면 통과.

const Mixes := preload("res://balance_bot/player/mixes.gd")
const BETTER_HIGH := ["capacity", "yield", "ease", "score"]
const BETTER_LOW := ["count", "dry_minutes"]
const STUCK_DAYS := 3
const SHORT_LIMIT := 0.5


static func reasons(logs: Array, group: Dictionary, mixes: Mixes) -> Array:
	var out: Array = []
	for id in mixes.impossible():
		out.append("%s을(를) 만들 수 있는 조합이 없다" % DB.potions[id]["name"])
	out.append_array(_overlaps())
	out.append_array(_useless_tools())
	if group["seized"]["average"] >= SHORT_LIMIT:
		out.append("보통 봇이 이자를 %d%% 못 낸다" % roundi(group["seized"]["average"] * 100))
	var stuck := logs.filter(func(l): return l.stuck_days >= STUCK_DAYS).size()
	if stuck > 0:
		out.append("%d판에서 %d일 넘게 재료도 물약도 수입도 없었다" % [stuck, STUCK_DAYS])
	return out


static func _overlaps() -> Array:
	var out: Array = []
	var list := DB.potions.values().filter(func(p): return not p["ranges"].is_empty())
	for i in list.size():
		for j in range(i + 1, list.size()):
			var tags: Array = list[i]["ranges"].keys() + list[j]["ranges"].keys()
			if tags.all(func(t): return _ranges_meet(Crafting.range_of(list[i]["id"], t), Crafting.range_of(list[j]["id"], t))):
				out.append("%s과(와) %s의 범위가 겹친다" % [list[i]["name"], list[j]["name"]])
	return out


static func _ranges_meet(a: Array, b: Array) -> bool:
	return maxi(a[0], b[0]) <= mini(a[1], b[1])


static func _useless_tools() -> Array:
	var out: Array = []
	for new in DB.equipment.values():
		for old in DB.equipment.values():
			if old["slot"] == new["slot"] and old["tier"] == new["tier"] - 1:
				var better := BETTER_HIGH.any(func(k): return new.get(k, 0) > old.get(k, 0)) or BETTER_LOW.any(func(k): return new.get(k, 0) < old.get(k, 0))
				if not better:
					out.append("%s은(는) 앞 등급보다 좋아진 게 없다" % new["name"])
	return out
