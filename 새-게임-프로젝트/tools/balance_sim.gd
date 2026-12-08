extends SceneTree
## 밸런스 시뮬레이션: 봇이 프로토타입을 100판 플레이한다.
## 3주(프로토타입 끝) 시점 스냅샷을 남기고, 상환 기한(20주차 끝)까지 계속 플레이한다.

const RUNS := 100
## 비어 있지 않으면 직업마다 RUNS_PER_JOB판씩, 전직 메인 퀘스트에서 봇이 그 직업의 모험가를 돕는다.
## 비어 있으면 무작위로 한 명을 돕는다.
const JOB_PLAN := ["warrior", "mage", "healer"]
const RUNS_PER_JOB := 4
const STEP_MIN := 10.0
const PROTO_DAYS := 21
const LAST_DAY := 141          # 141일차 시작 = 20주차 끝
const TARGET_STOCK := 3        # 물약 종류별 목표 재고
const PREVIEW_RUNS := 30
const BUY_EQUIPMENT := true    # false면 장비 없이 (이전 결과와 비교용)

var g
var shop
var cur := {}
var name_to_want := {}
var dungeon_name_to_id := {}
var planned_day := -1
var target_job := ""
var noon_checked := -1


func _initialize() -> void:
	await process_frame
	g = root.get_node("Game")
	g.message_posted.connect(_on_msg)
	for c in DB.CUSTOMERS:
		name_to_want[c.name] = c.want
	for id in DB.DUNGEONS:
		dungeon_name_to_id[DB.DUNGEONS[id].name] = id

	_battle_table()

	var results := []
	var t0 := Time.get_ticks_msec()
	var plan: Array = []
	if JOB_PLAN.is_empty():
		for run in RUNS:
			plan.append("")
	else:
		for job in JOB_PLAN:
			for i in RUNS_PER_JOB:
				plan.append(job)
	for run in plan.size():
		seed(run * 7919 + 17)
		target_job = plan[run]
		var r := _play()
		r.target = target_job
		results.append(r)
		if not JOB_PLAN.is_empty():
			_print_run(run, r)
		elif run % 10 == 9:
			print("progress %d/%d (%ds)" % [run + 1, plan.size(), (Time.get_ticks_msec() - t0) / 1000])
	_report(results)
	quit()


# ---------------------------------------------------------------- 한 판

func _play() -> Dictionary:
	g.reset()
	if shop != null:
		root.remove_child(shop)
		shop.free()
	shop = load("res://scenes/shop.tscn").instantiate()
	root.add_child(shop)
	g.inventory_changed.disconnect(shop._refresh_shelf)   # 화면 갱신은 시뮬에 불필요
	planned_day = -1
	noon_checked = -1
	cur = {"job": "apprentice", "job_day": -1, "sold": 0, "lost": 0, "solved": 0, "collapses": 0, "brewed": 0,
		"runs": {}, "wins": {}, "lost_by": {}, "sold_by": {}, "potions_carried": 0, "bought": []}

	var step_s: float = STEP_MIN / 60.0 * g.GAME_HOUR_SECONDS
	var proto := {}
	var payoff_day := -1
	while g.day() <= LAST_DAY:
		_bot_tick()
		g.dt = step_s
		g._advance(step_s)
		shop._process(0.0)
		if proto.is_empty() and g.day() > PROTO_DAYS:
			proto = _snapshot()
		if payoff_day < 0 and g.debt <= 0:
			payoff_day = g.day()
		if g.ended == "bankrupt":
			break
		if g.ended == "prototype_end":
			g.ended = ""   # 기한까지 계속 플레이
	var out := _snapshot()
	out.proto = proto
	out.payoff_day = payoff_day
	out.bankrupt = g.ended == "bankrupt"
	return out


func _snapshot() -> Dictionary:
	cur.job = g.job
	var s := cur.duplicate(true)
	s.debt = g.debt
	s.gold = g.gold
	s.earned = g.total_earned
	s.rep = g.reputation
	return s


