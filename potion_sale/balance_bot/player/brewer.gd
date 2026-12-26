extends RefCounted
## 손질과 제조. 모자란 물약 중 지금 재료로 만들 수 있고 시간에 비해 값이 좋은 것을 고른다.
## 손질 점수는 실제 게임의 감점표(CraftScore와 조작 패널의 감점)에 실수 확률을 넣어 낸다.

const Context := preload("res://balance_bot/player/context.gd")

var ctx: Context


func _init(context: Context) -> void:
	ctx = context


## 물약을 만든다. 만들 게 없으면 false.
func brew() -> bool:
	var plan := _best_plan()
	if plan.is_empty():
		return false
	for part in plan["mix"]:
		_prepare(part, plan["count"])
		if Game.ended:
			return true
	_cook(plan["potion"], plan["mix"], plan["count"])
	return true


## 건조대가 비었으면 남는 재료를 넌다.
func hang() -> bool:
	var room := Preprocess.dryer_room()
	if room <= 0:
		return false
	var best := ""
	for id in _dry_useful():
		if best == "" or Context.raw(id).size() > Context.raw(best).size():
			best = id
	if best == "":
		return false
	var first: Dictionary = Context.raw(best)[0]
	var n := Preprocess.max_input(first, "dryer")
	ctx.log.preps.append({"at": ctx.now(), "tool": "dryer", "ops": 0, "in": n, "out": n,
		"score": Quality.snap(int(Preprocess.tool_data("dryer")["score"]))})
	Preprocess.start_drying(Preprocess.pick(first, n))
	ctx.spend(ctx.minutes["choose"])
	return true


## 말려서 아는 물약에 쓸 수 있는, 지금 가진 재료.
func _dry_useful() -> Array:
	var out := {}
	for pid in Game.known_recipes:
		for group in ctx.mixes.by_potion[pid]:
			for mix in group["mixes"]:
				for part in mix:
					if part["tool"] == "dryer" and not out.has(part["id"]) and not Context.raw(part["id"]).is_empty():
						out[part["id"]] = true
	return out.keys()


# ---------------- 고르기 ----------------

func _best_plan() -> Dictionary:
	var short := ctx.shortage()
	var request := Context.open_request()
	var have := _counts()
	var best := {}
	for pid in Game.known_recipes:
		var need := _need(pid, short, request)
		if need <= 0:
			continue
		for group in ctx.mixes.by_potion[pid]:
			if not group["ids"].all(func(id): return have["any"].has(id)):
				continue
			for mix in group["mixes"]:
				var plan := _rate(pid, mix, need, have)
				if plan.is_empty():
					continue
				if not request.is_empty() and _fits_request(pid, request):
					plan["value"] *= 5.0
				if best.is_empty() or plan["value"] > best["value"]:
					best = plan
	return best


func _need(pid: String, short: Dictionary, request: Dictionary) -> int:
	var n := 0
	for t in DB.potions[pid]["tags"]:
		n = maxi(n, short.get(t, 0))
	if not request.is_empty() and _fits_request(pid, request):
		n = maxi(n, 1)
	return n


static func _fits_request(pid: String, request: Dictionary) -> bool:
	var tags: Array = DB.potions[pid]["tags"]
	return request["require"].all(func(t): return tags.has(t)) and not request["exclude"].any(func(t): return tags.has(t))


## 가진 재료 수: any = 있는 재료 id, parts = {"id|tool": {"ready": 손질된 수, "most": 손질하면 될 수 있는 수, "time": 손질 시간}}.
func _counts() -> Dictionary:
	var any := {}
	var raw := {}
	var parts := {}
	for i in Game.items:
		if i["kind"] != "ingredient":
			continue
		any[i["id"]] = true
		if i["processed"]:
			var key: String = i["id"] + "|" + i["tool"]
			if not parts.has(key):
				parts[key] = {"ready": 0, "most": 0, "time": 0.0}
			parts[key]["ready"] += 1
			parts[key]["most"] += 1
		else:
			raw[i["id"]] = raw.get(i["id"], 0) + 1
	for tool in ["knife", "mortar", "pot"]:
		var time: float = ctx.minutes["choose"] + _ops(tool) * float(ctx.minutes[tool]) * ctx.skill["speed"]
		for id in raw:
			var more := Preprocess.output_count(tool, mini(raw[id], Preprocess.MAX_BATCH))
			if more <= 0:
				continue
			var key: String = id + "|" + tool
			if not parts.has(key):
				parts[key] = {"ready": 0, "most": 0, "time": 0.0}
			parts[key]["most"] += more
			parts[key]["time"] = time
	return {"any": any, "parts": parts}


