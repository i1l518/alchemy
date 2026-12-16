class_name PotionMath
## 품질에 따른 효과·가격 계산.


static func quality_factor(quality: int) -> float:
	return 0.5 + quality / 100.0


static func effect(item: Dictionary) -> float:
	return float(DB.potions[item["id"]]["effect"]) * quality_factor(item["quality"])


static func price(item: Dictionary) -> int:
	if item["id"] == "failed":
		return 1
	return maxi(1, roundi(float(DB.potions[item["id"]]["price"]) * quality_factor(item["quality"])))


static func has_tag(item: Dictionary, tag: String) -> bool:
	return item["kind"] == "potion" and DB.potions[item["id"]]["tags"].has(tag)
