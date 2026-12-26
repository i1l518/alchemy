class_name CraftScore
## 손질 조작의 점수 (물약 제조·품질 명세서 4장). 100점에서 실수마다 깎이고 10점 아래로는 안 내려간다.
## ease = 도구의 실수 여유 단계. 높을수록 실수로 치지 않는 범위가 넓고 덜 깎인다.

const START := 100.0
const LOWEST := 10
const WIDER_PER_EASE := 0.15
const LESS_LOSS_PER_EASE := 0.1


## 실수로 치지 않는 범위에 곱하는 값.
static func tolerance(ease_level: int) -> float:
	return 1.0 + WIDER_PER_EASE * ease_level


## 실수 한 번에 깎이는 점수.
static func loss(base: float, ease_level: int) -> float:
	return base * maxf(0.0, 1.0 - LESS_LOSS_PER_EASE * ease_level)


static func after(total_loss: float) -> int:
	return maxi(LOWEST, roundi(START - total_loss))
