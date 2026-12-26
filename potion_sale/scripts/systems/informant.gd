class_name Informant
## 정보 상인 (시세 이벤트 명세서 4장). 가끔 영업의 마지막에 와서 다음 시세 이벤트를 판다. 손님 수에는 안 든다.
## 명성이 높을수록 자주 온다. 이미 아는 이벤트면 오지 않는다.

const NAME := "정보 상인"
const LINE := "다음 장이 어떻게 흔들릴지 아는데, 들어 볼 텐가? 물론 공짜는 아니고."


static func rule() -> Dictionary:
	return DB.balance["informant"]


static func price() -> int:
	return int(rule()["price"])


static func chance() -> float:
	return minf(rule()["chance_base"] + Game.fame * rule()["chance_per_fame"], rule()["chance_max"])


## 이번 영업에 오나.
static func will_come() -> bool:
	return MarketEvents.can_learn() and randf() < chance()


## 산다. 돈이 모자라면 false.
static func buy() -> bool:
	if Game.gold < price():
		Game.notify("돈이 모자란다.")
		return false
	Game.gold -= price()
	MarketEvents.hear(NAME)
	Game.changed.emit()
	return true
