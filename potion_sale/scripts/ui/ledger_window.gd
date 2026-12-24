class_name LedgerWindow
extends GameWindow
## 장부 창. 받은 의뢰에 물약을 끌어다 놓아 납품하고, 빚을 갚는다. 어느 방에서나 연다.

const RECT := Rect2(110, 60, 420, 206)
const CARD_SIZE := Vector2(250, 76)
const DEBT_X := 268.0
const GRID_Y := 118.0
const REPAY := [["10 갚기", 10], ["50 갚기", 50], ["전부", 999999]]

var _requests: Control
var _debt: Label
var _refresh_queued := false


func _init() -> void:
	setup("장부", RECT)


func _build() -> void:
	UI.label("의뢰서 (물약을 끌어다 놓아 납품)", Vector2(40, 3), 9, self)
	_requests = Control.new()
	_requests.position = Vector2(6, CONTENT_Y)
	_requests.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_requests)
	_debt = UI.label("", Vector2(DEBT_X, CONTENT_Y + 2), 9, self)
	var x := DEBT_X
	for pair in REPAY:
		var b := UI.button(pair[0], Vector2(x, CONTENT_Y + 36), DebtSystem.repay.bind(pair[1]), self)
		b.add_theme_font_size_override("font_size", 9)
		b.focus_mode = FOCUS_NONE   # 하루 결과 창 뒤에서 키보드로 눌리지 않게
		x += 50
	UI.label("가진 물약", Vector2(6, GRID_Y - 16), 9, self)
	var grid := ItemGrid.new()
	grid.filter = func(it): return it["kind"] == "potion"
	grid.columns = 11
	grid.position = Vector2(6, GRID_Y)
	grid.size = Vector2(RECT.size.x - 12, RECT.size.y - GRID_Y - 6)
	add_child(grid)
	Game.changed.connect(_queue_refresh)
	_refresh()


## 납품 한 번에 changed가 여러 번 오므로 프레임 끝에 한 번만 다시 그린다.
func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	_debt.text = "빚 %d\n소지금 %d" % [Game.debt, Game.gold]
	for child in _requests.get_children():
		child.queue_free()
	if Game.active_requests.is_empty():
		UI.label("받은 의뢰가 없다.", Vector2(0, 4), 9, _requests)
	## 의뢰는 앞 의뢰를 끝내야 다음이 오므로 한 번에 1장뿐이다.
	for r in Game.active_requests:
		_add_card(DB.custom_requests[r["id"]])


func _add_card(data: Dictionary) -> void:
	var card := UI.drop_zone(Rect2(Vector2.ZERO, CARD_SIZE),
		func(it, _src): return it["kind"] == "potion",
		func(it, _src): CustomRequests.deliver(it, data["id"]),
		_requests)
	var l := UI.label("", Vector2(4, 2), 9, card)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.size = CARD_SIZE - Vector2(8, 4)
	l.text = "%s\n%s" % [data["client"], data["text"]]   # 너비를 정한 뒤에 넣어야 줄바꿈된다
