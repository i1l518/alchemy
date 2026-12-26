extends RefCounted
## 돈 쓰기: 이자 몫을 남기고, 유형에 따라 빚을 갚거나 업그레이드를 산다.

const Context := preload("res://balance_bot/player/context.gd")
const REPAY_STEP := 10   ## 장부의 가장 작은 갚기 단위

var ctx: Context
var _seen_earned := 0
var _to_repay := 0.0


func _init(context: Context) -> void:
	ctx = context


func manage() -> void:
	_to_repay += maxi(0, Game.earned - _seen_earned) * float(ctx.spending["repay_share"])
	_seen_earned = Game.earned
	_repay()
	if float(ctx.spending["repay_share"]) < 1.0:
		_shop()


## 이자 날이 가까우면 이자만큼은 안 쓴다. 며칠 전부터 챙기는지는 실력마다 다르다.
func _spare() -> int:
	var reserve := 0
	if DebtSystem.days_left(Clock.day) <= int(ctx.skill["reserve_days"]):
		reserve = DebtSystem.interest()
	return Game.gold - reserve


func _repay() -> void:
	var amount := mini(int(_to_repay), _spare())
	amount -= amount % REPAY_STEP
	if amount > 0:
		DebtSystem.repay(amount)
		_to_repay -= amount


func _shop() -> void:
	var purse := _spare() - int(_to_repay)
	var options := _options().filter(func(o): return o["price"] <= purse)
	if options.is_empty():
		return
	var pick: Dictionary = options.pick_random()
	if ctx.skill["smart_buy"]:
		for o in options:
			if o["value"] > pick["value"]:
				pick = o
	ctx.log.bought.append({"at": ctx.now(), "kind": pick["kind"], "id": pick["id"], "slot": pick["slot"], "price": pick["price"]})
	if pick["kind"] == "tool":
		Market.buy(pick["id"])
	else:
		Market.buy_recipe(pick["id"])
	ctx.did("buy")
	ctx.spend(ctx.minutes["market"])


## 살 수 있는 것과 가격 대비 값어치.
func _options() -> Array:
	var out: Array = []
	for e in Market.next_items():
		out.append({"kind": "tool", "id": e["id"], "slot": e["slot"], "price": int(e["price"]), "value": _tool_gain(e) / e["price"]})
	for p in Market.recipes_for_sale():
		out.append({"kind": "recipe", "id": p["id"], "slot": "", "price": int(p["recipe_price"]), "value": _recipe_gain(p) / p["recipe_price"]})
	return out


## 시장의 전후 비교에 나오는 것만 본다. 자주 쓰는 도구일수록 크게 친다.
func _tool_gain(e: Dictionary) -> float:
	var old: Dictionary = DB.equipment[Game.equip[e["slot"]]]
	if e["slot"] == "cauldron":
		return minf(1.0, e["capacity"] / float(old["capacity"]) - 1.0) * 0.6
	var uses := ctx.log.preps.filter(func(p): return p["tool"] == e["slot"]).size()
	var share := (uses + 1.0) / (ctx.log.preps.size() + 4.0)
	if e["slot"] == "dryer":
		return share * (e["capacity"] / float(old["capacity"]) - 1.0 + old["dry_minutes"] / float(e["dry_minutes"]) - 1.0)
	return share * ((old["count"] - e["count"]) / float(old["count"]) + e["yield"] / float(old["yield"]) - 1.0 + 0.1)


## 새로 받을 수 있게 되는 손님의 비율.
func _recipe_gain(p: Dictionary) -> float:
	var gained := 0
	for c in DB.customers.values():
		if p["tags"].has(c["tag"]) and not PotionMath.tag_known(c["tag"]):
			gained += 1
	var gain := 0.05 + gained / float(DB.customers.size()) * 2.0
	return gain * maxf(1.0, ctx.outlook_price(p["id"]))   # 곧 오를 물약이면 더 탐난다
