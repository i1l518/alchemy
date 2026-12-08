extends Node
## 전역 게임 상태 (Autoload: Game).
## 시계, 피로도, 빚, 인벤토리, 전처리, 솥, 레시피 책, 판매, 던전.

signal message_posted(text: String)
signal inventory_changed
signal stats_changed
signal expedition_changed
signal slept                       # 잠들면 가게가 문을 닫는다
signal job_quest_changed           # 전직 메인 퀘스트 단계가 바뀜
signal game_ended(kind: String)    # "bankrupt" 또는 "prototype_end"

## 게임 시간 1시간 = 실제 몇 초
const GAME_HOUR_SECONDS := 10.0
const START_HOUR := 8
const SLEEP_HOURS := 6
const MAX_FATIGUE := 100.0
const BREW_FATIGUE := 3.0
const SHOP_FATIGUE_PER_HOUR := 3.0
const START_DEBT := 500
## 이 주차가 끝날 때(또는 최종장이 시작될 때) 빚이 남아 있으면 파산
const DEBT_DEADLINE_WEEKS := 20
const WEEKLY_INTEREST := 0.02
const PROTOTYPE_WEEKS := 3

var minutes := 0.0          # 게임 시작부터 흐른 게임 시간(분). 0 = 1일차 00:00
var paused := false
var dt := 0.0               # 이번 프레임에 흐른 실제 초 (일시정지면 0). 화면들도 이 값을 쓴다.
var fatigue := 0.0
var debt := START_DEBT
var total_earned := 0
var ended := ""             # 끝났으면 game_ended의 kind

var materials: Array[Dictionary] = []   # {uid, id, quality, prepped}
var drying: Array[Dictionary] = []      # {item, left} left = 남은 실제 초
var cauldron: Array[Dictionary] = []    # 솥에 넣은 재료
var potions: Array[Dictionary] = []     # {uid, id, quality}
var known_recipes: Array[String] = []
var cauldron_grade := 0
var tool_grades := {"knife": 0, "pot": 0, "rack": 0}
var gold := 0
var reputation := 0.0   # 판매마다 품질의 1%씩 쌓인다
var solved_requests: Array[String] = []
var job := "apprentice"
var fresh_morning := false              # 자고 일어난 뒤 아직 탐험 안 감 (일상 "개운한 아침")
var skills := {}                        # 스킬 id -> {lv, xp, points, ranks: {가지 id: 단계}}
## 전직 메인 퀘스트 "세 모험가의 내기"
## stage: waiting (명성 대기) -> visiting (visits명 왔음) -> active (left초 안에 물약 건네기) -> done
var job_quest := {}
var loadout: Array[Dictionary] = []     # 던전에 들고 갈 물약
var expedition := {}                    # 탐험 중이면 {dungeon, left, result}
var last_log: Array[String] = []

var _next_uid := 1


func _ready() -> void:
	reset()


## 새 게임. 모든 상태를 처음으로 되돌린다.
func reset() -> void:
	minutes = START_HOUR * 60.0
	paused = false
	fatigue = 0.0
	debt = START_DEBT
	total_earned = 0
	ended = ""
	materials.clear()
	drying.clear()
	cauldron.clear()
	potions.clear()
	known_recipes.clear()
	cauldron_grade = 0
	tool_grades = {"knife": 0, "pot": 0, "rack": 0}
	gold = 0
	reputation = 0.0
	solved_requests.clear()
	job = "apprentice"
	fresh_morning = false
	skills = {}
	for sid in DB.SKILLS:
		var ranks := {}
		for bid in DB.SKILLS[sid].branches:
			ranks[bid] = 0
		skills[sid] = {"lv": 1, "xp": 0, "points": 0, "ranks": ranks}
	job_quest = {"stage": "waiting", "visits": 0, "left": 0.0, "retry_day": 0}
	loadout.clear()
	expedition = {}
	last_log.clear()
	for pid in DB.POTIONS:
		if pid != "failed" and not DB.POTIONS[pid].get("hidden", false):
			known_recipes.append(pid)
	_give_starting_stock()


## 스승의 공방에서 건진 시작 재료. 첫날 물약 몇 개를 만들어 팔 수 있는 정도.
func _give_starting_stock() -> void:
	var stock := {"red_herb": 4, "antidote_herb": 1, "honey": 2, "moon_moss": 1, "evening_primrose": 1}
	for id in stock:
		for i in stock[id]:
			add_material(id, randi_range(30, 80))


