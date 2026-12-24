class_name CraftGuide
extends RefCounted
## 물약 제조 진행 상태 (작업실의 솥). 레시피북에서 물약·개수를 고르고, 재료를 골라 확정하면 작업대로 옮긴다.
## 단계: 작업대 → 솥에 넣기 → 끓이기 → 완성. 다른 행동을 하면 cancel()로 재료를 서랍에 돌려준다.
## 재료는 손질이 끝난 것만 쓴다. 레시피 한 벌 = 재료 종류마다 1개.

signal updated

var potion_id := ""
var count := 0
var bench: Array = []      ## 작업대 위 재료
var _total := 0


func active() -> bool:
	return potion_id != ""


## 서랍 속 손질된 재료 중 이 id인 것.
static func usable(ingredient_id: String) -> Array:
	return Game.items.filter(func(it): return it["kind"] == "ingredient" and it["id"] == ingredient_id and it["processed"])


## 가진 재료로 만들 수 있는 최대 벌 수 (솥 용량 제한 포함).
static func max_count(pid: String) -> int:
	var n: int = Crafting.cauldron()["capacity"]
	for ing in DB.potions[pid]["recipe"]:
		n = mini(n, usable(ing).size())
	return n


## 확정: 고른 재료를 서랍에서 빼서 작업대에 올린다.
func start(pid: String, n: int, picked: Array) -> void:
	cancel()
	potion_id = pid
	count = n
	for it in picked:
		Game.remove_same(Game.items, it)
		bench.append(it)
	_total = bench.size()
	Game.changed.emit()
	updated.emit()


func put_in_cauldron(item: Dictionary) -> void:
	if not Game.remove_same(bench, item):
		return
	Game.cauldron.append(item)
	Game.changed.emit()
	updated.emit()


func ready_to_brew() -> bool:
	return active() and bench.is_empty()


func step_text() -> String:
	if not active():
		return ""
	var pname: String = DB.potions[potion_id]["name"]
	if not bench.is_empty():
		return "%s ×%d: 재료를 솥에 끌어다 놓기 (%d/%d)" % [pname, count, Game.cauldron.size(), _total]
	return "%s ×%d: 「끓이기」를 누르기" % [pname, count]


## 끓이기. 성공하면 결과, 실패하면 {"error"}.
func brew() -> Dictionary:
	if not ready_to_brew():
		return {"error": "아직 솥에 넣을 재료가 남았다."}
	var r := Crafting.brew(Game.cauldron)
	if r["error"] != "":
		return r
	Game.cauldron.clear()
	potion_id = ""
	count = 0
	_total = 0
	Game.changed.emit()
	updated.emit()
	return r


## 만들던 것 전부 취소: 작업대·솥 재료를 서랍으로.
func cancel() -> void:
	if not active() and Game.cauldron.is_empty():
		return
	Game.items.append_array(bench)
	Game.items.append_array(Game.cauldron)
	bench.clear()
	Game.cauldron.clear()
	potion_id = ""
	count = 0
	_total = 0
	Game.changed.emit()
	updated.emit()
