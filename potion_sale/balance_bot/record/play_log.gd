extends RefCounted
## 봇 한 판의 기록. 시각(at)은 모두 게임 시작부터 흐른 분. 채점과 보고서가 이것만 보고 계산한다.

const DAY := 1440.0

var who := {}            ## {"skill", "style", "spending", "seed"}. 앞의 셋은 settings.tres의 항목
var income: Array = []   ## {"at", "gold", "potion", "tag"}. 의뢰 보상 포함
var interest: Array = [] ## {"at", "due", "short"}. short = 현금으로 못 낸 이자
var bought: Array = []   ## {"at", "kind": "tool"|"recipe", "id", "slot", "price"}
var preps: Array = []    ## {"at", "tool", "ops", "in", "out", "score"}. 건조대는 ops 0
var brews: Array = []    ## {"at", "potion", "count", "quality"}
var used: Array = []     ## {"at", "potion"}. 탐험에서 쓴 물약
var trips: Array = []    ## {"at", "dungeon", "found", "fell"}
var actions: Array = []  ## {"at", "key"}. 지루함 계산용 행동 순서
var learned: Array = []  ## {"at", "potion"}
var events: Array = []   ## {"at": 시작한 분, "id", "length": 날 수} 시세 이벤트
var info: Array = []     ## {"at", "price"} 정보 상인에게 산 것
var sent: Array = []     ## {"at", "tag"} 빈손으로 돌려보낸 손님
var gifts: Array = []    ## {"at", "slot", "tier"} 의뢰로 받은 도구
var idle_minutes := 0
var sleep_minutes := 0
var stuck_days := 0      ## 수입도 재료도 물약도 없던 날의 가장 긴 연속
var end := {}            ## 끝났을 때 {"minutes", "days", "gold", "debt", "fame", "start_debt", "tools": 지금 도구까지 든 값, "reason"}


static func total(list: Array, key: String) -> float:
	var sum := 0.0
	for e in list:
		sum += e[key]
	return sum


## [from, to) 사이의 기록만.
static func between(list: Array, from: float, to: float) -> Array:
	return list.filter(func(e): return e["at"] >= from and e["at"] < to)


func days() -> float:
	return maxf(1.0, end["minutes"] / DAY)


## 물약별 번 돈 {potion: gold}.
func income_by_potion() -> Dictionary:
	var out := {}
	for e in income:
		out[e["potion"]] = out.get(e["potion"], 0) + e["gold"]
	return out


## 가진 돈 + 지금 가진 도구와 산 레시피 값 - 늘어난 빚. 돈 쓰는 방식끼리 견줄 때 쓴다.
func worth_gained() -> float:
	return end["gold"] + end["tools"] + total(bought.filter(func(b): return b["kind"] == "recipe"), "price") + end["start_debt"] - end["debt"]


func name() -> String:
	return "%s·%s·%s" % [who["skill"]["name"], who["style"]["name"], who["spending"]["name"]]
