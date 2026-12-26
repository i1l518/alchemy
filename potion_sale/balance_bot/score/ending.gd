extends RefCounted
## 5. 엔딩까지 길이. 프로토타입 21일 안에는 업그레이드를 다 못 사서 채점하지 않는다 (밸런스 봇 명세서 4장).

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")


static func rate(_log: PlayLog, _targets: Dictionary) -> Dictionary:
	return {"score": Rating.SKIP}
