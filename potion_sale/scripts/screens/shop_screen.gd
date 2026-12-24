extends Control
## 상점 화면. 배경, 문, 빛, 손님, 말풍선, 물약 창을 이어 준다 (상점 화면·빛 명세서).
## 문을 클릭하면 영업을 시작하고, 마지막 손님이 떠난 뒤 다시 클릭하면 끝난다 (시간 명세서 5장).
## 손님에게 물약을 끌어다 놓아 판다. 틀린 물약은 하루 끝에 항의가 들어온다.
## 영업 중에는 방 이동·잠을 막는다 (lock_nav). 문과 빛 연출 중에는 모든 입력과 시계를 멈춘다.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)
signal day_result_ready   ## 미뤄 둔 하루 결과 창을 띄워도 된다

const ANIM_PAUSE := "shop_anim"
const COUNT_RECT := Rect2(4, 74, 122, 16)   ## 왼쪽 위, 알림 기록 3줄 아래
const POTION_BUTTON_POS := Vector2(8, 334)

@onready var door: ShopDoor = $Background/Door
@onready var light: ShopLight = $Background/Light
@onready var customer_view: CustomerView = $Background/Customer

var potion_window: GameWindow
var _bubble: CustomerBubble
var _count_label: Label
var _blocker := InputBlocker.new()
var _busy := false                 ## 문이나 빛 연출 중
var _holding_day_result := false


func _ready() -> void:
	add_child(_blocker)
	var customer_zone := UI.drop_zone(customer_view.get_rect(), _accept_for_customer, _drop_on_customer, self)
	customer_zone.self_modulate.a = 0.0
	_build_count_label()
	_bubble = CustomerBubble.new()
	_bubble.answered.connect(_on_answered)
	add_child(_bubble)
	var potion_button := UI.button("물약", POTION_BUTTON_POS, _toggle_potions, self)
	potion_button.focus_mode = FOCUS_NONE
	door.pressed.connect(_on_door)
	Game.shop_changed.connect(_refresh)
	Game.changed.connect(_refresh_count)
	Clock.time_changed.connect(_refresh_count)
	_refresh()


func _exit_tree() -> void:
	Clock.set_paused(ANIM_PAUSE, false)


## main이 묻는다: 지금 06:00이 지나면 하루 결과 창을 미룰까? (빛 흐름이 있을 때만)
func holds_day_result() -> bool:
	return _holding_day_result


# ---------------- 영업 시작·종료 ----------------

func _on_door() -> void:
	if _busy or Game.ended:
		return
	if Selling.shop_open:
		if Selling.can_close():
			_end_session()
		return
	if Clock.would_faint_within(Selling.SESSION_MINUTES):
		GameWindow.close_all(get_tree())   # 장부가 경고 창을 가리지 않게
		ConfirmPopup.open(self, "아직 안 잤다. 영업이 끝나기 전에 날이 밝는다.\n영업을 마치면 그대로 쓰러져 잠든다.\n그래도 영업할까?",
			_start_session, func(): pass, "영업한다", "그만둔다")
		return
	_start_session()


## 문이 다 열리면 첫 손님이 나타난다.
func _start_session() -> void:
	if _busy or Selling.shop_open or Game.ended:
		return
	_set_busy(true)
	await door.open()
	Selling.open_shop()
	_set_busy(false)


## 문이 닫히면 시계는 한 번에 6시간을 넘기고, 빛만 천천히 따라간다.
## 06:00을 넘기며 강제로 잠들 때는 빛 흐름 없이 바로 바뀌고 하루 결과 창도 바로 뜬다.
func _end_session() -> void:
	_set_busy(true)
	await door.close()
	var stays_awake := not Clock.would_faint_within(Selling.SESSION_MINUTES)
	var from := Clock.total_minutes
	light.held = stays_awake
	_holding_day_result = stays_awake
	Selling.close_shop()
	if Game.ended:
		return   # 곧 결과 화면으로 바뀐다. 미뤄 둔 하루 결과 창은 main이 그때 띄운다
	if stays_awake:
		await light.flow(from, Clock.total_minutes)
	_holding_day_result = false
	_set_busy(false)
	day_result_ready.emit()


func _set_busy(on: bool) -> void:
	_busy = on
	_blocker.active = on
	Clock.set_paused(ANIM_PAUSE, on)
	_refresh()


# ---------------- 손님 ----------------

func _on_answered() -> void:
	var c: Dictionary = Selling.current
	if c.is_empty():
		return
	if c["type"] == "request":
		CustomRequests.accept(c["id"])
	else:
		Selling.send_away()
	Selling.leave()


func _accept_for_customer(item: Dictionary, _src: String) -> bool:
	var c: Dictionary = Selling.current
	return not c.is_empty() and c["type"] == "normal" and item["kind"] == "potion"


func _drop_on_customer(item: Dictionary, _src: String) -> void:
	var err := Selling.try_sell(item, Selling.current["id"])
	if err != "":
		Game.notify(err)
		return
	Selling.leave()


# ---------------- 화면 갱신 ----------------

func _refresh() -> void:
	if not is_inside_tree():
		return
	lock_nav.emit(_busy or Selling.shop_open)
	customer_view.show_customer(Selling.current)
	_bubble.show_customer(Selling.current)
	door.set_hint(_door_hint())
	_refresh_count()


func _door_hint() -> String:
	if _busy:
		return ""
	if not Selling.shop_open:
		return "문 열기: 영업 시작"
	return "문 닫기: 영업 종료 (6시간 지남)" if Selling.can_close() else ""


## 왼쪽 위 손님 수: 영업 전 = 예상, 영업 중 = 남은 손님 (카운터 손님 제외).
func _refresh_count() -> void:
	if Selling.shop_open:
		_count_label.text = "남은 손님 %d명" % Selling.customers_left
	else:
		_count_label.text = "예상 손님 %d명" % Selling.expected_customers()


func _build_count_label() -> void:
	_count_label = UI.label("", COUNT_RECT.position, 10, self)
	_count_label.size = COUNT_RECT.size
	_count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_count_label.add_theme_constant_override("outline_size", 4)
	_count_label.mouse_filter = MOUSE_FILTER_IGNORE


func _toggle_potions() -> void:
	potion_window = GameWindow.toggle(potion_window, PotionWindow.new, self)