## 이 조합으로 몇 개를 만들 수 있고 분당 얼마의 값어치인가. 못 만들면 {}.
func _rate(pid: String, mix: Array, need: int, have: Dictionary) -> Dictionary:
	var parts: Dictionary = have["parts"]
	var count := need
	for part in mix:
		if not parts.has(part["key"]):
			return {}
		count = mini(count, parts[part["key"]]["most"])
	var time := 0.0
	for part in mix:
		var p: Dictionary = parts[part["key"]]
		if p["ready"] < count:
			time += p["time"]
	time += ceilf(count / float(Crafting.cauldron()["capacity"])) * ctx.minutes["brew_known"]
	return {"potion": pid, "mix": mix, "count": count, "value": count * float(DB.potions[pid]["price"]) * ctx.outlook_price(pid) / time}

# ---------------- 손질 ----------------

static func _ops(tool: String) -> int:
	return HouseLayout.manual_count(int(Preprocess.tool_data(tool)["count"]))


## count개가 되도록 손질한다. 이미 있으면 안 한다.
func _prepare(part: Dictionary, count: int) -> void:
	var tool: String = part["tool"]
	if tool == "" or tool == "dryer":
		return
	var missing := count - Context.ready_part(part["id"], tool).size()
	var raw := Context.raw(part["id"])
	if missing <= 0 or raw.is_empty():
		return
	var n := mini(raw.size(), Preprocess.MAX_BATCH)
	while n > 1 and Preprocess.output_count(tool, n - 1) >= missing:
		n -= 1
	if Preprocess.output_count(tool, n) < 1:
		return
	var ops := _ops(tool)
	var score := _play(tool, ops)
	ctx.spend(ctx.minutes["choose"] + ops * float(ctx.minutes[tool]) * ctx.skill["speed"])
	ctx.log.preps.append({"at": ctx.now(), "tool": tool, "ops": ops, "in": n, "out": Preprocess.output_count(tool, n), "score": score})
	Preprocess.finish_manual(Preprocess.pick(Context.raw(part["id"])[0], n), tool, score)


## 조작 한 판의 점수. 도구가 좋을수록 실수도 줄고 덜 깎인다.
func _play(tool: String, ops: int) -> int:
	var ease_level := int(Preprocess.tool_data(tool)["ease"])
	var base: float = {"mortar": CrankPanel.FAST_LOSS, "knife": ChopPanel.LINE_LOSS, "pot": BellowsPanel.HEAT_LOSS}[tool]
	var tries := ops * 2 if tool == "mortar" else ops   # 절구는 반 바퀴마다 본다
	var chance: float = ctx.skill["mistake"] / CraftScore.tolerance(ease_level)
	var lost := 0.0
	for i in tries:
		if randf() < chance:
			lost += CraftScore.loss(base, ease_level)
	return CraftScore.after(lost)


# ---------------- 솥 ----------------

func _cook(pid: String, mix: Array, wanted: int) -> void:
	var made := 0
	while made < wanted and not Game.ended:
		var n := mini(wanted - made, int(Crafting.cauldron()["capacity"]))
		for part in mix:
			n = mini(n, Context.ready_part(part["id"], part["tool"]).size())
		if n <= 0:
			break
		var is_new := BrewLog.records(pid).is_empty()
		var pot := PotSession.new(pid)
		pot.set_count(n)
		for part in mix:
			var err := pot.put(_best_unit(part))
			if err != "":
				push_error("봇이 솥에 못 넣음: " + err)
				pot.cancel()
				return
		var r := pot.finish()
		if r["potion"] != pid:
			push_error("봇이 %s 대신 %s을(를) 만들었다" % [pid, r["potion"]])
		made += n
		ctx.log.brews.append({"at": ctx.now(), "potion": r["potion"], "count": r["count"], "quality": r["quality"]})
		ctx.spend(ctx.minutes["brew_new"] if is_new else ctx.minutes["brew_known"])
	if made > 0:
		ctx.did("brew:" + pid)


static func _best_unit(part: Dictionary) -> Dictionary:
	var list := Context.ready_part(part["id"], part["tool"])
	list.sort_custom(func(a, b): return a["quality"] + a["prep"] > b["quality"] + b["prep"])
	return list[0]
