extends Node
## 전역 게임 상태 (Autoload: Game).
## 시계, 피로도, 빚, 인벤토리, 전처리, 솥, 레시피 책, 판매, 던전.

signal message_posted(text: String)
signal inventory_changed
signal stats_changed
signal expedition_changed
signal slept                       # 잠들면 가게가 문을 닫는다
signal game_ended(kind: String)    # "bankrupt" 또는 "prototype_end"

## 게임 시간 1시간 = 실제 몇 초
const GAME_HOUR_SECONDS := 10.0
const START_HOUR := 8
const SLEEP_HOURS := 6
const MAX_FATIGUE := 100.0
const BREW_FATIGUE := 3.0
const SHOP_FATIGUE_PER_HOUR := 3.0
const START_DEBT := 5000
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
var reputation := 0
var solved_requests: Array[String] = []
var job := "warrior"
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
	reputation = 0
	solved_requests.clear()
	job = "warrior"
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

	var item := take_material(id, false)
	item.quality = mini(100, item.quality + DB.TOOL_GRADES[tool_grades[tool]].bonus)
	if DB.TOOLS[tool].has("hours"):
		drying.append({"item": item, "left": DB.TOOLS[tool].hours * GAME_HOUR_SECONDS})
		post("%s을(를) 건조대에 널었다." % m.name)
	else:
		item.prepped = true
		materials.append(item)
		post("%s %s 완료 (품질 %d)" % [m.name, m.verb, item.quality])
	inventory_changed.emit()


func _process(delta: float) -> void:
	dt = 0.0 if paused or ended != "" else delta
	if dt == 0.0:
		return
	_advance(dt)


## 실제 seconds초만큼 게임을 진행한다. (잠잘 때는 한 번에 6시간치)
func _advance(seconds: float) -> void:
	_process_drying(seconds)
	_process_expedition(seconds)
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

	if fatigue >= MAX_FATIGUE:
		post("너무 피곤해서 솥을 저을 수 없다.")
		return
	var pid := DB.find_potion(ids) if all_prepped else "failed"
	var pot: Dictionary = DB.CAULDRONS[cauldron_grade]
	var quality := clampi(roundi(float(total) / cauldron.size() * pot.mult) + catalyst, 0, 100)
	if pid == "failed":
		quality = 0
	cauldron.clear()

	for i in pot.yield:
		potions.append({"uid": _uid(), "id": pid, "quality": quality})

	var pname: String = DB.POTIONS[pid].name
	if pid == "failed":
		post("실패했다... %s이(가) 나왔다." % pname)
	elif not known_recipes.has(pid):
		known_recipes.append(pid)
		post("새 레시피 발견! %s %d개 완성 (품질 %d)" % [pname, pot.yield, quality])
	else:
		post("%s %d개 완성 (품질 %d)" % [pname, pot.yield, quality])
	inventory_changed.emit()
	add_fatigue(BREW_FATIGUE)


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
static func potion_price(id: String, quality: int) -> int:
	return roundi(DB.POTIONS[id].price * (0.5 + quality / 100.0))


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


func add_reputation(amount: int) -> void:
	reputation = clampi(reputation + amount, -100, 100)
	stats_changed.emit()


# ---------------------------------------------------------------- 판매

## 일반 손님에게 물약을 판다. 팔았으면 true.
func sell(customer: Dictionary, potion_id: String) -> bool:
	if potion_id != customer.want:
		post("%s: \"이건 제가 찾던 물약이 아니에요. %s 있나요?\"" % [customer.name, DB.POTIONS[customer.want].name])
		return false
	if best_potion_quality(potion_id) < customer.min_q:
		post("%s: \"품질이 너무 낮네요. %d 이상은 돼야 해요.\"" % [customer.name, customer.min_q])
		return false

	var p := take_potion(potion_id)
	var price := potion_price(p.id, p.quality)
	add_gold(price)
	if p.quality >= DB.GOOD_QUALITY:
		add_reputation(1)
	post("%s에게 %s 판매 +%d gold" % [customer.name, DB.POTIONS[p.id].name, price])
	return true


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
	if fatigue + d.fatigue > MAX_FATIGUE:
		post("너무 피곤하다. %s에 가려면 피로도가 %d 이하여야 한다." % [d.name, MAX_FATIGUE - d.fatigue])
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := Battle.run(job, loadout, dungeon_id, rng, phase())
	add_fatigue(d.fatigue)
	var seconds: float = d.hours * GAME_HOUR_SECONDS
	expedition = {"dungeon": dungeon_id, "left": seconds, "total": seconds, "result": result}
	post("%s(으)로 출발했다. (%d시간)" % [d.name, d.hours])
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

	for drop in r.drops:
		add_material(drop.id, drop.quality)
	if r.success:
		add_reputation(d.rep)
	last_log = r.log
	post("%s에서 돌아왔다. %s, 재료 %d개, 물약 %d개 사용" % [d.name, "성공" if r.success else "실패", r.drops.size(), r.used.size()])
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
	fatigue = clampf(fatigue + amount, 0.0, MAX_FATIGUE)
	stats_changed.emit()
	if fatigue >= MAX_FATIGUE and not is_away():
		post("피로를 이기지 못하고 그 자리에서 쓰러져 잠들었다...")
		sleep(true)


## 6시간 잔다. 쓰러져서 잔 거면 피로도가 절반만 풀린다.
func sleep(collapsed := false) -> void:
	if is_away():
		post("주인공이 던전에 가 있다.")
		return
	slept.emit()
	_advance(SLEEP_HOURS * GAME_HOUR_SECONDS)
	fatigue = MAX_FATIGUE / 2.0 if collapsed else 0.0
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
