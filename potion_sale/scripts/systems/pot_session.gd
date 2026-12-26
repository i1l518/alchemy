class_name PotSession
extends RefCounted
## 솥에 재료를 넣는 한 번의 제조. 완성하기 전에는 재료를 자유롭게 넣고 뺀다.
## goal = 레시피북에서 고른 물약 id, 직접 만들 때는 "". plan = 고른 제조 기록 (BrewLog), 없으면 {}.

signal changed

var goal := ""
var plan := {}
var count := 1        ## 한꺼번에 만드는 개수. 재료마다 이만큼 들어간다


func _init(potion_id := "", record := {}) -> void:
	goal = potion_id
	plan = record


## 솥 화면에 보여 줄 재료: 손질된 것만. 기록을 골랐으면 그 재료만, 목표만 있으면 그 물약의 태그가 + 나 - 로 있는 재료만.
func usable(show_all := false) -> Array:
	var list := Game.items.filter(func(i): return i["kind"] == "ingredient" and i["processed"])
	if goal == "" or show_all:
		return list
	if not plan.is_empty():
		return list.filter(func(i): return BrewLog.uses(plan, i))
	return list.filter(_touches_goal)


func _touches_goal(item: Dictionary) -> bool:
	var tags := PrepTags.of(item)
	return DB.potions[goal]["ranges"].keys().any(func(t): return tags.get(t, 0) != 0)


## 재료를 넣는다. 못 넣으면 이유.
func put(item: Dictionary) -> String:
	if item["kind"] != "ingredient":
		return "물약은 솥에 넣을 수 없다."
	if not item["processed"]:
		return "손질한 재료만 솥에 넣을 수 있다."
	for inside in Game.cauldron:
		if inside["id"] == item["id"]:   # 다르게 손질했어도 한 번만
			return "%s은(는) 이미 넣었다." % PrepTags.part_text(inside)
	if Crafting.one_set(Game.cauldron).size() >= Crafting.MAX_KINDS:
		return "재료는 %d가지까지만 넣는다." % Crafting.MAX_KINDS
	var take := _same(item).slice(0, count)
	if take.size() < count:
		return "%s이(가) %d개 필요하다." % [PrepTags.part_text(item), count]
	_move(take, Game.items, Game.cauldron)
	return ""


## 이 재료를 솥에서 모두 뺀다.
func take_out(item: Dictionary) -> void:
	_move(_alike(Game.cauldron, item), Game.cauldron, Game.items)


## 개수를 바꾼다. 이미 넣은 재료도 그 개수에 맞춘다. 못 바꾸면 이유.
func set_count(n: int) -> String:
	n = clampi(n, 1, int(Crafting.cauldron()["capacity"]))
	var kinds := Crafting.one_set(Game.cauldron)
	for item in kinds:
		var have := _alike(Game.cauldron, item).size() + _same(item).size()
		if have < n:
			return "%s이(가) %d개 필요하다." % [PrepTags.part_text(item), n]
	for item in kinds:
		var inside := _alike(Game.cauldron, item)
		_move(inside.slice(n), Game.cauldron, Game.items)
		_move(_same(item).slice(0, maxi(0, n - inside.size())), Game.items, Game.cauldron)
	count = n
	_emit()
	return ""


## 서랍 속 같은 것(재료와 도구가 같음). item이 있으면 맨 앞, 나머지는 재료와 손질이 좋은 순.
func _same(item: Dictionary) -> Array:
	var list := _alike(Game.items, item).filter(func(i): return not is_same(i, item))
	list.sort_custom(func(a, b): return a["quality"] + a["prep"] > b["quality"] + b["prep"])
	if Game.items.any(func(i): return is_same(i, item)):
		list.push_front(item)
	return list


static func _alike(list: Array, item: Dictionary) -> Array:
	return list.filter(func(i): return i["kind"] == "ingredient" and i["processed"] and Crafting.same_part(i, item))


func _move(list: Array, from: Array, to: Array) -> void:
	for it in list:
		if Game.remove_same(from, it):
			to.append(it)
	_emit()


## 지금 솥에 든 조합. 안 배운 물약은 이름을 알려 주지 않는다.
func combo_text() -> String:
	if not can_finish():
		return "재료를 %d가지 이상 넣는다" % Crafting.MIN_KINDS
	var pid := Crafting.find_potion(Game.cauldron)
	if pid == "" or not Game.known_recipes.has(pid):
		return "모르는 조합"
	return DB.potions[pid]["name"]


func can_finish() -> bool:
	return Crafting.one_set(Game.cauldron).size() >= Crafting.MIN_KINDS


## 완성: 물약을 서랍에 넣고, 배운 물약이면 기록하고, 결과를 돌려준다 (Crafting.evaluate 참고).
func finish() -> Dictionary:
	var r := Crafting.evaluate(Game.cauldron, count)
	BrewLog.add(r["potion"], Game.cauldron, r["quality"])
	Game.cauldron.clear()
	for i in r["count"]:
		Game.items.append(Game.make_potion(r["potion"], r["quality"]))
	_emit()
	return r


## 그만두기: 솥에 든 재료를 모두 돌려준다.
func cancel() -> void:
	if not Game.cauldron.is_empty():
		_move(Game.cauldron.duplicate(), Game.cauldron, Game.items)


func _emit() -> void:
	Game.changed.emit()
	changed.emit()