func _on_msg(text: String) -> void:
	if text.contains("기다리다 돌아갔다"):
		cur.lost += 1
		var want: String = name_to_want.get(text.split("이(가) ")[0], "?")
		cur.lost_by[want] = cur.lost_by.get(want, 0) + 1
	elif text.contains(" 판매 +"):
		cur.sold += 1
	elif text.contains("의뢰 해결"):
		cur.solved += 1
	elif text.contains("전직했다"):
		cur.job_day = g.day()
	elif text.contains("쓰러져"):
		cur.collapses += 1
	elif text.contains("에서 돌아왔다. 성공"):
		var id: String = dungeon_name_to_id[text.split("에서 돌아왔다")[0]]
		cur.wins[id] = cur.wins.get(id, 0) + 1


# ---------------------------------------------------------------- 봇

func _bot_tick() -> void:
	if g.is_away():
		return
	if _job_quest():
		return
	var h: int = g.hour()
	if h >= 22 or h < 4 or g.fatigue >= g.max_fatigue() - 10:
		_end_day()
		return
	if h < 8:
		if planned_day != g.day():
			planned_day = g.day()
			_craft()
			_maybe_dungeon()
		return
	if h >= 13 and noon_checked != g.day():
		noon_checked = g.day()
		_craft()
		if _potion_total() < 4:
			_maybe_dungeon()
			if g.is_away():
				return
	if not shop.is_open:
		shop.toggle_open()
	_serve()
	if fmod(g.minutes, 60.0) < STEP_MIN:
		_craft()


## 내기 중이면 목표 모험가의 물약을 만들어 건넨다: 장소 다녀오기 -> 손질 -> 제작 -> 건네기. 뭔가 했으면 true.
func _job_quest() -> bool:
	if not g.job_quest_active():
		return false
	var want := target_job
	if want == "":
		want = ["warrior", "mage", "healer"][g.day() % 3]
	var v: Dictionary = DB.JOB_QUEST.visitors.filter(func(w): return w.job == want)[0]
	var recipe: Array = DB.POTIONS[v.potion].recipe
	if _stock(v.potion) > 0:
		g.deliver_job_quest(want, v.potion)
		return true
	if recipe.all(func(mid): return _prepped(mid) > 0):
		g.empty_cauldron()
		for mid in recipe:
			g.put_in_cauldron(mid, true)
		g.brew()
		return true
	var have_raw := false
	for mid in recipe:
		if _prepped(mid) > 0:
			continue
		for m in g.materials:
			if m.id == mid and not m.prepped:
				g.prep(mid, false, DB.MATERIALS[mid].prep)
				return true
		for d in g.drying:
			if d.item.id == mid:
				have_raw = true
	if have_raw:
		return true   # 건조 중: 기다린다
	if shop.is_open:
		shop.toggle_open()
	g.unload_all()
	for p in _pick_pack("mist_forest"):
		g.load_potion(p.id)
	g.depart(v.spot)
	if not g.is_away() and g.fatigue > 0:
		g.sleep()   # 너무 피곤하면 자고 나서 간다 (시간이 모자라면 내기는 다음 기회로)
	return true


func _end_day() -> void:
	if shop.is_open:
		shop.toggle_open()
	_spend_points()
	_buy_equipment()
	if g.gold > 0 and g.debt > 0:
		g.repay(g.gold)
	g.sleep()


## 스킬 포인트: SKILL_PLAN 순서대로 가지를 5단계(첫 해금)까지 먼저 채우고, 다 채우면 같은 순서로 10단계까지
const SKILL_PLAN := {
	"gather": ["amount", "quality", "rare"],
	"alchemy": ["quality", "save", "prep"],
	"daily": ["price", "patience", "rest", "stamina"],
	"combat": ["hp", "atk", "potion", "endure"],
}


