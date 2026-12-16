class_name Selling
## 판매 칸: 손님 수 = 기본 × 명성 배율 (반올림). 손님은 물약을 줄 때까지 기다린다.

const BASE_CUSTOMERS := [5, 6, 3, 1]
const PREFERRED_WEIGHT := 4   ## "주로 오는 시간"이면 가중치 4, 아니면 1
const NO_POTION_FAME := -0.5


static func fame_multiplier() -> float:
	return clampf(0.4 + Game.fame * 0.03, 0.4, 2.0)


static func customer_count(slot: int) -> int:
	return roundi(BASE_CUSTOMERS[slot] * fame_multiplier())


## 이번 판매 칸에 올 손님 목록. {"type": "normal", "id"} 또는 {"type": "request", "id"}
static func build_queue() -> Array:
	var queue: Array = []
	var req := CustomRequests.due_request()
	if req != "":
		queue.append({"type": "request", "id": req})
	for i in customer_count(Clock.slot):
		queue.append({"type": "normal", "id": _pick_customer(Clock.slot)})
	return queue


static func _pick_customer(slot: int) -> String:
	var total := 0
	var weights := {}
	for c in DB.customers.values():
		var w := PREFERRED_WEIGHT if c["slots"].has(slot) else 1
		weights[c["id"]] = w
		total += w
	var r := randi_range(1, total)
	for id in weights:
		r -= weights[id]
		if r <= 0:
			return id
	return weights.keys()[0]


## 성공하면 "" 반환.
static func try_sell(item: Dictionary, customer_id: String) -> String:
	var c: Dictionary = DB.customers[customer_id]
	if item["kind"] != "potion" or item["id"] != c["wants"]:
		return "\"그건 제가 찾는 게 아니에요.\""
	if item["quality"] < c["min_quality"]:
		return "\"품질이 너무 낮네요. %d 이상이어야 해요.\"" % c["min_quality"]
	var p := PotionMath.price(item)
	Game.remove_item(item)
	Game.add_gold(p)
	Game.add_fame(item["quality"] / 100.0)
	Game.notify("%s 판매! +%d gold" % [DB.item_name(item), p])
	return ""


static func send_away() -> void:
	Game.add_fame(NO_POTION_FAME)
	Game.notify("손님이 아쉬워하며 돌아갔다.")