func post(text: String) -> void:
	message_posted.emit(text)


func _uid() -> int:
	_next_uid += 1
	return _next_uid


# ---------------------------------------------------------------- 재료

func add_material(id: String, quality: int, prepped := false) -> void:
	if DB.MATERIALS[id].prep == "":
		prepped = true
	materials.append({"uid": _uid(), "id": id, "quality": quality, "prepped": prepped})
	inventory_changed.emit()


## 같은 종류(id + 손질 여부) 중 품질이 가장 좋은 것을 꺼낸다. 없으면 빈 Dictionary.
func take_material(id: String, prepped: bool) -> Dictionary:
	var best := {}
	for m in materials:
		if m.id == id and m.prepped == prepped and (best.is_empty() or m.quality > best.quality):
			best = m
	if not best.is_empty():
		materials.erase(best)
	return best


## 화면 표시용: id + 손질 여부로 묶은 목록. {id, prepped, count, best}
func material_groups() -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for id in DB.MATERIALS:
		for prepped in [false, true]:
			var count := 0
			var best := 0
			for m in materials:
				if m.id == id and m.prepped == prepped:
					count += 1
					best = maxi(best, m.quality)
			if count > 0:
				groups.append({"id": id, "prepped": prepped, "count": count, "best": best})
	return groups


# ---------------------------------------------------------------- 전처리

func prep(id: String, prepped: bool, tool: String) -> void:
	var m: Dictionary = DB.MATERIALS[id]
	if prepped:
		post("%s은(는) 이미 손질되어 있다." % m.name)
		return
	if m.prep != tool:
		post("%s은(는) %s(으)로 손질할 수 없다. (%s 필요)" % [m.name, DB.TOOLS[tool].name, DB.TOOLS[m.prep].name])
		return

	# 연금 "한꺼번에": 같은 재료를 전부 함께 손질
	var count := 1
	if has_perk("alchemy.prep.5"):
		count = materials.filter(func(x: Dictionary) -> bool: return x.id == id and not x.prepped).size()
	for i in count:
		var item := take_material(id, false)
		item.quality = mini(100, item.quality + DB.TOOL_GRADES[tool_grades[tool]].bonus)
		if DB.TOOLS[tool].has("hours") and not has_perk("alchemy.prep.10"):
			drying.append({"item": item, "left": DB.TOOLS[tool].hours * GAME_HOUR_SECONDS * (1.0 - branch("alchemy", "prep"))})
		else:
			item.prepped = true
			materials.append(item)
	var many := " %d개" % count if count > 1 else ""
	if DB.TOOLS[tool].has("hours") and not has_perk("alchemy.prep.10"):
		post("%s%s을(를) 건조대에 널었다." % [m.name, many])
	else:
		post("%s%s %s 완료" % [m.name, many, m.verb])
	inventory_changed.emit()
	add_skill_xp("alchemy", count)


func _process(delta: float) -> void:
	dt = 0.0 if paused or ended != "" else delta
	if dt == 0.0:
		return
	_advance(dt)


## 실제 seconds초만큼 게임을 진행한다. (잠잘 때는 한 번에 6시간치)
func _advance(seconds: float) -> void:
	_process_drying(seconds)
	_process_expedition(seconds)
	_process_job_quest(seconds)
	_advance_clock(seconds / GAME_HOUR_SECONDS * 60.0)


func _process_drying(seconds: float) -> void:
	var done: Array[Dictionary] = []
	for d in drying:
		d.left -= seconds
		if d.left <= 0:
			done.append(d)
	for d in done:
		drying.erase(d)
		d.item.prepped = true
		materials.append(d.item)
		post("%s이(가) 다 말랐다." % DB.MATERIALS[d.item.id].name)
	if not done.is_empty():
		inventory_changed.emit()


# ---------------------------------------------------------------- 솥

func put_in_cauldron(id: String, prepped: bool) -> void:
	if cauldron.size() >= DB.CAULDRON_CAPACITY:
		post("솥이 가득 찼다. (최대 %d개)" % DB.CAULDRON_CAPACITY)
		return
	var item := take_material(id, prepped)
	if item.is_empty():
		return
	cauldron.append(item)
	inventory_changed.emit()


func empty_cauldron() -> void:
	materials.append_array(cauldron)
	cauldron.clear()
	inventory_changed.emit()


