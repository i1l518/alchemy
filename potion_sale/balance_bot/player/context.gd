extends RefCounted
## 봇의 부분들이 함께 보는 것: 유형, 기록, 조합표, 행동 시간. 그리고 재고와 필요한 물약 계산.

const PlayLog := preload("res://balance_bot/record/play_log.gd")
const Mixes := preload("res://balance_bot/player/mixes.gd")

var skill: Dictionary
var style: Dictionary
var spending: Dictionary
var minutes: Dictionary
var log: PlayLog
var mixes: Mixes


func _init(who: Dictionary, minute_table: Dictionary, mix_table: Mixes) -> void:
	skill = who["skill"]
	style = who["style"]
	spending = who["spending"]
	minutes = minute_table
	mixes = mix_table
	log = PlayLog.new()
	log.who = who


func now() -> int:
	return Clock.total_minutes


## 사람이 쓰는 만큼 게임 시간을 보낸다.
func spend(amount: float) -> void:
	Clock.advance(maxi(1, roundi(amount)))


func did(key: String) -> void:
	log.actions.append({"at": now(), "key": key})


# ---------------- 재고 ----------------

static func potions() -> Array:
	return Game.items.filter(func(i): return i["kind"] == "potion" and i["id"] != "failed")


static func with_tag(list: Array, tag: String) -> Array:
	return list.filter(func(p): return PotionMath.has_tag(p, tag))


static func raw(id: String) -> Array:
	return Game.items.filter(func(i): return i["kind"] == "ingredient" and i["id"] == id and not i["processed"])


static func ready_part(id: String, tool: String) -> Array:
	return Game.items.filter(func(i): return i["kind"] == "ingredient" and i["id"] == id and i["processed"] and i["tool"] == tool)


# ---------------- 필요한 물약 ----------------

## 지금 아는 레시피로 받는 손님 중 태그마다의 비율 {tag: 0~1}. 시간대는 가리지 않는다. event = 손님을 바꾸는 시세 이벤트.
static func demand(event: Dictionary) -> Dictionary:
	var out := {}
	var sum := 0.0
	for c in DB.customers.values():
		if PotionMath.tag_known(c["tag"]):
			var w: float = (c["slots"].size() * (Selling.PREFERRED_WEIGHT - 1) + 4) * MarketEvents.factor_in(event, [c["tag"]], "guest_up", "guest_down")
			out[c["tag"]] = out.get(c["tag"], 0.0) + w
			sum += w
	for t in out:
		out[t] /= sum
	return out


## 낮 영업 한 번의 손님 수.
static func session_size() -> int:
	return maxi(2, roundi(Selling.base_customers(0) * Selling.fame_multiplier()) + HouseLayout.extra_customers())


## 받아 둔 의뢰에 맞는 물약이 없으면 그 의뢰.
static func open_request() -> Dictionary:
	for r in Game.active_requests:
		if not potions().any(func(p): return CustomRequests.matches(p, r["id"])):
			return DB.custom_requests[r["id"]]
	return {}


## 물약을 준비할 때 보는 시세 이벤트. 곧 올 것을 알고 챙기는 봇이면 다음 것, 아니면 지금 것. 없으면 {}.
func outlook() -> Dictionary:
	var m := Game.market
	if skill["heeds_rumors"] and m["heard"] and m["starts"] - Clock.day <= int(minutes["prepare_days"]):
		return DB.market_events[m["next"]]
	return DB.market_events.get(m["now"], {})


## 준비할 이벤트에서 이 물약 값에 곱해질 수.
func outlook_price(potion_id: String) -> float:
	return MarketEvents.factor_in(outlook(), DB.potions[potion_id]["tags"], "up", "down")


## 태그마다 더 필요한 물약 수. 0 이하인 태그는 빠진다.
func shortage() -> Dictionary:
	var stock := potions()
	var want := {}
	var share := demand(outlook())
	for t in share:
		want[t] = ceilf(share[t] * session_size() * float(style["stock"]))
	if int(style["bag"]) >= 3:   # 탐험에 들고 갈 몫
		for t in want:
			want[t] += 1
	var out := {}
	for t in want:
		var n: int = int(want[t]) - with_tag(stock, t).size()
		if n > 0:
			out[t] = n
	return out


func average_price() -> float:
	var sum := 0.0
	for id in Game.known_recipes:
		sum += DB.potions[id]["price"]
	return maxf(1.0, sum / Game.known_recipes.size())
