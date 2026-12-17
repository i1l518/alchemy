class_name Crafting
## 솥 제작. 재료 종류 조합으로 아는 레시피를 찾고 (모르는 조합은 실패한 물약), 같은 조합을 여러 벌 넣으면 솥 용량만큼 한 번에 만든다.
## 물약 품질 = 재료 품질 평균 × 솥 배율 (+ 골렘 핵이면 +20), 최대 100


static func cauldron() -> Dictionary:
	return DB.equipment[Game.equip["cauldron"]]


## 솥에 넣은 재료 목록으로 결과를 미리 계산한다. {"potion": id, "count": n, "quality": q, "error": ""}
static func preview(contents: Array) -> Dictionary:
	if contents.is_empty():
		return {"error": "솥이 비어 있다."}
	var counts := {}
	var catalysts := 0
	var total_q := 0.0
	var n_q := 0
	var unprocessed := false
	for item in contents:
		if not item["processed"]:
			unprocessed = true
		if DB.ingredients[item["id"]].get("catalyst", false):
			catalysts += 1
			continue
		counts[item["id"]] = counts.get(item["id"], 0) + 1
		total_q += item["quality"]
		n_q += 1
	if unprocessed or counts.is_empty():
		return {"potion": "failed", "count": 1, "quality": 1, "error": ""}
	var recipe_id := _find_recipe(counts.keys())
	var sets: int = counts.values()[0]
	for c in counts.values():
		if c != sets:
			recipe_id = ""
	if recipe_id == "":
		return {"potion": "failed", "count": 1, "quality": 1, "error": ""}
	var cap: int = cauldron()["capacity"]
	if sets > cap:
		return {"error": "%s은(는) 한 번에 %d개까지만 만들 수 있다." % [cauldron()["name"], cap]}
	if catalysts > 1:
		return {"error": "골렘 핵은 한 번에 하나만 넣는다."}
	var q := total_q / n_q * float(cauldron()["multiplier"])
	if catalysts == 1:
		q += 20
	return {"potion": recipe_id, "count": sets, "quality": clampi(roundi(q), 1, 100), "error": ""}


static func brew(contents: Array) -> Dictionary:
	var r := preview(contents)
	if r["error"] != "":
		return r
	for i in r["count"]:
		Game.add_item(Game.make_potion(r["potion"], r["quality"]))
	return r


static func _find_recipe(ids: Array) -> String:
	for p in DB.potions.values():
		var rec: Array = p["recipe"]
		if rec.is_empty() or rec.size() != ids.size() or not Game.known_recipes.has(p["id"]):
			continue
		var ok := true
		for id in ids:
			if not rec.has(id):
				ok = false
		if ok:
			return p["id"]
	return ""