func _spend_points() -> void:
	for sid in SKILL_PLAN:
		while g.skills[sid].points > 0:
			var best := ""
			for cap in [5, DB.BRANCH_MAX]:
				for bid in SKILL_PLAN[sid]:
					if best == "" and g.skill_rank(sid, bid) < cap:
						best = bid
			if best == "" or not g.spend_skill_point(sid, best):
				break


## 살 수 있으면 솥 → 냄비 → 칼 → 건조대 순으로 산다. 산 날(일차)을 기록한다.
func _buy_equipment() -> void:
	if not BUY_EQUIPMENT:
		return
	var next: Dictionary = g.next_cauldron()
	if not next.is_empty() and g.gold >= next.price:
		g.buy_cauldron()
		cur.bought.append("%s@%d" % [next.name, g.day()])
	for tool in ["pot", "knife", "rack"]:
		if g.tool_grades[tool] == 0 and g.gold >= DB.TOOL_GRADES[1].price and g.cauldron_grade > 0:
			g.buy_tool(tool)
			cur.bought.append("좋은 %s@%d" % [DB.TOOLS[tool].name, g.day()])


func _serve() -> void:
	for i in shop.customers.size():
		var c = shop.customers[i]
		if c != null and g.best_potion_quality(c.want) >= g.min_quality(c):
			shop._on_sell({"id": c.want}, i)
			cur.sold_by[c.want] = cur.sold_by.get(c.want, 0) + 1
	if not shop.request.is_empty():
		for pid in DB.POTIONS:
			if _stock(pid) > 0 and DB.matches_request(pid, shop.request):
				shop._on_fulfill({"id": pid})
				break


func _stock(pid: String) -> int:
	var n := 0
	for p in g.potions:
		if p.id == pid:
			n += 1
	return n


func _potion_total() -> int:
	return g.potions.size()


func _prepped(id: String) -> int:
	var n := 0
	for m in g.materials:
		if m.id == id and m.prepped:
			n += 1
	return n


## 손질 안 된 재료를 전부 손질하고, 목표 재고보다 적은 물약부터 비싼 순으로 끓인다.
func _craft() -> void:
	var raw: Array = []
	for m in g.materials:
		if not m.prepped:
			raw.append(m.id)
	for id in raw:
		g.prep(id, false, DB.MATERIALS[id].prep)

	for i in 40:
		if g.fatigue + g.BREW_FATIGUE >= g.max_fatigue() - 12:
			return
		var best := ""
		for pid in g.known_recipes:
			if _stock(pid) >= TARGET_STOCK or not _can_brew(pid):
				continue
			if best == "" or _stock(pid) < _stock(best) or (_stock(pid) == _stock(best) and DB.POTIONS[pid].price > DB.POTIONS[best].price):
				best = pid
		if best == "":
			return
		for mid in DB.POTIONS[best].recipe:
			g.put_in_cauldron(mid, true)
		g.brew()
		cur.brewed += 1


func _can_brew(pid: String) -> bool:
	var need := {}
	for mid in DB.POTIONS[pid].recipe:
		need[mid] = need.get(mid, 0) + 1
	for mid in need:
		if _prepped(mid) < need[mid]:
			return false
	return true


const LOADOUT_PLAN := {
	"mist_forest": ["antidote", "healing"],
	"lava_cave": ["frost", "frost", "healing", "strength"],
	"lava_golem": ["frost", "frost", "frost", "strength"],
}


