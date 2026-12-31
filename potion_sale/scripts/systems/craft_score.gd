class_name CraftScore
## 손질 결과: 재료 점수를 얼마나 바꾸나 (물약 제조·품질 명세서 4장). 실수가 없으면 +20, 6번 이상이면 -20.
## ease = 도구의 실수 여유 단계. 높을수록 실수로 치지 않는 범위가 넓다. 깎이는 점수는 모든 등급이 같다.

const BEST := 20
const WORST_MISTAKES := 6   ## 2등급 횟수(12번)의 반
const WIDER_PER_EASE := 0.15


## 실수로 치지 않는 범위에 곱하는 값.
static func tolerance(ease_level: int) -> float:
	return 1.0 + WIDER_PER_EASE * ease_level


## 실수 횟수에 따라 재료 점수에 더하는 값 (-20 ~ +20).
static func change(mistakes: int) -> int:
	return roundi(BEST - 2.0 * BEST * mini(mistakes, WORST_MISTAKES) / WORST_MISTAKES)


## 점수는 화면에 안 보이므로 말로 바꾼다.
static func change_text(amount: int) -> String:
	if amount == 0:
		return "그대로"
	var size := "많이 " if absi(amount) >= 15 else ("" if absi(amount) >= 10 else "조금 ")
	return size + ("오름" if amount > 0 else "내림")
