extends Node
## 하루 4칸 시간 자동로드 (Clock). 잠·각성제·건조·주간 이자·하루 결산.

signal time_changed

const SLOTS_PER_DAY := 4
const LAST_DAY := 21

var day := 1
var slot := 0                 ## 0 오전, 1 오후, 2 저녁, 3 새벽
var slept_today := false
var stimulant_today := false
var stimulant_yesterday := false


func reset() -> void:
	day = 1
	slot = 0
	slept_today = false
	stimulant_today = false
	stimulant_yesterday = false
	time_changed.emit()


func slot_name() -> String:
	return DB.SLOT_NAMES[mini(slot, SLOTS_PER_DAY - 1)]


func needs_sleep() -> bool:
	return not slept_today and not stimulant_today


## 이 행동(칸 수)을 지금 시작할 수 있나. 아직 안 잤으면 잠 1칸이 남아 있어야 한다.
func can_spend(cost: int) -> bool:
	if Game.ended:
		return false
	var remaining := SLOTS_PER_DAY - slot
	var reserve := 1 if needs_sleep() else 0
	return cost + reserve <= remaining


func spend(cost: int) -> void:
	for i in cost:
		_advance_one()
		if Game.ended:
			return
	_check_forced_sleep()
	time_changed.emit()


func sleep() -> void:
	slept_today = true
	Game.set_hp(Game.MAX_HP)
	Game.notify("푹 잤다. HP가 모두 회복됐다.")
	spend(1)


func drink_stimulant() -> bool:
	if stimulant_today:
		Game.notify("각성제는 하루에 하나만 마실 수 있다.")
		return false
	stimulant_today = true
	if stimulant_yesterday:
		Game.end_game("heart_attack")
		return true
	Game.notify("정신이 번쩍 든다! 오늘은 잠을 건너뛴다. (HP 회복 없음)")
	time_changed.emit()
	return true


func _advance_one() -> void:
	slot += 1
	Preprocess.finish_drying()
	if slot >= SLOTS_PER_DAY:
		_end_day()


## 아직 안 잤는데 새벽이 되면 강제로 잔다.
func _check_forced_sleep() -> void:
	if Game.ended:
		return
	if slot == SLOTS_PER_DAY - 1 and needs_sleep():
		Game.notify("너무 졸려서 쓰러지듯 잠들었다.")
		slept_today = true
		Game.set_hp(Game.MAX_HP)
		_advance_one()


## 새벽 칸이 끝남 = 하루 끝. 잘못 판 물약 항의를 정산하고 하루 결과를 알린다.
func _end_day() -> void:
	Selling.settle_complaints()
	if day % 7 == 0:
		DebtSystem.apply_weekly_interest()
	var summary: Dictionary = Game.today.duplicate(true)
	summary["day"] = day
	summary["gold_end"] = Game.gold
	summary["fame_end"] = Game.fame
	Game.today = Game.new_day_log()
	Game.day_ended.emit(summary)
	if day >= LAST_DAY:
		Game.end_game("prototype_end")
		return
	day += 1
	slot = 0
	slept_today = false
	stimulant_yesterday = stimulant_today
	stimulant_today = false
	Game.notify("%d일차 아침이 밝았다." % day)
