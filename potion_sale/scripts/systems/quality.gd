class_name Quality
## 품질 5단계 (물약 제조·품질 명세서 3장). 아이템의 quality는 단계마다 정해진 숫자(VALUES)다. 손질한 재료만 1~100 사이의 자유 숫자.

const NAMES := ["조악", "보통", "양호", "우수", "최상"]
const VALUES := [10, 30, 50, 70, 90]
const COLORS := [Color("6f6776"), Color("c5ccb8"), Color("6eaa78"), Color("416aa3"), Color("be955c")]
const BAND := 20


## 점수(1~100)가 들어가는 단계 (0~4).
static func grade_of(points: int) -> int:
	return clampi(floori(points / float(BAND)), 0, NAMES.size() - 1)


static func name_of(points: int) -> String:
	return NAMES[grade_of(points)]


static func color_of(points: int) -> Color:
	return COLORS[grade_of(points)]


## 점수가 들어가는 단계의 정해진 숫자.
static func snap(points: int) -> int:
	return VALUES[grade_of(points)]


## 다른 단계를 섞은 평균: 넘지 않는 가장 높은 단계의 숫자. 낮은 재료를 섞어 단계를 올리지 못하게 한다.
static func snap_down(average: float) -> int:
	var out: int = VALUES[0]
	for v in VALUES:
		if v <= average + 0.001:
			out = v
	return out