## 솥에 든 재료로 물약을 만든다. 손질 안 한 재료가 있거나 레시피가 없으면 실패한 물약.
func brew() -> void:
	if cauldron.is_empty():
		post("솥이 비어 있다.")
		return

	var ids: Array = []
	var total := 0
	var catalyst := 0
	var all_prepped := true
	for m in cauldron:
		total += m.quality
		all_prepped = all_prepped and m.prepped
		var bonus: int = DB.MATERIALS[m.id].get("catalyst", 0)
		if bonus > 0:
			catalyst += bonus
		else:
			ids.append(m.id)

	if fatigue >= max_fatigue():
		post("너무 피곤해서 솥을 저을 수 없다.")
		return
	var pid := DB.find_potion(ids) if all_prepped else "failed"
	# 연금 "조합 감각": 실패할 조합이면 끓이기 전에 멈춘다
	if pid == "failed" and has_perk("alchemy.quality.5"):
		post("이대로 끓이면 실패한다는 느낌이 든다. %s" % ("손질 안 한 재료가 있다." if not all_prepped else "레시피에 없는 조합이다."))
		return
	var pot: Dictionary = DB.CAULDRONS[cauldron_grade]
	var quality := clampi(roundi(float(total) / cauldron.size() * pot.mult) + catalyst, 0, 100)
	var count: int = pot.yield
	if pid == "failed":
		quality = 0
	else:
		quality = clampi(quality + roundi(branch("alchemy", "quality")), 0, 100)
		if has_perk("alchemy.quality.10"):
			quality = maxi(quality, DB.GOOD_QUALITY)   # 명장의 손
		if has_perk("alchemy.save.10"):
			count += 1   # 한 방울 더
	# 연금 "실패 회수": 실패하면 재료를 모두 돌려받고 물약은 안 나온다
	if pid == "failed" and has_perk("alchemy.save.5"):
		empty_cauldron()
		post("실패할 뻔했지만 재료를 건져냈다.")
		add_fatigue(work_fatigue(BREW_FATIGUE))
		return
	# 연금 "절약": 재료마다 확률로 안 줄어들고 돌아온다 (실패하면 없음)
	var saved: Array[String] = []
	if pid != "failed":
		for m in cauldron:
			if randf() < branch("alchemy", "save"):
				m.uid = _uid()
				materials.append(m)
				saved.append(DB.MATERIALS[m.id].name)
	cauldron.clear()

	for i in count:
		potions.append({"uid": _uid(), "id": pid, "quality": quality})

	var pname: String = DB.POTIONS[pid].name
	if pid == "failed":
		post("실패했다... %s이(가) 나왔다." % pname)
	elif not known_recipes.has(pid):
		known_recipes.append(pid)
		post("새 레시피 발견! %s %d개 완성 (품질 %d)" % [pname, count, quality])
	else:
		post("%s %d개 완성 (품질 %d)" % [pname, count, quality])
	if not saved.is_empty():
		post("재료를 아껴 썼다: %s" % ", ".join(saved))
	if pid != "failed":
		add_skill_xp("alchemy")
	inventory_changed.emit()
	add_fatigue(work_fatigue(BREW_FATIGUE))


# ---------------------------------------------------------------- 물약

## 화면 표시용: id로 묶은 목록. {id, count, best}
func potion_groups() -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for id in DB.POTIONS:
		var count := 0
		var best := 0
		for p in potions:
			if p.id == id:
				count += 1
				best = maxi(best, p.quality)
		if count > 0:
			groups.append({"id": id, "count": count, "best": best})
	return groups


## 판매가 = 기본가 × (0.5 + 품질/100)
## 판매가: 기본가 x (0.5 + 품질/100) x 일상 스킬 보너스
func potion_price(id: String, quality: int) -> int:
	return roundi(DB.POTIONS[id].price * (0.5 + quality / 100.0) * (1.0 + branch("daily", "price")))


## 같은 종류 중 품질이 가장 좋은 물약을 꺼낸다. 없으면 빈 Dictionary.
func take_potion(id: String) -> Dictionary:
	var best := {}
	for p in potions:
		if p.id == id and (best.is_empty() or p.quality > best.quality):
			best = p
	if not best.is_empty():
		potions.erase(best)
		inventory_changed.emit()
	return best


func best_potion_quality(id: String) -> int:
	var best := -1
	for p in potions:
		if p.id == id:
			best = maxi(best, p.quality)
	return best


# ---------------------------------------------------------------- 돈과 명성

