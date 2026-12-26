class_name BrewLog
## 제조 기록 (물약 제조·품질 명세서 2장 "제조 기록"). 레시피가 있는 물약을 만들면 재료와 도구를 적는다.
## 기록 = {"parts": [{"id", "tool"}], "quality": int}. 품질 높은 순, 같은 조합은 가장 높은 품질 하나만.


static func records(potion_id: String) -> Array:
	return Game.brew_log.get(potion_id, [])


## contents = 솥에 들었던 재료. 안 배운 물약과 실패한 물약은 적지 않는다.
static func add(potion_id: String, contents: Array, quality: int) -> void:
	if not Game.known_recipes.has(potion_id):
		return
	var parts := Crafting.one_set(contents).map(func(i): return {"id": i["id"], "tool": i["tool"]})
	parts.sort_custom(func(a, b): return [a["id"], a["tool"]] < [b["id"], b["tool"]])
	var list := records(potion_id).duplicate()
	for r in list:
		if r["parts"] == parts:
			if r["quality"] >= quality:
				return
			list.erase(r)
			break
	var at := 0
	while at < list.size() and list[at]["quality"] >= quality:
		at += 1
	list.insert(at, {"parts": parts, "quality": quality})
	Game.brew_log[potion_id] = list


## "우수: 붉은 약초(냄비) + 숲 꿀"
static func text(record: Dictionary) -> String:
	return "%s: %s" % [Quality.name_of(record["quality"]), parts_text(record)]


static func parts_text(record: Dictionary) -> String:
	return " + ".join(record["parts"].map(PrepTags.part_text))


## 이 기록에 쓴 재료인가 (손질한 도구까지 같아야 한다).
static func uses(record: Dictionary, item: Dictionary) -> bool:
	return record["parts"].any(func(p): return Crafting.same_part(p, item))


## 이 기록에서 tool로 손질하는 재료 id들.
static func ids_for_tool(record: Dictionary, tool: String) -> Array:
	return record["parts"].filter(func(p): return p["tool"] == tool).map(func(p): return p["id"])