## 재료가 모자라면, 지금 가진 물약으로 짠 가방 기준 (성공률 × 재료 수)가 가장 큰 던전에 간다.
func _maybe_dungeon() -> void:
	var mats: int = g.materials.size() + g.drying.size()
	if mats >= 6 and _potion_total() >= 6:
		return
	var best_id := ""
	var best_val := 0.0
	var best_pack: Array = []
	for did in DB.DUNGEONS:
		var d: Dictionary = DB.DUNGEONS[did]
		if d.has("quest_job"):
			continue
		if g.fatigue + g.dungeon_fatigue(did) > g.max_fatigue():
			continue
		var pack := _pick_pack(did)
		var pv := Battle.preview(g.job, pack, did, g.phase(), PREVIEW_RUNS, g.battle_bonus())
		var val: float = pv.rate * pv.items * (0.15 + _useful_share(did)) + (pv.rate * 3.0 if did == "lava_golem" else 0.0)
		if pv.rate >= 0.6 and val > best_val:
			best_val = val
			best_id = did
			best_pack = pack
	if best_id == "":
		return
	g.unload_all()
	for p in best_pack:
		g.load_potion(p.id)
	cur.potions_carried += g.loadout.size()
	g.depart(best_id)
	if g.is_away():
		cur.runs[best_id] = cur.runs.get(best_id, 0) + 1


## 이 던전에서 나오는 재료 중, 지금 재고가 모자란 물약의 재료인 비율 (시간대 가중치 반영)
func _useful_share(did: String) -> float:
	var needed := {}
	for pid in g.known_recipes:
		if _stock(pid) >= TARGET_STOCK:
			continue
		for mid in DB.POTIONS[pid].recipe:
			var have := 0
			for m in g.materials:
				if m.id == mid:
					have += 1
			if have < 2:
				needed[mid] = true
	var total := 0.0
	var useful := 0.0
	for d in DB.DUNGEONS[did].drops:
		var w := Battle.drop_weight(d, g.phase())
		total += w
		if needed.has(d.id):
			useful += w
	for mid in DB.DUNGEONS[did].success_drops:
		if needed.has(mid):
			useful += total * 0.3
	return useful / maxf(total, 0.001)


func _pick_pack(did: String) -> Array:
	var pack: Array = []
	var used := {}
	for pid in LOADOUT_PLAN[did]:
		var best := {}
		for p in g.potions:
			if p.id == pid and not used.has(p.uid) and (best.is_empty() or p.quality > best.quality):
				best = p
		if not best.is_empty():
			used[best.uid] = true
			pack.append(best)
	return pack


# ---------------------------------------------------------------- 전투만 따로

func _battle_table() -> void:
	print("== 전투 성공률 (각 500회, 물약 품질 60)")
	var packs := {
		"물약 없음": [],
		"치유2": ["healing", "healing"],
		"냉기2+치유2": ["frost", "frost", "healing", "healing"],
		"냉기3+힘": ["frost", "frost", "frost", "strength"],
	}
	for job in ["warrior", "mage"]:
		for did in DB.DUNGEONS:
			var row := "%-4s %-6s" % [DB.JOBS[job].name, DB.DUNGEONS[did].name]
			for label in packs:
				var pack: Array = []
				var uid := 1
				for pid in packs[label]:
					pack.append({"uid": uid, "id": pid, "quality": 60})
					uid += 1
				var pv := Battle.preview(job, pack, did, "day", 500)
				row += " | %s %3d%%" % [label, roundi(pv.rate * 100)]
			print(row)


# ---------------------------------------------------------------- 보고