func add_gold(amount: int) -> void:
	gold += amount
	if amount > 0:
		total_earned += amount
	stats_changed.emit()


func add_reputation(amount: float) -> void:
	reputation = clampf(reputation + amount, -100.0, 100.0)
	stats_changed.emit()


# ---------------------------------------------------------------- 판매

## 일반 손님에게 물약을 판다. 팔았으면 true.
func sell(customer: Dictionary, potion_id: String) -> bool:
	if potion_id != customer.want:
		post("%s: \"이건 제가 찾던 물약이 아니에요. %s 있나요?\"" % [customer.name, DB.POTIONS[customer.want].name])
		return false
	if best_potion_quality(potion_id) < min_quality(customer):
		post("%s: \"품질이 너무 낮네요. %d 이상은 돼야 해요.\"" % [customer.name, min_quality(customer)])
		return false

	var p := take_potion(potion_id)
	var price := potion_price(p.id, p.quality)
	if has_perk("daily.price.5") and randf() < 0.25:
		price += 1   # 팁
	add_gold(price)
	add_skill_xp("daily")
	add_reputation(p.quality * DB.REP_PER_QUALITY)
	post("%s에게 %s 판매 +%d gold" % [customer.name, DB.POTIONS[p.id].name, price])
	return true


## 손님이 사 주는 최소 품질 (일상 "말솜씨"면 20 낮다)
func min_quality(customer: Dictionary) -> int:
	return maxi(0, customer.min_q - (20 if has_perk("daily.price.10") else 0))


## 명성에 따른 손님 배율 (DB.TRAFFIC_*)
func customer_traffic() -> float:
	return clampf(DB.TRAFFIC_BASE + reputation * DB.TRAFFIC_PER_REP, DB.TRAFFIC_MIN, DB.TRAFFIC_MAX)


## 손님이 못 사고 돌아갔다 (물약이 없거나 안 팔았다).
## 명성은 이걸로 0 밑으로 떨어지지 않는다 (이미 0 미만이면 안 깎인다).
func customer_left(customer: Dictionary) -> void:
	var loss := clampf(reputation, 0.0, DB.REP_LOST_CUSTOMER)
	if has_perk("daily.patience.10"):
		loss = 0.0   # 입소문
	if loss <= 0.0:
		post("%s이(가) 기다리다 돌아갔다." % customer.name)
		return
	add_reputation(-loss)
	post("%s이(가) 기다리다 돌아갔다. (명성 -%s)" % [customer.name, snappedf(loss, 0.01)])


## 커스텀 의뢰에 물약을 건넨다. 해결했으면 true. 틀리면 명성 -2, 물약은 돌려받는다.
func fulfill(req: Dictionary, potion_id: String) -> bool:
	if not DB.matches_request(potion_id, req):
		add_reputation(-2)
		post("%s이(가) 실망했다. \"제 얘길 제대로 들으신 거 맞아요?\" (명성 -2)" % req.name)
		return false

	var p := take_potion(potion_id)
	var reward := roundi(req.gold * (0.5 + p.quality / 100.0))
	add_gold(reward)
	add_reputation(req.rep)
	for id in req.items:
		for i in req.items[id]:
			add_material(id, 60)
	var extra := ""
	if req.has("tool_upgrade"):
		tool_grades[req.tool_upgrade] = 1
		extra = ", 좋은 " + DB.TOOLS[req.tool_upgrade].name
	solved_requests.append(req.id)
	post("의뢰 해결! %s +%d gold, 명성 +%d%s" % [req.name, reward, req.rep, extra])
	return true


# ---------------------------------------------------------------- 던전

func is_away() -> bool:
	return not expedition.is_empty()


func set_job(id: String) -> void:
	job = id
	expedition_changed.emit()


## 전직 메인 퀘스트를 끝내면 한 번만 전직한다.
func change_job(id: String) -> void:
	if job != "apprentice":
		return
	set_job(id)
	post("전직했다! 이제 %s다. (HP %d, 공격 %d)" % [DB.JOBS[id].name, DB.JOBS[id].hp, DB.JOBS[id].atk])


## 지금 받을 수 있는 커스텀 의뢰 (아직 해결 안 한 것)
func available_requests() -> Array:
	return DB.CUSTOM_REQUESTS.filter(func(r: Dictionary) -> bool: return not solved_requests.has(r.id))


# ---------------------------------------------------------------- 스킬

func skill_level(sid: String) -> int:
	return skills[sid].lv


