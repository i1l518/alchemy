class_name Market
## 시장: 장비 구매 (칸 안 씀).


static func can_buy(equip_id: String) -> bool:
	var e: Dictionary = DB.equipment[equip_id]
	var current: Dictionary = DB.equipment[Game.equip[e["slot"]]]
	return e["price"] > 0 and e["tier"] > current["tier"]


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
