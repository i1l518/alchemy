class_name TagAxis
## 태그 축 (태그 축 명세서 1장). 재료와 솥 합계는 축 수치로 세고, 손님·카드·이벤트는 효과 이름으로 말한다.
## -는 나쁜 효과가 아니라 반대 효과다.

const SLEEP := -6    ## 활력이 이 수치 이하면 진정이 아니라 수면
const EFFECTS := {   ## 축: [+ 효과, - 효과]
	"온도": ["온기", "냉기"],
	"활력": ["활력", "진정"],
	"독성": ["독", "해독"],
	"생명": ["치유", "상처"],
	"정신": ["집중", "환각"],
}


## 수치가 뜻하는 효과 이름. 0이면 "".
static func effect_of(axis: String, value: int) -> String:
	if value == 0:
		return ""
	if axis == "활력" and value <= SLEEP:
		return "수면"
	return EFFECTS[axis][0 if value > 0 else 1]


## "독성 -3 (해독)". 축과 효과 이름이 같거나 0이면 "활력 +3", "온도 +0".
static func text(axis: String, value: int) -> String:
	return "%s %+d%s" % [axis, value, _mark(axis, value)]


## 물약 조건 한 줄: "생명 3 이상 (치유)", "활력 -5 ~ -3 (진정)".
static func range_text(axis: String, low: int, high: int, no_limit: int) -> String:
	if high >= no_limit:
		return "%s %d 이상%s" % [axis, low, _mark(axis, low)]
	if low <= -no_limit:
		return "%s %d 이하%s" % [axis, high, _mark(axis, high)]
	return "%s %d ~ %d%s" % [axis, low, high, _mark(axis, high)]


static func _mark(axis: String, value: int) -> String:
	var effect := effect_of(axis, value)
	return "" if effect == "" or effect == axis else " (%s)" % effect