func skill_rank(sid: String, bid: String) -> int:
	return skills[sid].ranks[bid]


## 가지에 찍은 단계 x 단계당 효과 (key: "per" 또는 가지에 적힌 다른 값)
func branch(sid: String, bid: String, key := "per") -> float:
	return skills[sid].ranks[bid] * DB.SKILLS[sid].branches[bid][key]


## 해금 기능을 가졌나. perk: "스킬.가지.단계" (예: "combat.atk.10")
func has_perk(perk: String) -> bool:
	var parts := perk.split(".")
	return skills[parts[0]].ranks[parts[1]] >= int(parts[2])


func unlocked_perks() -> Array[String]:
	var out: Array[String] = []
	for sid in DB.SKILLS:
		for bid in DB.SKILLS[sid].branches:
			for pk in DB.SKILLS[sid].branches[bid].perks:
				if skills[sid].ranks[bid] >= pk.at:
					out.append(DB.perk_id(sid, bid, pk.at))
	return out


## 한 번 한 만큼 경험치를 준다 (times번). 레벨이 오르면 그 스킬 포인트 +1.
func add_skill_xp(sid: String, times := 1) -> void:
	var s: Dictionary = skills[sid]
	if s.lv >= DB.SKILL_MAX or times <= 0:
		return
	s.xp += DB.SKILLS[sid].xp * times
	while s.lv < DB.SKILL_MAX and s.xp >= DB.skill_xp_need(s.lv):
		s.xp -= DB.skill_xp_need(s.lv)
		s.lv += 1
		s.points += 1
		post("스킬 상승! %s Lv%d, 포인트 +1 (스킬 화면에서 찍기)" % [DB.SKILLS[sid].name, s.lv])
	if s.lv >= DB.SKILL_MAX:
		s.xp = 0
	stats_changed.emit()


## 포인트를 가지에 찍는다. 찍었으면 true.
func spend_skill_point(sid: String, bid: String) -> bool:
	var s: Dictionary = skills[sid]
	if s.points <= 0 or s.ranks[bid] >= DB.BRANCH_MAX:
		return false
	s.points -= 1
	s.ranks[bid] += 1
	var b: Dictionary = DB.SKILLS[sid].branches[bid]
	post("%s - %s %d단계 (%s)" % [DB.SKILLS[sid].name, b.name, s.ranks[bid], b.desc])
	for pk in b.perks:
		if pk.at == s.ranks[bid]:
			post("새 기능 해금! %s: %s" % [pk.name, pk.desc])
	stats_changed.emit()
	expedition_changed.emit()   # 전투 능력치가 바뀌면 지도 미리보기도
	return true


## 전투에 넘기는 스킬 보너스 (Battle.run의 bonus)
func battle_bonus() -> Dictionary:
	return {"hp": branch("combat", "hp"), "atk": branch("combat", "atk"),
		"potion": branch("combat", "potion"), "rare": branch("gather", "rare"), "perks": unlocked_perks()}


## 탐험에 걸리는 시간 (전투 "지름길" -25%, "주파" -50%)
func dungeon_hours(dungeon_id: String) -> float:
	var h: float = DB.DUNGEONS[dungeon_id].hours
	if has_perk("combat.endure.10"):
		return h * 0.5
	if has_perk("combat.endure.5"):
		return h * 0.75
	return h


## 가게 카운터 자리 수 (일상 "자리 하나 더")
func counter_seats() -> int:
	return 4 if has_perk("daily.patience.5") else 3


## 일(제작, 탐험, 영업)로 쌓이는 피로. 일상 "휴식"만큼 준다.
func work_fatigue(amount: float) -> float:
	return amount * (1.0 - branch("daily", "rest"))


## 탐험 피로: 일상 "휴식" + 전투 "강행군"
func dungeon_fatigue(dungeon_id: String) -> float:
	if fresh_morning and has_perk("daily.rest.10"):
		return 0.0   # 개운한 아침
	return work_fatigue(DB.DUNGEONS[dungeon_id].fatigue) * (1.0 - branch("combat", "endure"))


## 최대 피로도 (일상 "체력")
func max_fatigue() -> float:
	return MAX_FATIGUE + branch("daily", "stamina")


func sleep_hours() -> float:
	return SLEEP_HOURS - branch("daily", "rest", "sleep")


func customer_patience() -> float:
	return DB.CUSTOMER_PATIENCE_HOURS * GAME_HOUR_SECONDS * (1.0 + branch("daily", "patience"))


