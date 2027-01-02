extends Node
## 게임 시계 자동로드 (Clock). 시간 명세서.md
## 현실 1초 = 게임 1분. 하루는 06:00에 시작하고 다음 06:00에 끝난다.
## 잠(기본 8시간, 집 배치로 달라짐), 탐험 이벤트, 영업(6시간)은 시간을 한 번에 건너뛴다. 건너뛴 시간에도 건조가 진행된다.
## 영업 중에는 시계가 멈춘다 (일시정지 사유 "shop").
## 06:00에 아직 안 잤으면: 마을에서는 강제로 잔다(잠으로 침), 탐험 중이면 기절(잠으로 안 침).

signal time_changed
signal minute_passed(minutes: int)

const MINUTES_PER_SECOND := 1.0
const DAY_START := 6 * 60          ## 06:00
const DAY_MINUTES := 24 * 60
const SLEEP_MINUTES := 8 * 60
const SLOT_STARTS := [6 * 60, 12 * 60, 18 * 60, 0]   ## 오전·오후·저녁·새벽

var day := 1
var total_minutes := 0             ## 게임 시작(1일 06:00)부터 흐른 분
var slept_today := false
var stimulant_today := false
var stimulant_yesterday := false
var exploring := false             ## 탐험 중: 실시간으로 흐르지 않고, 06:00에 기절
var _pause_reasons := {}
var _carry := 0.0


func reset() -> void:
	day = 1
	total_minutes = 0
	slept_today = false
	stimulant_today = false
	stimulant_yesterday = false
	exploring = false
	_pause_reasons = {}
	_carry = 0.0
	time_changed.emit()


# ---------------- 읽기 ----------------

## 하루 중 시각 (0~1439, 0 = 자정).
func clock_minute() -> int:
	return (DAY_START + total_minutes) % DAY_MINUTES


func time_text() -> String:
	var m := clock_minute()
	return "%02d:%02d" % [m / 60, m % 60]


## 0 오전(06~12) 1 오후(12~18) 2 저녁(18~24) 3 새벽(00~06)
var slot: int:
	get:
		var h := clock_minute() / 60
		if h >= 18:
			return 2
		if h >= 12:
			return 1
		if h >= 6:
			return 0
		return 3


func slot_name() -> String:
	return DB.SLOT_NAMES[slot]


## "8시간", "45분", "7시간 45분".
static func duration_text(minutes: int) -> String:
	var h := minutes / 60
	var m := minutes % 60
	if m == 0:
		return "%d시간" % h
	if h == 0:
		return "%d분" % m
	return "%d시간 %d분" % [h, m]


## 다음 06:00까지 남은 분 (지금이 06:00이면 하루 전체).
func minutes_to_dawn() -> int:
	return DAY_MINUTES - total_minutes % DAY_MINUTES


## 이대로 06:00이 되면 쓰러지나. 각성제를 마신 날은 안 쓰러진다.
func needs_sleep() -> bool:
	return not slept_today and not stimulant_today


## 잠은 하루 한 번. 각성제를 마신 날에도 잘 수 있다.
func can_sleep() -> bool:
	return not slept_today and not Game.ended


## 이만큼 지나면 안 잔 채로 06:00을 넘기나 (탐험 경고·기절 판정).
func would_faint_within(minutes: int) -> bool:
	return needs_sleep() and minutes >= minutes_to_dawn()


# ---------------- 흐름 ----------------

func set_paused(reason: String, on: bool) -> void:
	if on:
		_pause_reasons[reason] = true
	else:
		_pause_reasons.erase(reason)


func is_running() -> bool:
	return _pause_reasons.is_empty() and not exploring and not Game.ended


func _process(delta: float) -> void:
	if not is_running():
		return
	_carry += delta * MINUTES_PER_SECOND
	var whole := int(_carry)
	if whole > 0:
		_carry -= whole
		advance(whole)


## 시간을 minutes만큼 넘긴다. 06:00을 지날 때마다 하루를 끝낸다.
func advance(minutes: int) -> void:
	while minutes > 0 and not Game.ended:
		var step := mini(minutes, minutes_to_dawn())
		total_minutes += step
		minutes -= step
		Preprocess.tick(step)
		minute_passed.emit(step)
		if total_minutes % DAY_MINUTES == 0:
			_dawn()
	time_changed.emit()


# ---------------- 잠·각성제 ----------------

func sleep() -> void:
	if not can_sleep():
		return
	_mark_slept()
	Game.notify("푹 잤다. HP와 MP가 모두 회복됐다.")
	advance(HouseLayout.sleep_minutes())


func _mark_slept() -> void:
	slept_today = true
	Game.set_hp(Game.MAX_HP)
	Game.set_mp(Game.MAX_MP)


func drink_stimulant() -> bool:
	if stimulant_today:
		Game.notify("각성제는 하루에 하나만 마실 수 있다.")
		return false
	stimulant_today = true
	if stimulant_yesterday:
		Game.end_game("heart_attack")
		return true
	Game.notify("정신이 번쩍 든다! 오늘은 안 자도 06:00에 쓰러지지 않는다.")
	time_changed.emit()
	return true


## 06:00. 안 잤으면 마을에선 강제로 자고(잠으로 침), 탐험 중이면 기절한다(잠으로 안 침).
func _dawn() -> void:
	var forced := false
	if needs_sleep() and not exploring:
		Game.notify("너무 졸려서 쓰러지듯 잠들었다.")
		_mark_slept()
		forced = true
	_end_day()
	if forced and not Game.ended:
		advance(HouseLayout.sleep_minutes())


## 하루 끝: 잘못 판 물약 항의를 정산하고 이자를 내고 하루 결과를 알린다.
func _end_day() -> void:
	Selling.settle_complaints()
	DebtSystem.end_day(day)
	DebtSystem.warn(day + 1)
	MarketEvents.new_day(day + 1)
	var summary: Dictionary = Game.today.duplicate(true)
	summary["day"] = day
	summary["gold_end"] = Game.gold
	summary["fame_end"] = Game.fame
	Game.today = Game.new_day_log()
	Game.day_ended.emit(summary)
	if day >= int(DB.balance["time"]["last_day"]):
		Game.end_game("prototype_end")
		return
	day += 1
	slept_today = false
	stimulant_yesterday = stimulant_today
	stimulant_today = false
	Game.notify("%d일차 아침이 밝았다." % day)
