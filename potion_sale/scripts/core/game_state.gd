extends Node
## 플레이어 상태 자동로드 (Game). 돈·빚·명성·HP·인벤토리·장비.
## 아이템 = {"kind": "ingredient"|"potion", "id": String, "quality": int, "processed": bool}

signal changed
signal message(text: String)
signal game_over(reason: String)

const START_DEBT := 500
const MAX_HP := 100
const BAG_SIZE := 4

var gold := 0
var debt := START_DEBT
var fame := 0.0
var earned := 0
var hp := MAX_HP
var items: Array = []        ## 서랍 속 재료와 물약
var drying: Array = []       ## 건조대 위 재료 (다음 칸에 완성)
var cauldron: Array = []     ## 솥에 넣어 둔 재료
var equip := {"cauldron": "old_cauldron", "knife": "knife", "mortar": "mortar", "pot": "pot", "dryer": "dryer"}
var active_requests: Array = []   ## {"id", "expires_day"}
var done_requests: Array = []
var ended := false


func reset() -> void:
	gold = 0
	debt = START_DEBT
	fame = 0.0
	earned = 0
	hp = MAX_HP
	items = []
	drying = []
	cauldron = []
	equip = {"cauldron": "old_cauldron", "knife": "knife", "mortar": "mortar", "pot": "pot", "dryer": "dryer"}
	active_requests = []
	done_requests = []
	ended = false
	changed.emit()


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
	var processed: bool = DB.ingredients[id]["tool"] == ""
	return {"kind": "ingredient", "id": id, "quality": clampi(quality, 1, 100), "processed": processed}


func make_potion(id: String, quality: int) -> Dictionary:
	return {"kind": "potion", "id": id, "quality": clampi(quality, 1, 100)}


func add_gold(amount: int) -> void:
	gold += amount
	if amount > 0:
		earned += amount
	changed.emit()


func add_fame(amount: float) -> void:
	if amount < 0 and fame <= 0:
		return
	fame = max(0.0, fame + amount)
	changed.emit()


func set_hp(value: int) -> void:
	hp = clampi(value, 0, MAX_HP)
	changed.emit()


func end_game(reason: String) -> void:
	if ended:
		return
	ended = true
	game_over.emit(reason)