# ---------------------------------------------------------------- 전직 메인 퀘스트

## 다음 손님 대신 퀘스트 손님이 올 차례인가 (견습 + 명성 충족 + 재방문 날짜)
func job_quest_visit_due() -> bool:
	return job == "apprentice" and job_quest.stage in ["waiting", "visiting"] and reputation >= DB.JOB_QUEST_REP and day() >= job_quest.retry_day


## 가게에 손님이 올 때 대신 부른다. 전사, 마법사, 힐러 순서로 한 명씩, 셋째가 오면 내기가 시작된다.
func job_quest_visit() -> void:
	var v: Dictionary = DB.JOB_QUEST.visitors[job_quest.visits]
	job_quest.stage = "visiting"
	job_quest.visits += 1
	post("%s이(가) 들어왔다. \"%s\"" % [v.name, v.line])
	if job_quest.visits >= DB.JOB_QUEST.visitors.size():
		job_quest.stage = "active"
		job_quest.left = DB.JOB_QUEST.deadline_hours * GAME_HOUR_SECONDS
		post(DB.JOB_QUEST.bet)
		for w in DB.JOB_QUEST.visitors:
			post("%s: \"%s\"" % [w.name, w.ask])
			if not known_recipes.has(w.potion):
				known_recipes.append(w.potion)
		post("내기 시작! %d시간 안에 한 사람에게 물약을 건네자. 재료 장소가 지도에 나타났다." % DB.JOB_QUEST.deadline_hours)
		inventory_changed.emit()   # 레시피 책 갱신
	job_quest_changed.emit()


func job_quest_active() -> bool:
	return job_quest.stage == "active"


## 지도에 나오는 던전인가. 퀘스트 장소는 내기 중에만 열린다.
func dungeon_open(dungeon_id: String) -> bool:
	if DB.DUNGEONS[dungeon_id].has("quest_job"):
		return job_quest_active()
	return true


func _process_job_quest(seconds: float) -> void:
	if not job_quest_active():
		return
	job_quest.left -= seconds
	if job_quest.left > 0:
		return
	job_quest.stage = "waiting"
	job_quest.visits = 0
	job_quest.retry_day = day() + DB.JOB_QUEST.retry_days
	post("시간이 다 됐다. 셋은 물약 없이 사냥을 미루고 돌아갔다. 며칠 뒤 다시 오겠다고 한다.")
	job_quest_changed.emit()
	expedition_changed.emit()   # 지도에서 퀘스트 장소를 닫는다


## 내기 중인 모험가에게 물약을 건넨다. 부탁한 물약이면 그 사람이 이기고 그 직업으로 전직.
func deliver_job_quest(visitor_job: String, potion_id: String) -> bool:
	if not job_quest_active():
		return false
	var v: Dictionary = {}
	for w in DB.JOB_QUEST.visitors:
		if w.job == visitor_job:
			v = w
	if v.is_empty():
		return false
	if potion_id != v.potion:
		post("%s: \"이건 내가 부탁한 게 아니야. %s이 필요해.\"" % [v.name, DB.POTIONS[v.potion].name])
		return false
	take_potion(potion_id)
	job_quest.stage = "done"
	add_reputation(DB.JOB_QUEST.rep)
	post("%s이(가) %s을(를) 들고 떠났다... 그리고 %s을(를) 먼저 잡았다!" % [v.name, DB.POTIONS[v.potion].name, DB.JOB_QUEST.target])
	post("%s: \"%s\" (명성 +%d)" % [v.name, v.win, DB.JOB_QUEST.rep])
	change_job(v.job)
	job_quest_changed.emit()
	expedition_changed.emit()
	return true


func load_potion(id: String) -> void:
	if loadout.size() >= DB.MAX_LOADOUT:
		post("가방이 가득 찼다. (최대 %d개)" % DB.MAX_LOADOUT)
		return
	var p := take_potion(id)
	if p.is_empty():
		return
	loadout.append(p)
	expedition_changed.emit()


func unload_all() -> void:
	potions.append_array(loadout)
	loadout.clear()
	inventory_changed.emit()
	expedition_changed.emit()


