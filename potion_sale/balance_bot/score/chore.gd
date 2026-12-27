extends RefCounted
## 4. 손질 귀찮음: 물약 1개당 조작 횟수가 처음보다 얼마나 줄었나. 도구를 하나도 안 산 판은 채점하지 않는다.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const BLOCK := 3 * 1440
const RISE := 1.1            ## 앞 구간보다 이만큼 늘면 "다시 귀찮아졌다"
const LEFT_SHARE := 0.7      ## 줄어든 정도의 비중. 나머지는 중간에 늘지 않았는지


static func rate(log: PlayLog, targets: Dictionary) -> Dictionary:
	var blocks: Array = []   # 3일마다 물약 1개당 조작 횟수
	var from := 0
	while from < log.end["minutes"]:
		var made := PlayLog.total(PlayLog.between(log.brews, from, from + BLOCK), "count")
		if made > 0:
			blocks.append(PlayLog.total(PlayLog.between(log.preps, from, from + BLOCK), "ops") / made)
		from += BLOCK
	while not blocks.is_empty() and blocks[0] == 0.0:
		blocks.pop_front()
	var out := {"score": Rating.SKIP, "start": blocks[0] if not blocks.is_empty() else 0.0, "last": blocks[-1] if not blocks.is_empty() else 0.0}
	if blocks.size() < 2 or not log.bought.any(func(b): return b["kind"] == "tool"):
		return out
	var rises := 0
	for i in range(1, blocks.size()):
		if blocks[i] > blocks[i - 1] * RISE:
			rises += 1
	var left := Rating.ratio(blocks[-1], blocks[0])
	out["score"] = LEFT_SHARE * Rating.slope(left, targets["chore_left"][0], targets["chore_left"][1]) \
		+ (1.0 - LEFT_SHARE) * (1.0 - rises / float(blocks.size() - 1))
	return out