func _report(results: Array) -> void:
	for job in ["apprentice", "warrior", "mage", "healer", "all"]:
		var rs := results.filter(func(r): return job == "all" or r.job == job)
		if rs.is_empty():
			continue
		print("\n== %s (%d판)" % [job, rs.size()])
		var p := rs.map(func(r): return r.proto)
		var changed := rs.filter(func(r): return r.job_day > 0)
		if not changed.is_empty():
			_line("전직한 날(일차)", changed.map(func(r): return r.job_day))
		print("  3주 안에 전직: %d/%d" % [p.filter(func(r): return r.job != "apprentice").size(), rs.size()])
		_line("3주 끝 남은 빚", p.map(func(r): return r.debt))
		_line("3주 끝 번 돈", p.map(func(r): return r.earned))
		_line("3주 끝 명성", p.map(func(r): return r.rep))
		_line("3주 판매 수", p.map(func(r): return r.sold))
		_line("3주 놓친 손님", p.map(func(r): return r.lost))
		_line("3주 의뢰 해결", p.map(func(r): return r.solved))
		_line("3주 쓰러짐", p.map(func(r): return r.collapses))
		var paid3 := p.filter(func(r): return r.debt <= 0).size()
		print("  3주 안에 빚 완납: %d/%d" % [paid3, rs.size()])
		var paid := rs.filter(func(r): return r.payoff_day > 0)
		print("  20주 안에 빚 완납: %d/%d, 파산 %d" % [paid.size(), rs.size(), rs.filter(func(r): return r.bankrupt).size()])
		if not paid.is_empty():
			_line("  완납한 날(일차)", paid.map(func(r): return r.payoff_day))
		_line("20주 끝 번 돈", rs.map(func(r): return r.earned))
		_line("20주 끝 가진 돈", rs.map(func(r): return r.gold))
		for item in ["구리 솥", "은 솥", "좋은 냄비", "좋은 칼", "좋은 건조대"]:
			var days: Array = []
			for r in rs:
				for b in r.bought:
					if b.begins_with(item + "@"):
						days.append(int(b.split("@")[1]))
			if not days.is_empty():
				_line("  %s 산 날(%d판)" % [item, days.size()], days)
		var runs := {}
		var wins := {}
		for r in rs:
			for d in r.runs:
				runs[d] = runs.get(d, 0) + r.runs[d]
			for d in r.wins:
				wins[d] = wins.get(d, 0) + r.wins[d]
		for d in DB.DUNGEONS:
			var n: int = runs.get(d, 0)
			print("  %s: 판당 %.1f회 출발, 성공률 %d%%" % [DB.DUNGEONS[d].name, float(n) / rs.size(), roundi(100.0 * wins.get(d, 0) / maxi(n, 1))])
		var lost := {}
		var sold := {}
		for r in rs:
			for w in r.lost_by:
				lost[w] = lost.get(w, 0) + r.lost_by[w]
			for w in r.sold_by:
				sold[w] = sold.get(w, 0) + r.sold_by[w]
		var parts: Array[String] = []
		for w in DB.POTIONS:
			if lost.has(w) or sold.has(w):
				parts.append("%s 판매%.0f/놓침%.0f" % [DB.POTIONS[w].name, float(sold.get(w, 0)) / rs.size(), float(lost.get(w, 0)) / rs.size()])
		print("  20주 물약별(판당): " + ", ".join(parts))


func _print_run(run: int, r: Dictionary) -> void:
	var p: Dictionary = r.proto
	var runs: Array[String] = []
	for d in DB.DUNGEONS:
		runs.append("%s %d/%d" % [DB.DUNGEONS[d].name, r.wins.get(d, 0), r.runs.get(d, 0)])
	print("#%2d 목표 %-7s → %-7s 전직 %s일차 | 3주: 빚 %d, 번 돈 %d, 명성 %d, 판매 %d/놓침 %d | 완납 %s일차 | 20주: 번 돈 %d, 가진 돈 %d | 던전(성공/출발) %s | 장비 %s" % [
		run + 1, DB.JOBS[r.target].name, DB.JOBS[r.job].name, r.job_day if r.job_day > 0 else "-",
		p.debt, p.earned, p.rep, p.sold, p.lost,
		r.payoff_day if r.payoff_day > 0 else "-", r.earned, r.gold, ", ".join(runs), ", ".join(r.bought)])


func _line(label: String, values: Array) -> void:
	var v := values.duplicate()
	v.sort()
	var total := 0.0
	for x in v:
		total += x
	print("  %s: 평균 %.0f, 중앙값 %s, 최소 %s, 최대 %s" % [label, total / v.size(), v[v.size() / 2], v[0], v[-1]])
