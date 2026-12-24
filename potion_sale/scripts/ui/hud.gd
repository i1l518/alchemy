class_name HUD
extends Control
## 위쪽 상태 줄 (날짜·시각·시간대) + 화면 이동 버튼 + 장부 + 잠자기 + 일시정지 + 알림 기록.

signal navigate(screen: String)

const LOG_LINES := 3
const BUTTON_X := 328
const BUTTON_STEP := 44

var _status: Label
var _log: Label
var _lines: Array = []
var _nav: Array = []
var _ledger_btn: Button
var _ledger: GameWindow
var _sleep_btn: Button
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
	for pair in [["상점", "shop"], ["작업실", "workshop"], ["제조실", "brewery"], ["외출", "outing"]]:
		var b := UI.button(pair[0], Vector2(x, 1), func(): navigate.emit(pair[1]), self)
		b.add_theme_font_size_override("font_size", 9)
		_nav.append(b)
		x += BUTTON_STEP
	_ledger_btn = UI.button("장부", Vector2(x, 1), _toggle_ledger, self)
	_ledger_btn.add_theme_font_size_override("font_size", 9)
	_ledger_btn.focus_mode = FOCUS_NONE
	x += BUTTON_STEP
	_sleep_btn = UI.button("잠자기", Vector2(x, 1), _on_sleep, self)
	_sleep_btn.add_theme_font_size_override("font_size", 9)
	_pause_btn = UI.button("∥", Vector2(x + BUTTON_STEP, 1), _toggle_pause, self)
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
	_sleep_btn.disabled = locked or not Clock.can_sleep()


func _toggle_ledger() -> void:
	_ledger = GameWindow.toggle(_ledger, LedgerWindow.new, self)


## 방을 옮길 때 main이 부른다.
func close_ledger() -> void:
	if GameWindow.is_open(_ledger):
		_ledger.close()


func _on_sleep() -> void:
	Clock.sleep()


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
