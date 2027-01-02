class_name Selling
## 판매 (시간 명세서 5장, v0.3). 영업은 한 번에 끝나는 세션이다.
## 시작할 때 손님 수 = 시간대 기본 손님 수 × 명성 배율 (반올림). 손님은 한 명씩 바로 온다.
## 영업 중에는 시계가 멈추고 방 이동·잠이 안 되며, 중간에 닫을 수 없다.
## 마지막 손님이 떠난 뒤 "영업 종료"를 누르면 시계가 6시간 넘어간다 (0명이어도 같다).
## 그날 올 의뢰 손님이 있으면 첫 손님으로 오고, 손님 수 1명에 포함된다 (0명이어도 온다).

const SESSION_MINUTES := 6 * 60
const PAUSE_REASON := "shop"
const PREFERRED_WEIGHT := 4   ## "주로 오는 시간"이면 가중치 4, 아니면 1
const NO_POTION_FAME := -0.5
const WRONG_FAME_EXTRA := 1.0   ## 항의 시 판매로 오른 명성에 더해 깎이는 명성

static var shop_open := false   ## 영업 중
static var current: Dictionary = {}   ## 카운터 손님. {"type": "normal", "id", "line"}, {"type": "request", "id"}, {"type": "informant"}
static var customers_left := 0   ## 아직 안 온 손님 수 (카운터 손님 제외)
static var _slot := 0   ## 영업을 시작한 시간대
static var _arrived := 0   ## 이번 영업에 온 손님 수
static var _informant := false   ## 마지막에 정보 상인이 온다 (손님 수에 안 든다)


static func reset() -> void:
	shop_open = false
	current = {}
	customers_left = 0
	_slot = 0
	_arrived = 0
	_informant = false


static func fame_multiplier() -> float:
	var c: Dictionary = DB.balance["customers"]
	return clampf(c["fame_base"] + Game.fame * c["fame_step"], c["fame_min"], c["fame_max"])


## 오전·오후·저녁·새벽의 영업 1회 기본 손님 수.
static func base_customers(slot: int) -> int:
	return int(DB.balance["customers"]["base"][slot])


## 지금 영업을 시작하면 올 손님 수. 무작위 없음 → 실제 손님 수와 같다.
static func expected_customers() -> int:
	var n := roundi(base_customers(Clock.slot) * fame_multiplier()) + HouseLayout.extra_customers()
	if CustomRequests.due_request() != "":
		n = maxi(n, 1)
	return n


static func open_shop() -> void:
	if shop_open or Game.ended:
		return
	_slot = Clock.slot
	customers_left = expected_customers()
	_arrived = 0
	_informant = customers_left > 0 and Informant.will_come()
	shop_open = true
	Clock.set_paused(PAUSE_REASON, true)
	Game.notify("영업을 시작했다. 손님 %d명." % customers_left)
	Game.shop_changed.emit()
	_next()


## 다음 손님을 부른다. 더 없으면 "영업 종료"를 기다린다.
static func _next() -> void:
	if customers_left <= 0:
		if _informant:
			_informant = false
			current = {"type": "informant"}
		Game.shop_changed.emit()
		return
	customers_left -= 1
	var req := CustomRequests.due_request() if _arrived == 0 else ""
	_arrived += 1
	if req != "":
		current = {"type": "request", "id": req}
	else:
		var id := _pick_customer(_slot)
		if id == "":
			_next()
			return
		var lines: Array = DB.customers[id]["symptoms"]
		current = {"type": "normal", "id": id, "line": lines.pick_random()}
	Game.shop_changed.emit()


## 손님이 모두 다녀가서 영업을 끝낼 수 있나.
static func can_close() -> bool:
	return shop_open and current.is_empty() and customers_left <= 0


## 영업 종료: 시계를 다시 흐르게 하고 6시간을 넘긴다. 손님이 남아 있으면 못 닫는다.
static func close_shop() -> void:
	if not can_close():
		return
	shop_open = false
	current = {}
	Clock.set_paused(PAUSE_REASON, false)
	Game.notify("영업을 마쳤다.")
	Game.shop_changed.emit()
	Clock.advance(SESSION_MINUTES)


## 일반 손님은 아는 레시피로 고칠 수 있는 증상만 말한다.
static func _pick_customer(slot: int) -> String:
	var total := 0.0
	var weights := {}
	for c in DB.customers.values():
		if not PotionMath.tag_known(c["tag"]):
			continue
		var w := (PREFERRED_WEIGHT if c["slots"].has(slot) else 1) * MarketEvents.guest_factor(c["tag"])
		weights[c["id"]] = w
		total += w
	if total <= 0.0:
		return ""
	var r := randf() * total
	for id in weights:
		r -= weights[id]
		if r <= 0.0:
			return id
	return weights.keys()[0]


## 카운터 손님이 떠남 → 다음 손님이 바로 온다.
static func leave() -> void:
	current = {}
	_next()


## 물약을 손님에게 준다. 증상에 안 맞는 물약도 그 자리에선 팔리고, 하루가 끝날 때 항의가 들어온다.
## 성공하면 "" 반환, 손님이 받지 않으면 이유.
static func try_sell(item: Dictionary, customer_id: String) -> String:
	var c: Dictionary = DB.customers[customer_id]
	if item["kind"] != "potion":
		return "물약만 팔 수 있다."
	var right := PotionMath.has_tag(item, c["tag"])
	if right and item["quality"] < c["min_quality"]:
		return "\"품질이 너무 낮네요. %s 이상이어야 해요.\"" % Quality.name_of(c["min_quality"])
	var p := PotionMath.price(item)
	Game.remove_item(item)
	Game.add_gold(p)
	var fame_before := Game.fame
	Game.add_fame(item["quality"] / 100.0)
	if not right:
		Game.today["wrong_sales"].append({"customer": c["name"], "potion": DB.item_name(item), "price": p,
			"fame_gain": Game.fame - fame_before})
	Game.notify("%s 판매! +%d gold" % [DB.item_name(item), p])
	AreaLevel.did("sell")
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
