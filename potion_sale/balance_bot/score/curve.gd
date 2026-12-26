extends RefCounted
## 잰 값을 0~1로 바꾸는 공통 함수. 항목 점수는 {"score": 0~1, 채점 안 하면 SKIP, 그 밖에 보고서에 쓸 값}.

const SKIP := -1.0


## good이면 1, bad면 0, 그 사이는 고르게. good이 bad보다 커도 작아도 된다.
static func slope(value: float, good: float, bad: float) -> float:
	return clampf(inverse_lerp(bad, good, value), 0.0, 1.0)


## [0점, 만점 시작, 만점 끝, 0점].
static func band(value: float, b: Array) -> float:
	if value < b[1]:
		return slope(value, b[1], b[0])
	return slope(value, b[2], b[3])


## SKIP은 빼고 평균. 모두 SKIP이면 SKIP.
static func mean(list: Array) -> float:
	var used := list.filter(func(v): return v != SKIP)
	if used.is_empty():
		return SKIP
	var sum := 0.0
	for v in used:
		sum += v
	return sum / used.size()


static func ratio(a: float, b: float) -> float:
	return a / b if b != 0.0 else 0.0
