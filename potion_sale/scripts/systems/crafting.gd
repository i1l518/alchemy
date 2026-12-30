class_name Crafting
## 솥 제작 (물약 제조·품질 명세서 2~3장, 태그 축 명세서 3장). 재료의 태그 수치를 더해 모든 태그가 범위 안인 물약이 나온다.
## 레시피를 안 배웠어도 만들어진다. 품질 = (재료 + 손질) ÷ 2. 같은 재료는 한 번만 들어간다 (PotSession).

const OTHER_MAX := 2       ## 물약의 범위(ranges)에 안 적힌 태그는 -2 ~ +2 안이어야 한다
const NO_LIMIT := 99       ## 범위의 끝이 ±이 수치면 그쪽으로 제한 없음
const MIN_KINDS := 2
const MAX_KINDS := 4


static func cauldron() -> Dictionary:
	return DB.equipment[Game.equip["cauldron"]]


## 여러 개를 만들 때 함께 묶이는가: 재료와 손질한 도구가 모두 같다.
static func same_part(a: Dictionary, b: Dictionary) -> bool:
	return a["id"] == b["id"] and a["tool"] == b["tool"]


## 재료마다 하나씩. 여러 개를 만들어도 태그는 한 벌만 센다.
static func one_set(contents: Array) -> Array:
	var out: Array = []
	for item in contents:
		if not out.any(func(o): return same_part(o, item)):
			out.append(item)
	return out


static func tag_sum(contents: Array) -> Dictionary:
	var sum := {}
	for item in one_set(contents):
		var tags := PrepTags.of(item)
		for t in tags:
			sum[t] = sum.get(t, 0) + int(tags[t])
	return sum


## 태그 하나의 허용 범위 [최소, 최대]. 적히지 않은 태그는 -2 ~ +2.
static func range_of(potion_id: String, tag: String) -> Array:
	return DB.potions[potion_id]["ranges"].get(tag, [-OTHER_MAX, OTHER_MAX])


static func tag_ok(potion_id: String, tag: String, value: int) -> bool:
	var r := range_of(potion_id, tag)
	return value >= r[0] and value <= r[1]


static func matches(potion_id: String, sum: Dictionary) -> bool:
	var ranges: Dictionary = DB.potions[potion_id]["ranges"]
	if ranges.is_empty():
		return false
	for t in ranges:
		if not tag_ok(potion_id, t, sum.get(t, 0)):
			return false
	for t in sum:
		if not tag_ok(potion_id, t, sum[t]):
			return false
	return true


## 이 재료들로 만들어지는 물약 id. 없으면 "".
static func find_potion(contents: Array) -> String:
	var kinds := one_set(contents).size()
	if kinds < MIN_KINDS or kinds > MAX_KINDS:
		return ""
	var sum := tag_sum(contents)
	for id in DB.potions:
		if matches(id, sum):
			return id
	return ""


## 조건 글: "생명 3 이상 (치유), 나머지 -2 ~ 2".
static func condition_text(potion_id: String) -> String:
	var parts: Array = []
	var ranges: Dictionary = DB.potions[potion_id]["ranges"]
	for t in ranges:
		var r: Array = ranges[t]
		parts.append(TagAxis.range_text(t, r[0], r[1], NO_LIMIT))
	parts.append("나머지 -%d ~ %d" % [OTHER_MAX, OTHER_MAX])
	return ", ".join(parts)


## 결과를 계산한다. sets = 한꺼번에 만드는 개수. {"potion", "count", "quality", "material", "prep", "total"}
## 손질이 필요 없는 재료(prep -1)는 손질 평균에서 뺀다. 전부 그러면 prep은 -1이고 재료 점수만 쓴다.
static func evaluate(contents: Array, sets: int) -> Dictionary:
	var pid := find_potion(contents)
	if pid == "":
		return {"potion": "failed", "count": 1, "quality": Quality.VALUES[0], "material": 0, "prep": -1, "total": 0}
	var prepped := contents.filter(func(i): return i["prep"] >= 0)
	var material := _average(contents, "quality")
	var total := material
	var prep := -1.0
	if not prepped.is_empty():
		prep = _average(prepped, "prep")
		total = (material + prep) / 2.0
	var points := clampi(roundi(total), 1, 100)
	return {"potion": pid, "count": sets, "quality": Quality.snap(points), "material": roundi(material),
		"prep": roundi(prep), "total": points}


static func _average(list: Array, key: String) -> float:
	var sum := 0.0
	for i in list:
		sum += i[key]
	return sum / list.size()