## 주인공을 던전에 보낸다. 전투 결과는 지금 정해지고, 걸리는 시간이 지나면 돌아와 결과가 나온다.
func depart(dungeon_id: String) -> void:
	if is_away():
		post("주인공은 이미 탐험 중이다.")
		return
	var d: Dictionary = DB.DUNGEONS[dungeon_id]
	if not dungeon_open(dungeon_id):
		post("%s에는 지금 갈 이유가 없다." % d.name)
		return
	var cost := dungeon_fatigue(dungeon_id)
	if fatigue + cost > max_fatigue():
		post("너무 피곤하다. %s에 가려면 피로도가 %d 이하여야 한다." % [d.name, max_fatigue() - cost])
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := Battle.run(job, loadout, dungeon_id, rng, phase(), battle_bonus())
	add_fatigue(cost)
	fresh_morning = false
	var seconds: float = dungeon_hours(dungeon_id) * GAME_HOUR_SECONDS
	expedition = {"dungeon": dungeon_id, "left": seconds, "total": seconds, "result": result}
	post("%s(으)로 출발했다. (%s시간)" % [d.name, snappedf(dungeon_hours(dungeon_id), 0.1)])
	expedition_changed.emit()


func _process_expedition(seconds: float) -> void:
	if not is_away():
		return
	expedition.left -= seconds
	if expedition.left > 0:
		return

	var r: Dictionary = expedition.result
	var d: Dictionary = DB.DUNGEONS[expedition.dungeon]
	expedition = {}

	# 안 쓴 물약은 가방에 그대로 남는다.
	var kept: Array[Dictionary] = []
	for p in loadout:
		if not r.used.has(p.uid):
			kept.append(p)
	loadout = kept

	# 채집 스킬: 재료 품질, 하나 더 얻을 확률 (레어는 전투 중 뽑을 때 반영)
	var extra := 0
	for drop in r.drops:
		var q := mini(100, drop.quality + roundi(branch("gather", "quality")))
		if has_perk("gather.quality.10"):
			q = maxi(q, 60)   # 감별안
		var prepped: bool = has_perk("gather.quality.5") and DB.MATERIALS[drop.id].prep == "knife"   # 현장 손질
		add_material(drop.id, q, prepped)
		if randf() < branch("gather", "amount"):
			add_material(drop.id, q, prepped)
			extra += 1
	add_skill_xp("gather", r.drops.size() + extra)
	add_skill_xp("combat", r.cleared)
	if r.success:
		add_reputation(d.rep)
	last_log = r.log
	post("%s에서 돌아왔다. %s, 재료 %d개%s, 물약 %d개 사용" % [d.name, "성공" if r.success else "실패", r.drops.size() + extra, " (스킬로 +%d)" % extra if extra > 0 else "", r.used.size()])
	expedition_changed.emit()


# ---------------------------------------------------------------- 시간

func day() -> int:
	return int(minutes / 1440.0) + 1


func hour() -> int:
	return int(fmod(minutes, 1440.0) / 60.0)


## "day" 낮 08~18, "night" 밤 18~02, "dawn" 새벽 02~08
func phase() -> String:
	var h := hour()
	if h >= 8 and h < 18:
		return "day"
	if h >= 2 and h < 8:
		return "dawn"
	return "night"


const PHASE_NAMES := {"day": "낮", "night": "밤", "dawn": "새벽"}


func clock_text() -> String:
	var m := int(fmod(minutes, 60.0))
	return "%d일차 %02d:%02d %s" % [day(), hour(), m, PHASE_NAMES[phase()]]


func toggle_pause() -> void:
	paused = not paused
	post("일시정지" if paused else "다시 시작")


func _advance_clock(game_minutes: float) -> void:
	var before := day()
	minutes += game_minutes
	for d in range(before + 1, day() + 1):
		_on_new_day(d)


func _on_new_day(new_day: int) -> void:
	if ended != "":
		return
	if (new_day - 1) % 7 == 0:
		_charge_interest((new_day - 1) / 7)
	if debt > 0 and new_day > DEBT_DEADLINE_WEEKS * 7:
		post("상환 기한(%d주차)까지 빚을 다 갚지 못했다." % DEBT_DEADLINE_WEEKS)
		_end("bankrupt")
	if ended == "" and new_day > PROTOTYPE_WEEKS * 7:
		_end("prototype_end")


# ---------------------------------------------------------------- 피로도와 잠

func add_fatigue(amount: float) -> void:
	fatigue = clampf(fatigue + amount, 0.0, max_fatigue())
	stats_changed.emit()
	if fatigue >= max_fatigue() and not is_away() and not has_perk("daily.stamina.10"):
		post("피로를 이기지 못하고 그 자리에서 쓰러져 잠들었다...")
		sleep(true)


