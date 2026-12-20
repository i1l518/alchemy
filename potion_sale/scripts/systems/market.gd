class_name Market
## 시장: 장비 구매. 바로 다음 등급만 살 수 있고, 사면 이전 등급을 대체한다.


static func can_buy(equip_id: String) -> bool:
	var e: Dictionary = DB.equipment[equip_id]
	var current: Dictionary = DB.equipment[Game.equip[e["slot"]]]
	return e["price"] > 0 and e["tier"] == current["tier"] + 1


static func buy(equip_id: String) -> void:
	var e: Dictionary = DB.equipment[equip_id]
	if not can_buy(equip_id):
		return
	if Game.gold < e["price"]:
		Game.notify("돈이 모자란다.")
		return
	Game.gold -= e["price"]
	Game.equip[e["slot"]] = equip_id
	Game.notify("%s을(를) 샀다." % e["name"])
	Game.changed.emit()


## 칸마다 살 수 있는 다음 등급 (없으면 빠짐).
static func next_items() -> Array:
	var out: Array = []
	for e in DB.equipment.values():
		if can_buy(e["id"]):
			out.append(e)
	return out
