extends RefCounted
## 만들 수 있는 조합표. 재료 2~3가지(안 되는 물약만 4가지)와 도구를 모두 넣어 보고 물약마다 모아 둔다.
## 조합 = [{"id", "tool", "key": "id|tool"}, ...]. 재료 id 묶음별로 나눠 두어 가진 재료로 빨리 거른다.

var by_potion := {}   ## {물약 id: [{"ids": [재료 id], "mixes": [조합]}]}
var _dried := {}      ## {물약 id: 말려서 쓰는 재료 id들, 처음 나온 순서}
var _parts := {}      ## {재료 id: [{"id", "tool", "tags"}]}


func _init() -> void:
	for id in DB.potions:
		by_potion[id] = []
	for ing in DB.ingredients.values():
		var tools: Array = Preprocess.TOOLS if ing["needs_prep"] else [""]
		_parts[ing["id"]] = tools.map(func(t): return {"id": ing["id"], "tool": t, "tags": PrepTags.apply(ing["tags"], t)})
	_add_sets(2, [])
	_add_sets(3, [])
	var missing := impossible()
	if not missing.is_empty():
		_add_sets(4, missing)


## 어떤 조합으로도 안 나오는 물약.
func impossible() -> Array:
	return by_potion.keys().filter(func(id): return not DB.potions[id]["ranges"].is_empty() and by_potion[id].is_empty())


## only가 비어 있지 않으면 그 물약만 넣는다.
func _add_sets(size: int, only: Array) -> void:
	_pick(DB.ingredients.keys(), 0, size, [], only)


func _pick(ids: Array, from: int, left: int, chosen: Array, only: Array) -> void:
	if left == 0:
		_try_tools(chosen, only)
		return
	for i in range(from, ids.size() - left + 1):
		_pick(ids, i + 1, left - 1, chosen + [ids[i]], only)


func _try_tools(ids: Array, only: Array) -> void:
	var found := {}
	_combine(ids, 0, [], {}, found)
	for pid in found:
		if only.is_empty() or only.has(pid):
			by_potion[pid].append({"ids": ids, "mixes": found[pid]})


func _combine(ids: Array, at: int, mix: Array, sum: Dictionary, found: Dictionary) -> void:
	if at == ids.size():
		for pid in DB.potions:
			if Crafting.matches(pid, sum):
				if not found.has(pid):
					found[pid] = []
				found[pid].append(mix)
				return
		return
	for part in _parts[ids[at]]:
		var next := sum.duplicate()
		for t in part["tags"]:
			next[t] = next.get(t, 0) + part["tags"][t]
		_combine(ids, at + 1, mix + [{"id": part["id"], "tool": part["tool"], "key": part["id"] + "|" + part["tool"]}], next, found)


## 말려서 이 물약에 쓸 수 있는 재료. 한 번 세고 기억한다.
func dried(pid: String) -> Array:
	if not _dried.has(pid):
		var out := {}
		for group in by_potion[pid]:
			for mix in group["mixes"]:
				for part in mix:
					if part["tool"] == "dryer":
						out[part["id"]] = true
		_dried[pid] = out.keys()
	return _dried[pid]