## 6시간 잔다. 쓰러져서 잔 거면 피로도가 절반만 풀린다.
func sleep(collapsed := false) -> void:
	if is_away():
		post("주인공이 던전에 가 있다.")
		return
	slept.emit()
	_advance(sleep_hours() * GAME_HOUR_SECONDS)
	fatigue = max_fatigue() / 2.0 if collapsed and not has_perk("daily.rest.5") else 0.0
	fresh_morning = true
	if not collapsed:
		post("푹 자고 일어났다. %s" % clock_text())
	stats_changed.emit()


## 피로 회복 물약 같은, 마셔서 쓰는 물약
func drink(id: String) -> void:
	var fx: Dictionary = DB.POTIONS[id].effect
	if not fx.has("fatigue"):
		post("%s은(는) 지금 마셔도 소용없다." % DB.POTIONS[id].name)
		return
	var p := take_potion(id)
	var amount: float = fx.fatigue * (0.5 + p.quality / 100.0)
	if DB.POTIONS[id].category == DB.JOBS[job].bonus:
		amount *= DB.JOB_BONUS
	if has_perk("daily.stamina.5"):
		amount *= 1.5   # 기운 회복
	post("%s을(를) 마셨다. 피로도 %d" % [DB.POTIONS[id].name, roundi(amount)])
	add_fatigue(amount)


# ---------------------------------------------------------------- 빚

## 이자율은 매주 2% 고정. 빚 상한은 없고, 기한까지 다 갚았는지만 본다.
static func interest_rate(_week: int) -> float:
	return WEEKLY_INTEREST


## 상환 기한까지 남은 날 수 (기한 마지막 날 = 1)
func deadline_days_left() -> int:
	return DEBT_DEADLINE_WEEKS * 7 - day() + 1


## 최종장이 시작될 때 부른다. (프로토타입에는 아직 최종장이 없다)
func on_final_chapter() -> void:
	if debt > 0:
		post("최종장이 시작될 때까지 빚을 다 갚지 못했다.")
		_end("bankrupt")


func _charge_interest(week: int) -> void:
	if debt <= 0:
		return
	var rate := interest_rate(week)
	var added := roundi(debt * rate)
	debt += added
	post("%d주차 이자 %d%%가 붙었다. 빚 +%d (남은 빚 %d)" % [week, roundi(rate * 100), added, debt])
	stats_changed.emit()


func repay(amount: int) -> void:
	amount = mini(amount, mini(gold, debt))
	if amount <= 0:
		post("갚을 돈이 없다." if debt > 0 else "빚을 다 갚았다!")
		return
	gold -= amount
	debt -= amount
	post("빚을 다 갚았다!" if debt == 0 else "빚 %d gold를 갚았다. 남은 빚 %d" % [amount, debt])
	stats_changed.emit()


func _end(kind: String) -> void:
	ended = kind
	game_ended.emit(kind)


# ---------------------------------------------------------------- 장비 구매

## 다음 등급 솥. 이미 최고 등급이면 빈 Dictionary.
func next_cauldron() -> Dictionary:
	if cauldron_grade + 1 >= DB.CAULDRONS.size():
		return {}
	return DB.CAULDRONS[cauldron_grade + 1]


func buy_cauldron() -> void:
	var next := next_cauldron()
	if next.is_empty():
		post("이미 가장 좋은 솥이다.")
		return
	if not _spend(next.price):
		return
	cauldron_grade += 1
	post("%s을(를) 샀다. 한 번에 %d개, 품질 x%.2f" % [next.name, next.yield, next.mult])
	inventory_changed.emit()


func buy_tool(tool: String) -> void:
	if tool_grades[tool] + 1 >= DB.TOOL_GRADES.size():
		post("이미 좋은 %s이(가) 있다." % DB.TOOLS[tool].name)
		return
	var next: Dictionary = DB.TOOL_GRADES[tool_grades[tool] + 1]
	if not _spend(next.price):
		return
	tool_grades[tool] += 1
	post("%s %s을(를) 샀다. 손질하면 품질 +%d" % [next.name, DB.TOOLS[tool].name, next.bonus])
	inventory_changed.emit()


func _spend(price: int) -> bool:
	if gold < price:
		post("돈이 모자란다. (%d gold 필요, 가진 돈 %d)" % [price, gold])
		return false
	gold -= price
	stats_changed.emit()
	return true
