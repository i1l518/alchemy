class_name PotionMath
## 품질에 따른 효과·가격 계산.


static func quality_factor(quality: int) -> float:
	return 0.5 + quality / 100.0


static func effect(item: Dictionary) -> float:
	return float(DB.potions[item["id"]]["effect"]) * quality_factor(item["quality"])


static func price(item: Dictionary) -> int:
	if item["id"] == "failed":
		return 1
	return maxi(1, roundi(float(DB.potions[item["id"]]["price"]) * quality_factor(item["quality"]) * MarketEvents.price_factor(item["id"])))


static func has_tag(item: Dictionary, tag: String) -> bool:
	return item["kind"] == "potion" and DB.potions[item["id"]]["tags"].has(tag)


static func has_any_tag(item: Dictionary, tags: Array) -> bool:
	for t in tags:
		if has_tag(item, t):
			return true
	return false


## 아는 레시피 중 이 태그를 가진 물약이 있나.
static func tag_known(tag: String) -> bool:
	for id in Game.known_recipes:
		if DB.potions[id]["tags"].has(tag):
			return true
	return false
