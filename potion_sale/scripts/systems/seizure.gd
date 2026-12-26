class_name Seizure
## 몰수 (빚·이자 명세서 3장). 못 낸 이자만큼 가장 비싼 도구부터 반값으로 가져간다.
## 뺏긴 도구는 한 등급 아래로 내려간다. 기본 도구는 안 가져간다. 그래도 모자라면 빚에 더한다.


## shortage를 채운다. 무슨 일이 있었는지 줄마다 돌려준다.
static func cover(shortage: int) -> Array:
	var lines: Array = []
	while shortage > 0:
		var e := priciest()
		if e.is_empty():
			Game.debt += shortage
			lines.append("뺏을 도구가 없어 빚이 %d gold 늘었다. 남은 빚 %d" % [shortage, Game.debt])
			break
		var worth := int(e["price"] * float(DebtSystem.rule()["seize_rate"]))
		var back := maxi(0, worth - shortage)
		var lower := _lower_tier(e)
		Game.equip[e["slot"]] = lower["id"]
		Game.gold += back
		shortage = maxi(0, shortage - worth)
		var line := "%s 몰수 (%d gold로 침) → %s" % [e["name"], worth, lower["name"]]
		if back > 0:
			line += ", %d gold 돌려받음" % back
		lines.append(line)
	return lines


## 지금 쓰는 도구 중 가장 비싼 것. 기본 도구뿐이면 {}.
static func priciest() -> Dictionary:
	var best := {}
	for id in Game.equip.values():
		var e: Dictionary = DB.equipment[id]
		if int(e["price"]) > 0 and (best.is_empty() or e["price"] > best["price"]):
			best = e
	return best


static func _lower_tier(e: Dictionary) -> Dictionary:
	for other in DB.equipment.values():
		if other["slot"] == e["slot"] and int(other["tier"]) == int(e["tier"]) - 1:
			return other
	return e
