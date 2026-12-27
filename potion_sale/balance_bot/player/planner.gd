extends RefCounted
## 한 판을 처음부터 끝까지 한다. 다음 행동을 고르는 순서: 잠 → 의뢰 → 돈 쓰기 → 제조 → 건조 → 판매 → 탐험 → 기다리기.

const Context := preload("res://balance_bot/player/context.gd")
const Brewer := preload("res://balance_bot/player/brewer.gd")
const Seller := preload("res://balance_bot/player/seller.gd")
const Buyer := preload("res://balance_bot/player/buyer.gd")
const Gatherer := preload("res://balance_bot/player/gatherer.gd")
const TIRED_HP := 30
const HURT_HP := 60
const MAX_STEPS := 5000

var ctx: Context
var brewer: Brewer
var seller: Seller
var buyer: Buyer
var gatherer: Gatherer
var _known := 0
var _stuck := 0
var _event := ""
var _reason := ""


func _init(context: Context) -> void:
	ctx = context
	brewer = Brewer.new(ctx)
	seller = Seller.new(ctx)
	buyer = Buyer.new(ctx)
	gatherer = Gatherer.new(ctx)


func play(seed_number: int) -> void:
	seed(seed_number)
	Game.reset()
	Clock.reset()
	Selling.reset()
	var start_debt := Game.debt
	Game.day_ended.connect(_on_day_ended)
	Game.interest_paid.connect(_on_interest)
	Game.game_over.connect(_on_game_over)
	var steps := 0
	while not Game.ended and steps < MAX_STEPS:
		_step()
		_note_recipes()
		steps += 1
	Game.day_ended.disconnect(_on_day_ended)
	Game.interest_paid.disconnect(_on_interest)
	Game.game_over.disconnect(_on_game_over)
	if not Game.ended:
		push_error("봇이 %d번 행동해도 안 끝났다: %s" % [MAX_STEPS, ctx.log.name()])
	ctx.log.end = {"minutes": Clock.total_minutes, "days": Clock.day, "gold": Game.gold, "debt": Game.debt,
		"fame": Game.fame, "start_debt": start_debt, "tools": _tool_worth(), "reason": _reason}


## 지금 쓰는 도구까지 올리는 데 드는 값의 합.
static func _tool_worth() -> int:
	var sum := 0
	for slot in Game.equip:
		for e in DB.equipment.values():
			if e["slot"] == slot and e["tier"] <= DB.equipment[Game.equip[slot]]["tier"]:
				sum += int(e["price"])
	return sum


func _step() -> void:
	if Clock.can_sleep() and (Clock.minutes_to_dawn() <= int(ctx.minutes["bedtime_left"]) or Game.hp < TIRED_HP):
		_sleep()
		return
	seller.deliver()
	buyer.manage()
	if Game.ended or brewer.brew():
		return
	brewer.hang()
	if Game.ended:
		return
	if seller.worth_opening(false):
		seller.open()
	elif gatherer.explore():
		pass
	elif seller.worth_opening(true):
		seller.open()
	elif Clock.can_sleep() and Game.hp < HURT_HP:
		_sleep()
	else:
		_wait()


func _sleep() -> void:
	ctx.log.sleep_minutes += HouseLayout.sleep_minutes()
	ctx.did("sleep")
	Clock.sleep()


func _wait() -> void:
	var m := mini(int(ctx.minutes["wait"]), Clock.minutes_to_dawn())
	ctx.log.idle_minutes += m
	Clock.advance(m)


func _note_recipes() -> void:
	while _known < Game.known_recipes.size():
		ctx.log.learned.append({"at": ctx.now(), "potion": Game.known_recipes[_known]})
		_known += 1


func _on_day_ended(summary: Dictionary) -> void:
	var wrong: Array = ctx.log.income.filter(func(e): return e.get("wrong", false))
	for i in mini(wrong.size(), summary["complaints"].size()):
		wrong[i]["gold"] -= summary["complaints"][i]["refund"]
	for e in wrong:
		e["wrong"] = false
	var empty: bool = Game.items.is_empty() and Game.drying.is_empty() and summary["income"] == 0
	_stuck = _stuck + 1 if empty else 0
	ctx.log.stuck_days = maxi(ctx.log.stuck_days, _stuck)
	var now: String = Game.market["now"]
	if now != "" and now != _event:
		ctx.log.events.append({"at": ctx.now(), "id": now, "length": int(MarketEvents.rule()["length"])})
	_event = now


func _on_interest(due: int, short: int) -> void:
	ctx.log.interest.append({"at": ctx.now(), "due": due, "short": short})


func _on_game_over(reason: String) -> void:
	_reason = reason
