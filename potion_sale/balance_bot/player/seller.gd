extends RefCounted
## 판매와 의뢰 납품.

const Context := preload("res://balance_bot/player/context.gd")

var ctx: Context


func _init(context: Context) -> void:
	ctx = context


## 받아 둔 의뢰에 맞는 물약이 있으면 준다.
func deliver() -> void:
	for r in Game.active_requests.duplicate():
		for p in Context.potions():
			if CustomRequests.matches(p, r["id"]):
				var before := Game.gold
				CustomRequests.deliver(p, r["id"])
				_earned(Game.gold - before, p["id"], "의뢰")
				break


## 지금 문을 열 만한가. must = 달리 할 일이 없어서 물약이 하나라도 있으면 연다.
func worth_opening(must: bool) -> bool:
	var guests := Selling.expected_customers()
	var stock := Context.potions()
	if guests <= 0 or (stock.is_empty() and CustomRequests.due_request() == ""):
		return false
	if must:
		return true
	if Clock.would_faint_within(Selling.SESSION_MINUTES):
		return false
	var covered := 0.0
	var share := Context.demand(MarketEvents.current())
	for t in share:
		if not Context.with_tag(stock, t).is_empty():
			covered += share[t]
	return covered * minf(1.0, stock.size() / float(guests)) >= float(ctx.style["sell_at"])


func open() -> void:
	ctx.did("sell")
	Selling.open_shop()
	while not Selling.current.is_empty():
		var c: Dictionary = Selling.current
		if c["type"] == "request":
			CustomRequests.accept(c["id"])
		elif c["type"] == "informant":
			_hear_out()
		else:
			_serve(DB.customers[c["id"]])
		Selling.leave()
	Selling.close_shop()


## 정보 상인: 이자 낼 돈은 남기고, 정보 값의 두 배는 있을 때만 산다.
func _hear_out() -> void:
	var spare := Game.gold - DebtSystem.interest()
	if spare < Informant.price() * 2 or randf() >= float(ctx.skill["buys_info"]):
		return
	if Informant.buy():
		ctx.log.info.append({"at": ctx.now(), "price": Informant.price()})


func _serve(customer: Dictionary) -> void:
	var stock := Context.potions()
	var fits := Context.with_tag(stock, customer["tag"]).filter(func(p): return p["quality"] >= customer["min_quality"])
	var pick := {}
	if randf() < float(ctx.skill["wrong_potion"]) and not stock.is_empty():
		pick = stock.pick_random()   # 증상을 잘못 읽음
	elif not fits.is_empty():
		pick = _dearest(fits)
	if pick.is_empty():
		Selling.send_away()
		return
	var before := Game.gold
	if Selling.try_sell(pick, customer["id"]) != "":
		Selling.send_away()
		return
	_earned(Game.gold - before, pick["id"], customer["tag"])


static func _dearest(list: Array) -> Dictionary:
	var best: Dictionary = list[0]
	for p in list:
		if PotionMath.price(p) > PotionMath.price(best):
			best = p
	return best


func _earned(gold: int, potion: String, tag: String) -> void:
	ctx.log.income.append({"at": ctx.now(), "gold": gold, "potion": potion, "tag": tag})
