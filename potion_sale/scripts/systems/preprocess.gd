class_name Preprocess
## 전처리. 전처리 명세서.md (v0.6). 어떤 도구로든 손질할 수 있고, 도구마다 태그가 다르게 바뀐다 (PrepTags).
## 같은 재료 여러 개를 한 번에 넣는다. 결과 개수 = 넣은 개수 × 나오는 양 (버림), 1 이상일 때만 시작.
## 다른 단계를 섞으면 평균을 넘지 않는 단계로 맞춘 뒤, 손질 결과(CraftScore)를 재료 점수에 더한다.
## 건조대는 더하는 값이 등급마다 정해져 있다 (물약 제조·품질 명세서 4장).
## 칼·절구·냄비는 수동 조작 패널을 끝내면 완성. 건조대는 게임 시간이 지나면 완성.

const MAX_BATCH := 10
const TOOLS := ["knife", "mortar", "pot", "dryer"]
const TOOL_NAMES := {"knife": "칼", "mortar": "절구", "pot": "냄비", "dryer": "건조대"}


static func tool_data(tool: String) -> Dictionary:
	return DB.equipment[Game.equip[tool]]


static func output_count(tool: String, n: int) -> int:
	return int(floor(n * float(tool_data(tool)["yield"]) + 0.0001))


## 결과가 1개 이상 나오는 최소 투입 개수.
static func min_input(tool: String) -> int:
	for n in range(1, MAX_BATCH + 1):
		if output_count(tool, n) >= 1:
			return n
	return MAX_BATCH + 1


## 건조대에 더 널 수 있는 개수.
static func dryer_room() -> int:
	var used := 0
	for b in Game.drying:
		used += b["items"].size()
	return maxi(0, int(tool_data("dryer")["capacity"]) - used)   # 몰수로 등급이 내려가면 넘칠 수 있다


## 이 재료를 손질할 수 있나. 안 되면 이유. 도구는 가리지 않는다.
static func check(item: Dictionary) -> String:
	if item["kind"] != "ingredient":
		return "물약은 손질할 수 없다."
	if not DB.ingredients[item["id"]]["needs_prep"]:
		return "%s은(는) 손질하지 않고 바로 솥에 넣는다." % DB.ingredients[item["id"]]["name"]
	if item["processed"]:
		return "이미 손질한 재료다."
	return ""


## 넣을 수 있는 최대 개수 (서랍 속 같은 재료 수, 10개, 건조대 남은 자리).
static func max_input(item: Dictionary, tool: String) -> int:
	var n := mini(same_items(item).size(), MAX_BATCH)
	if tool == "dryer":
		n = mini(n, dryer_room())
	return n


## 서랍 속 같은 재료(손질 전) — 끌어온 것을 맨 앞에, 나머지는 품질 높은 순.
static func same_items(item: Dictionary) -> Array:
	var list: Array = Game.items.filter(func(i): return i["kind"] == "ingredient" and i["id"] == item["id"] and not i["processed"] and not is_same(i, item))
	list.sort_custom(func(a, b): return a["quality"] > b["quality"])
	if Game.items.any(func(i): return is_same(i, item)):
		list.push_front(item)
	return list


static func pick(item: Dictionary, n: int) -> Array:
	return same_items(item).slice(0, n)


static func result_quality(batch: Array) -> int:
	var sum := 0
	for i in batch:
		sum += i["quality"]
	return Quality.snap_down(float(sum) / batch.size())


## 손질을 마친 재료의 점수. change = 손질 결과 (-20 ~ +20).
static func finished_quality(batch: Array, change: int) -> int:
	return clampi(result_quality(batch) + change, 1, 100)


## 수동 조작을 끝냈을 때: 재료를 빼고 결과를 넣는다. change = 손질 결과 (CraftScore.change).
static func finish_manual(batch: Array, tool: String, change: int) -> void:
	var out := output_count(tool, batch.size())
	var q := finished_quality(batch, change)
	var id: String = batch[0]["id"]
	for i in batch:
		Game.remove_same(Game.items, i)
	for k in out:
		var it := Game.make_ingredient(id, q)
		it["quality"] = q   # 단계 숫자로 맞추지 않는다
		it["processed"] = true
		it["tool"] = tool
		Game.items.append(it)
	Game.notify("%s %d개 → %d개. 재료 %s" % [DB.ingredients[id]["name"], batch.size(), out, Quality.name_of(q)])
	AreaLevel.did("prep")
	Game.changed.emit()


## 건조대에 넌다. 기본 건조 시간(dry_minutes)어치를 말려야 완성.
## 햇빛은 작업실이 햇빛 칸에 있는 동안만 속도를 올린다 (집 배치 명세서 5장). 그래서 끝나는 시각 대신 남은 양을 둔다.
static func start_drying(batch: Array) -> void:
	var q := finished_quality(batch, int(tool_data("dryer")["quality_change"]))
	for i in batch:
		Game.remove_same(Game.items, i)
	var b := {"items": batch, "quality": q, "work_left": float(tool_data("dryer")["dry_minutes"])}
	Game.drying.append(b)
	Game.notify("건조대에 %d개 널었다. %s 뒤에 마른다." % [batch.size(), Clock.duration_text(minutes_left(b))])
	AreaLevel.did("prep")
	Game.changed.emit()


## 지금 배치에서 기본 건조 시간 minutes가 실제로 걸리는 분.
static func dry_time(minutes: float) -> int:
	return maxi(0, ceili(minutes / HouseLayout.dry_speed() - 0.001))


## 시간이 minutes만큼 흐를 때마다 불린다. 다 마른 묶음을 서랍에 넣는다.
## 건너뛴 시간(잠·탐험·영업) 동안은 배치를 못 바꾸므로 속도가 일정하다.
static func tick(minutes: int) -> void:
	var speed := HouseLayout.dry_speed()
	for b in Game.drying:
		b["work_left"] -= minutes * speed
	var done: Array = Game.drying.filter(func(b): return b["work_left"] <= 0.001)
	if done.is_empty():
		return
	for b in done:
		Game.drying.erase(b)
		for i in b["items"]:
			i["processed"] = true
			i["quality"] = b["quality"]
			i["tool"] = "dryer"
			Game.items.append(i)
		Game.notify("건조대의 %s %d개가 다 말랐다." % [DB.ingredients[b["items"][0]["id"]]["name"], b["items"].size()])
	Game.changed.emit()


## 지금 배치 그대로라면 남은 분. 배치를 바꾸면 바로 달라진다.
static func minutes_left(batch: Dictionary) -> int:
	return dry_time(batch["work_left"])
