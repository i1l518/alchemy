class_name ShopLight
extends RoomLight
## 상점의 빛. 방 빛에 더해, 영업이 끝나면 빛을 빠르게 흘려보낸다 (상점 화면·빛 명세서 5장).

const FLOW_SECONDS := 1.5

var held := false   ## 켜 두면 시계가 넘어가도 빛이 그대로 있다 (빛 흐름 준비)


func follow_clock() -> void:
	if not held:
		super()


## 빛만 from → to로 흘려보낸다 (둘 다 Clock.total_minutes 값). 끝나면 다시 시계를 따라간다.
func flow(from_total: int, to_total: int) -> void:
	held = true
	var tween := create_tween()
	tween.tween_method(show_at, float(Clock.DAY_START + from_total), float(Clock.DAY_START + to_total), FLOW_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	held = false
	follow_clock()
