class_name Selling
## 판매 (시간 명세서 5장). 가게를 열면 게임 시간에 따라 손님이 한 명씩 온다.
## 카운터의 손님이 떠나야 다음 손님 시간을 센다. 손님은 물약을 줄 때까지 기다린다.
## 간격 = 시간대 기본 간격 ÷ 명성 배율. 다른 방에 있어도 손님은 와서 기다린다 (알림).

const BASE_INTERVAL := [72, 60, 120, 360]   ## 오전·오후·저녁·새벽 (게임 분)
const PREFERRED_WEIGHT := 4   ## "주로 오는 시간"이면 가중치 4, 아니면 1
const NO_POTION_FAME := -0.5
const WRONG_FAME_EXTRA := 1.0   ## 항의 시 판매로 오른 명성에 더해 깎이는 명성

static var shop_open := false
static var current: Dictionary = {}   ## 카운터 손님. {"type": "normal", "id", "line"} 또는 {"type": "request", "id"}
static var wait_left := 0.0


static func reset() -> void:
	shop_open = false
	current = {}
	wait_left = 0.0


static func fame_multiplier() -> float:
	return clampf(0.4 + Game.fame * 0.03, 0.4, 2.0)


static func interval() -> float:
	return BASE_INTERVAL[Clock.slot] / fame_multiplier()


static func open_shop() -> void:
	if shop_open or Game.ended:
		return
	shop_open = true
	wait_left = interval()
	Game.notify("가게 문을 열었다.")
	Game.shop_changed.emit()


## 닫으면 카운터 손님도 돌아간다 (명성 변화 없음).
static func close_shop() -> void:
	if not shop_open:
		return
	shop_open = false
	current = {}
	Game.notify("가게 문을 닫았다.")
	Game.shop_changed.emit()


static func tick(minutes: int) -> void:
	if not shop_open or not current.is_empty():
		return
	wait_left -= minutes
	if wait_left <= 0:
		_arrive()


static func _arrive() -> void:
	var req := CustomRequests.due_request()
	if req != "":
		current = {"type": "request", "id": req}
	else:
		var id := _pick_customer(Clock.slot)
		if id == "":
			wait_left = interval()
			return
		var lines: Array = DB.customers[id]["symptoms"]
		current = {"type": "normal", "id": id, "line": lines.pick_random()}
	Game.notify("손님이 왔다!")
	Game.shop_changed.emit()


## 일반 손님은 아는 레시피로 고칠 수 있는 증상만 말한다.
static func _pick_customer(slot: int) -> String:
	var total := 0
	var weights := {}
	for c in DB.customers.values():
		if not PotionMath.tag_known(c["tag"]):
			continue
		var w := PREFERRED_WEIGHT if c["slots"].has(slot) else 1
		weights[c["id"]] = w
		total += w
	if total == 0:
		return ""
	var r := randi_range(1, total)
	for id in weights:
		r -= weights[id]
		if r <= 0:
			return id
	return weights.keys()[0]


## 카운터 손님이 떠남 → 다음 손님 시간을 센다.
static func leave() -> void:
	current = {}
	wait_left = interval()
	Game.shop_changed.emit()


## 물약을 손님에게 준다. 증상에 안 맞는 물약도 그 자리에선 팔리고, 하루가 끝날 때 항의가 들어온다.
## 성공하면 "" 반환, 손님이 받지 않으면 이유.
static func try_sell(item: Dictionary, customer_id: String) -> String:
	var c: Dictionary = DB.customers[customer_id]
	if item["kind"] != "potion":
		return "물약만 팔 수 있다."
	var right := PotionMath.has_tag(item, c["tag"])
	if right and item["quality"] < c["min_quality"]:
		return "\"품질이 너무 낮네요. %d 이상이어야 해요.\"" % c["min_quality"]
	var p := PotionMath.price(item)
	Game.remove_item(item)
	Game.add_gold(p)
	var fame_before := Game.fame
	Game.add_fame(item["quality"] / 100.0)
	if not right:
		Game.today["wrong_sales"].append({"customer": c["name"], "potion": DB.item_name(item), "price": p,
			"fame_gain": Game.fame - fame_before})
	Game.notify("%s 판매! +%d gold" % [DB.item_name(item), p])
	return ""


static func send_away() -> void:
	Game.add_fame(NO_POTION_FAME)
	Game.notify("손님이 아쉬워하며 돌아갔다.")


## 하루 끝: 잘못 판 물약마다 판매 금액을 돌려주고 명성 -(판매 때 오른 명성 + 1).
static func settle_complaints() -> void:
	for w in Game.today["wrong_sales"]:
		var refund := mini(int(w["price"]), Game.gold)
		Game.gold -= refund
		Game.earned -= refund
		var fame_loss: float = w["fame_gain"] + WRONG_FAME_EXTRA
		Game.add_fame(-fame_loss)
		Game.today["complaints"].append({"customer": w["customer"], "potion": w["potion"], "refund": refund, "fame": fame_loss})
	Game.today["wrong_sales"].clear()
	Game.changed.emit()
