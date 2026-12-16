class_name CustomRequests
## 커스텀 의뢰: 표 순서대로 하나씩 이어진다 (명세서 7-2-1). 첫 의뢰는 FIRST_DAY 이후 첫 판매 칸에 오고,
## 앞 의뢰를 완료해야 다음 의뢰가 온다. 기한은 없다 (명세서 7-5).
## 보상 레시피가 다음 의뢰의 정답이 된다.
## 정답 = require 태그를 모두 갖고 exclude 태그가 없는 물약. 보상 gold는 품질 배율을 받는다.

const FIRST_DAY := 2
const WRONG_FAME := -2.0
const REWARD_ITEM_QUALITY := 50


static func _seen(id: String) -> bool:
	if Game.done_requests.has(id):
		return true
	for r in Game.active_requests:
		if r["id"] == id:
			return true
	return false


static func due_request() -> String:
	if Clock.day < FIRST_DAY or not Game.active_requests.is_empty():
		return ""
	for r in DB.custom_requests.values():
		if not _seen(r["id"]):
			return r["id"]
	return ""


static func accept(id: String) -> void:
	Game.active_requests.append({"id": id})
	Game.notify("의뢰서를 받았다. 오른쪽 서랍에 넣어 두었다.")
	Game.changed.emit()


static func matches(item: Dictionary, id: String) -> bool:
	if item["kind"] != "potion":
		return false
	var r: Dictionary = DB.custom_requests[id]
	for t in r["require"]:
		if not PotionMath.has_tag(item, t):
			return false
	for t in r["exclude"]:
		if PotionMath.has_tag(item, t):
			return false
	return true


static func deliver(item: Dictionary, id: String) -> void:
	if not matches(item, id):
		Game.remove_item(item)
		Game.add_fame(WRONG_FAME)
		Game.notify("의뢰인이 실망했다... (명성 -2)")
		return
	var r: Dictionary = DB.custom_requests[id]
	Game.remove_item(item)
	var gold := roundi(r["gold"] * PotionMath.quality_factor(item["quality"]))
	Game.add_gold(gold)
	Game.add_fame(r["fame"])
	for pair in r["items"]:
		for i in pair[1]:
			Game.add_item(Game.make_ingredient(pair[0], REWARD_ITEM_QUALITY))
		Game.log_gathered(pair[0], pair[1])
	var learned: Array = []
	for pid in r.get("recipes", []):
		if Game.learn_recipe(pid):
			learned.append(DB.potions[pid]["name"])
	if r["equipment"] != "":
		var e: Dictionary = DB.equipment[r["equipment"]]
		if e["tier"] > DB.equipment[Game.equip[e["slot"]]]["tier"]:
			Game.equip[e["slot"]] = r["equipment"]
	_close(id)
	Game.notify("의뢰 완료! +%d gold, 명성 +%d" % [gold, r["fame"]])
	if not learned.is_empty():
		Game.notify("레시피를 배웠다: %s" % ", ".join(learned))
		Game.today["notes"].append("레시피 배움: %s" % ", ".join(learned))


static func _close(id: String) -> void:
	for i in range(Game.active_requests.size() - 1, -1, -1):
		if Game.active_requests[i]["id"] == id:
			Game.active_requests.remove_at(i)
	Game.done_requests.append(id)
	Game.changed.emit()
