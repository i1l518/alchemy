extends Node
## 플레이어 상태 자동로드 (Game). 돈·빚·명성·HP·인벤토리·장비.
## 아이템 = {"kind": "ingredient"|"potion", "id": String, "quality": int, "processed": bool, "tool": String}
## quality는 단계마다 정해진 숫자이고 손질한 재료만 1~100 자유 숫자 (Quality). tool은 손질한 도구, 없으면 "".
## 하루 기록(today)은 새벽이 끝날 때 하루 결과 화면에 보여 주고 비운다.

signal changed
signal message(text: String)
signal game_over(reason: String)
signal day_ended(summary: Dictionary)
signal shop_changed
signal interest_paid(due: int, short: int)   ## short = 현금으로 못 낸 이자

const MAX_HP := 100
const MAX_MP := 30
const BAG_SIZE := 4
const START_SKILLS := ["attack", "guard", "mana_bolt", "mana_guard"]   ## 마나 기본기 둘은 가르치는 손님이 생기면 뺀다 (영역·스킬 명세서 10장)
const START_EQUIP := {"cauldron": "old_cauldron", "knife": "knife_1", "mortar": "mortar_1", "pot": "pot_1", "dryer": "dryer_1"}

var gold := 0
var debt := 0
var fame := 0.0
var earned := 0
var hp := MAX_HP
var mp := MAX_MP
var areas := {}               ## 영역 레벨 (AreaLevel)
var known_skills: Array = []  ## 배운 전투 기술 id
var items: Array = []        ## 서랍 속 재료와 물약
var drying: Array = []       ## 건조대 위 묶음 {"items", "quality", "work_left"} (남은 기본 건조 분)
var house := {}              ## 집 배치 {방 id: {"x", "y", "rot"}} (HouseLayout)
var hotkeys: Array = []      ## 단축키 칸 9개, 방 id 또는 ""
var cauldron: Array = []     ## 솥에 넣어 둔 재료
var equip := START_EQUIP.duplicate()
var active_requests: Array = []   ## {"id"}
var done_requests: Array = []
var known_recipes: Array = []     ## 아는 물약 id
var brew_log := {}                ## 제조 기록 {물약 id: [기록]} (BrewLog)
var flags := {}                   ## 탐험 표식 (탐험이 끝나도 남음)
var market := {}                  ## 시세 이벤트 상태 (MarketEvents)
var affinity := {}                ## 세력 우호도 {세력 id: 수치}. 올리는 방법은 세력 시스템이 들어올 때 생긴다
var today := {}                   ## 오늘 기록 (new_day_log 참고)
var ended := false


func reset() -> void:
	gold = 0
	debt = int(DB.balance["debt"]["start"])
	fame = 0.0
	earned = 0
	hp = MAX_HP
	mp = MAX_MP
	areas = AreaLevel.fresh()
	known_skills = START_SKILLS.duplicate()
	items = []
	drying = []
	cauldron = []
	equip = START_EQUIP.duplicate()
	house = HouseLayout.start_layout()
	hotkeys = HouseLayout.start_hotkeys()
	active_requests = []
	done_requests = []
	known_recipes = DB.START_RECIPES.duplicate()
	brew_log = {}
	flags = {}
	affinity = {}
	market = MarketEvents.fresh()
	ended = false
	_give_start_kit()
	today = new_day_log()
	changed.emit()


## 시작 지급품 (명세서 7-2). 품질 50, 손질 안 됨.
func _give_start_kit() -> void:
	for pair in [["red_herb", 3], ["antidote_herb", 2], ["fire_stone", 2], ["forest_honey", 3]]:
		for i in pair[1]:
			items.append(make_ingredient(pair[0], 50))
	for i in 2:
		items.append(make_potion("healing", 50))


func new_day_log() -> Dictionary:
	return {"gold_start": gold, "fame_start": fame, "income": 0, "gathered": {},
		"wrong_sales": [], "complaints": [], "notes": []}


func log_gathered(id: String, n := 1) -> void:
	today["gathered"][id] = today["gathered"].get(id, 0) + n


func learn_recipe(potion_id: String) -> bool:
	if known_recipes.has(potion_id):
		return false
	known_recipes.append(potion_id)
	changed.emit()
	return true


func notify(text: String) -> void:
	message.emit(text)


func add_item(item: Dictionary) -> void:
	items.append(item)
	changed.emit()


## 같은 값의 다른 아이템이 있어도 바로 그 인스턴스만 뺀다.
static func remove_same(list: Array, item: Dictionary) -> bool:
	for i in list.size():
		if is_same(list[i], item):
			list.remove_at(i)
			return true
	return false


func remove_item(item: Dictionary) -> bool:
	var ok := remove_same(items, item)
	if ok:
		changed.emit()
	return ok


func make_ingredient(id: String, quality: int) -> Dictionary:
	return {"kind": "ingredient", "id": id, "quality": Quality.snap(quality),
		"processed": not DB.ingredients[id]["needs_prep"], "tool": ""}


func make_potion(id: String, quality: int) -> Dictionary:
	return {"kind": "potion", "id": id, "quality": Quality.snap(quality)}


func add_gold(amount: int) -> void:
	gold += amount
	if amount > 0:
		earned += amount
		today["income"] += amount
	changed.emit()


func add_fame(amount: float) -> void:
	if amount < 0 and fame <= 0:
		return
	fame = max(0.0, fame + amount)
	changed.emit()


func set_hp(value: int) -> void:
	hp = clampi(value, 0, MAX_HP)
	changed.emit()


func set_mp(value: int) -> void:
	mp = clampi(value, 0, MAX_MP)
	changed.emit()


func end_game(reason: String) -> void:
	if ended:
		return
	ended = true
	game_over.emit(reason)
