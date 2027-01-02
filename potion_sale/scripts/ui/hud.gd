class_name HUD
extends Control
## 위쪽 상태 줄 (시각·돈·빚·명성·HP, 상점에서는 손님 수) + 집·외출 버튼 + 장부 + 일시정지 + 알림 기록.
## 알림 기록은 창과 팝업 밑에 그려서 제목을 가리지 않는다.
## 방 이동은 집 배치도(집 버튼, M 키)에서 방을 클릭하거나, 단축키 칸에 정한 숫자 키로 한다 (집 배치 명세서 7장).

signal navigate(screen: String)

const LOG_LINES := 3
const BUTTON_X := 460
const BUTTON_STEP := 44
const BUTTON_SIZE := Vector2(40, 14)   ## 네 버튼 모두 같은 크기. 바의 위아래 테두리 안에 들어간다
const BUTTON_Y := 2
const HOUSE_KEY := KEY_M

var screen_id := ""      ## 지금 화면. main이 알려 준다
var _clock: HudStat
var _gold: HudStat
var _debt: HudStat
var _fame: HudStat
var _hp: HudStat
var _mp: HudStat          ## 상점에서는 자리가 모자라 손님 수에 자리를 내준다
var _customers: HudStat
var _market: Label        ## 시세 이벤트나 소문
var _flags: Label         ## 각성·정지
var _log: Label
var _lines: Array = []
var _nav: Array = []
var _house_btn: Button
var _house: HouseWindow
var _ledger_btn: Button
var _ledger: GameWindow
var _pause_btn: Button
var _paused := false
var locked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_log = UI.label("", Vector2(4, 22), self)
	_log.add_theme_color_override("font_outline_color", Color.BLACK)
	_log.add_theme_constant_override("outline_size", 4)
	var bar := UI.panel(Rect2(0, 0, 640, 20))
	bar.theme_type_variation = "Bar"
	bar.z_index = UI.Z_BAR
	add_child(bar)
	_build_stats(bar)
	_build_buttons(bar)
	Game.changed.connect(refresh)
	Game.shop_changed.connect(refresh)
	Game.message.connect(_on_message)
	Clock.time_changed.connect(refresh)
	refresh()


func _build_stats(bar: Control) -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(8, 0)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", HudStat.GAP)
	bar.add_child(row)
	_clock = HudStat.create("시각", "clock", 84, false)
	_gold = HudStat.create("돈", "gold", 24)
	_debt = HudStat.create("빚", "debt", 18)
	_fame = HudStat.create("명성", "fame", 20)
	_hp = HudStat.create("HP", "hp", 18)
	_mp = HudStat.create("MP", "mp", 14)
	_customers = HudStat.create("손님", "customer", 62)
	for stat in [_clock, _gold, _debt, _fame, _hp, _mp, _customers]:
		row.add_child(stat)
	_market = UI.label("", Vector2.ZERO, row, "TitleLabel")
	_market.size_flags_vertical = SIZE_SHRINK_CENTER
	_market.mouse_filter = MOUSE_FILTER_PASS   # 툴팁
	_flags = UI.label("", Vector2.ZERO, row, "TitleLabel")
	_flags.size_flags_vertical = SIZE_SHRINK_CENTER


func _build_buttons(bar: Control) -> void:
	_house_btn = _bar_button(0, "집", toggle_house, bar)
	_house_btn.focus_mode = FOCUS_NONE
	_nav.append(_bar_button(1, "외출", func(): navigate.emit("outing"), bar))
	_ledger_btn = _bar_button(2, "장부", _toggle_ledger, bar)
	_ledger_btn.focus_mode = FOCUS_NONE
	_pause_btn = _bar_button(3, "∥", _toggle_pause, bar)
	_pause_btn.tooltip_text = "시간 멈추기 / 다시 흐르기"


func _bar_button(i: int, text: String, cb: Callable, bar: Control) -> Button:
	var b := UI.button(text, Vector2(BUTTON_X + i * BUTTON_STEP, BUTTON_Y), cb, bar, "BarButton")
	b.size = BUTTON_SIZE
	return b


func set_locked(value: bool) -> void:
	locked = value
	refresh()


func refresh() -> void:
	_clock.show_text("%d일차 %s %s" % [Clock.day, Clock.time_text(), Clock.slot_name()])
	_gold.show_text(str(Game.gold))
	_debt.show_text(str(Game.debt))
	_debt.set_title("빚 (%s)" % DebtSystem.due_text(Clock.day))
	_fame.show_text("%.1f" % Game.fame)
	_hp.show_text(str(Game.hp))
	_mp.show_text(str(Game.mp))
	_mp.visible = screen_id != "shop"
	_market.text = MarketEvents.short_text()
	_market.tooltip_text = MarketEvents.long_text(Clock.day)
	_market.visible = _market.text != ""
	var flags: Array[String] = []
	if Clock.stimulant_today:
		flags.append("각성")
	if _paused:
		flags.append("정지")
	_flags.text = "·".join(flags)
	_refresh_customers()
	for b in _nav:
		b.disabled = locked
	_ledger_btn.disabled = Clock.exploring   # 영업 중에는 열 수 있다


## 손님 수는 상점에서만: 영업 전 = 예상, 영업 중 = 남은 손님 (카운터 손님 제외).
func _refresh_customers() -> void:
	_customers.visible = screen_id == "shop"
	if not _customers.visible:
		return
	if Selling.shop_open:
		_customers.set_title("아직 안 온 손님")
		_customers.show_text("남은 손님 %d명" % Selling.customers_left)
	else:
		_customers.set_title("지금 문을 열면 올 손님")
		_customers.show_text("예상 손님 %d명" % Selling.expected_customers())


func _toggle_ledger() -> void:
	_ledger = GameWindow.toggle(_ledger, LedgerWindow.new, self)


## 집 배치도. 잠겨 있어도(영업·탐험 중) 열어 볼 수 있다.
func toggle_house() -> void:
	_house = GameWindow.toggle(_house, _make_house, self) as HouseWindow


func _make_house() -> HouseWindow:
	var w := HouseWindow.new()
	w.room_chosen.connect(go_to_room)
	return w


## 방으로 간다 (배치도 클릭, 숫자 키). 영업·탐험 중에는 못 간다.
func go_to_room(room_id: String) -> void:
	if locked:
		Game.notify("지금은 다른 방으로 갈 수 없다.")
		return
	close_windows()
	navigate.emit(room_id)


## 방을 옮길 때 main이 부른다.
func close_windows() -> void:
	for w in [_ledger, _house]:
		if GameWindow.is_open(w):
			w.close()


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.keycode == HOUSE_KEY:
		toggle_house()
		get_viewport().set_input_as_handled()
	elif e.keycode >= KEY_1 and e.keycode <= KEY_9:
		var room := HouseLayout.hotkey_room(e.keycode - KEY_1)
		if room != "":
			go_to_room(room)
			get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	_paused = not _paused
	Clock.set_paused("menu", _paused)
	_pause_btn.text = "▶" if _paused else "∥"
	refresh()


func _on_message(text: String) -> void:
	_lines.append(text)
	while _lines.size() > LOG_LINES:
		_lines.pop_front()
	_log.text = "\n".join(_lines)
