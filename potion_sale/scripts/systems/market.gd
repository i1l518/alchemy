class_name Market
## 시장: 장비와 레시피 구매. 장비는 바로 다음 등급만 살 수 있고, 사면 이전 등급을 대체한다.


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


## 지금 도구와 살 도구를 비교하는 글. 달라지는 것만 적는다.
static func compare_text(equip_id: String) -> String:
	var new: Dictionary = DB.equipment[equip_id]
	var old: Dictionary = DB.equipment[Game.equip[new["slot"]]]
	var lines := ["%s → %s" % [old["name"], new["name"]]]
	if old["count"] != new["count"]:
		lines.append("손질 %d번 → %d번" % [HouseLayout.manual_count(int(old["count"])), HouseLayout.manual_count(int(new["count"]))])
	if old["yield"] != new["yield"]:
		lines.append("나오는 양 ×%s → ×%s" % [str(old["yield"]), str(new["yield"])])
	if old["dry_minutes"] != new["dry_minutes"]:
		lines.append("건조 %s → %s" % [Clock.duration_text(int(old["dry_minutes"])), Clock.duration_text(int(new["dry_minutes"]))])
	if old["capacity"] != new["capacity"]:
		lines.append("한 번에 %d개 → %d개" % [old["capacity"], new["capacity"]])
	if old.get("ease", 0) != new.get("ease", 0):
		lines.append("실수 여유 +%d → +%d" % [old["ease"], new["ease"]])
	if old.get("quality_change", 0) != new.get("quality_change", 0):
		lines.append("재료 품질 %s → %s" % [CraftScore.change_text(int(old["quality_change"])), CraftScore.change_text(int(new["quality_change"]))])
	return "\n".join(lines)


## 살 수 있는 레시피: 값이 있고 아직 안 배운 물약.
static func recipes_for_sale() -> Array:
	return DB.potions.values().filter(func(p): return int(p["recipe_price"]) > 0 and not Game.known_recipes.has(p["id"]))


static func buy_recipe(potion_id: String) -> void:
	var p: Dictionary = DB.potions[potion_id]
	if int(p["recipe_price"]) <= 0 or Game.known_recipes.has(potion_id):
		return
	if Game.gold < p["recipe_price"]:
		Game.notify("돈이 모자란다.")
		return
	Game.gold -= int(p["recipe_price"])
	Game.learn_recipe(potion_id)
	Game.today["notes"].append("레시피 배움: %s" % p["name"])
	Game.notify("%s 레시피를 샀다. 레시피북에서 볼 수 있다." % p["name"])
