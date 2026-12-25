class_name HUD
extends Control
## 위쪽 상태 줄 (날짜·시각·시간대) + 집·외출 버튼 + 장부 + 일시정지 + 알림 기록.
## 방 이동은 집 배치도(집 버튼, M 키)에서 방을 클릭하거나, 단축키 칸에 정한 숫자 키로 한다 (집 배치 명세서 7장).

signal navigate(screen: String)

const LOG_LINES := 3
const BUTTON_X := 460
const BUTTON_STEP := 44
const HOUSE_KEY := KEY_M

var _status: Label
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
	var bar := ColorRect.new()
	bar.color = Color(0.1, 0.07, 0.08, 0.85)
	bar.size = Vector2(640, 20)
	add_child(bar)
	_status = UI.label("", Vector2(4, 2), 10, self)
	var x := BUTTON_X
	_house_btn = UI.button("집", Vector2(x, 1), toggle_house, self)
	_house_btn.add_theme_font_size_override("font_size", 9)
	_house_btn.focus_mode = FOCUS_NONE
	x += BUTTON_STEP
	var out := UI.button("외출", Vector2(x, 1), func(): navigate.emit("outing"), self)
	out.add_theme_font_size_override("font_size", 9)
	_nav.append(out)
	x += BUTTON_STEP
	_ledger_btn = UI.button("장부", Vector2(x, 1), _toggle_ledger, self)
	_ledger_btn.add_theme_font_size_override("font_size", 9)
	_ledger_btn.focus_mode = FOCUS_NONE
	x += BUTTON_STEP
	_pause_btn = UI.button("∥", Vector2(x, 1), _toggle_pause, self)
	_pause_btn.add_theme_font_size_override("font_size", 9)
	_log = UI.label("", Vector2(4, 22), 9, self)
	_log.add_theme_color_override("font_outline_color", Color.BLACK)
	_log.add_theme_constant_override("outline_size", 4)
	Game.changed.connect(refresh)
	Game.message.connect(_on_message)
	Clock.time_changed.connect(refresh)
	refresh()


func set_locked(value: bool) -> void:
	locked = value
	refresh()


func refresh() -> void:
	_status.text = "%d일차 %s %s  %dg 빚%d 명성%.1f HP%d%s%s" % [
		Clock.day, Clock.time_text(), Clock.slot_name(), Game.gold, Game.debt, Game.fame, Game.hp,
		" [각성]" if Clock.stimulant_today else "",
		" [정지]" if _paused else ""]
	for b in _nav:
		b.disabled = locked
	_ledger_btn.disabled = Clock.exploring   # 영업 중에는 열 수 있다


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
