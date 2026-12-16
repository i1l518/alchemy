class_name Selling
## 판매 칸: 손님 수 = 기본 × 명성 배율 (반올림). 손님은 증상을 말하고, 물약을 줄 때까지 기다린다.

const BASE_CUSTOMERS := [5, 6, 3, 1]
const PREFERRED_WEIGHT := 4   ## "주로 오는 시간"이면 가중치 4, 아니면 1
const NO_POTION_FAME := -0.5
const WRONG_FAME_EXTRA := 1.0   ## 항의 시 판매로 오른 명성에 더해 깎이는 명성


static func fame_multiplier() -> float:
	return clampf(0.4 + Game.fame * 0.03, 0.4, 2.0)


static func customer_count(slot: int) -> int:
	return roundi(BASE_CUSTOMERS[slot] * fame_multiplier())


## 이번 판매 칸에 올 손님 목록. {"type": "normal", "id", "line"} 또는 {"type": "request", "id"}
## 일반 손님은 아는 레시피로 고칠 수 있는 증상만 말한다.
static func build_queue() -> Array:
	var queue: Array = []
	var req := CustomRequests.due_request()
	if req != "":
		queue.append({"type": "request", "id": req})
	for i in customer_count(Clock.slot):
		var id := _pick_customer(Clock.slot)
		if id == "":
			break
		var lines: Array = DB.customers[id]["symptoms"]
		queue.append({"type": "normal", "id": id, "line": lines.pick_random()})
	return queue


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
