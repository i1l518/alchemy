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
	setup("장부", RECT, "의뢰서에 물약을 끌어다 놓아 납품")


func _build() -> void:
	_requests = Control.new()
	_requests.position = Vector2(8, CONTENT_Y)
	_requests.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_requests)
	_debt = UI.label("", Vector2(DEBT_X, CONTENT_Y + 2), self)
	var x := DEBT_X
	for pair in REPAY:
		var b := UI.button(pair[0], Vector2(x, CONTENT_Y + 48), DebtSystem.repay.bind(pair[1]), self, "SmallButton")
		b.focus_mode = FOCUS_NONE   # 하루 결과 창 뒤에서 키보드로 눌리지 않게
		x += 54
	UI.label("가진 물약", Vector2(8, GRID_Y - 15), self, "TitleLabel")
	var grid := ItemGrid.new()
	grid.filter = func(it): return it["kind"] == "potion"
	grid.columns = 11
	grid.position = Vector2(8, GRID_Y)
	grid.size = Vector2(RECT.size.x - 16, RECT.size.y - GRID_Y - 8)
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
	_debt.text = "빚 %d\n%s\n소지금 %d" % [Game.debt, DebtSystem.due_text(Clock.day), Game.gold]
	for child in _requests.get_children():
		child.queue_free()
	if Game.active_requests.is_empty():
		UI.label("받은 의뢰가 없다.", Vector2(0, 4), _requests, "MutedLabel")
	## 의뢰는 앞 의뢰를 끝내야 다음이 오므로 한 번에 1장뿐이다.
	for r in Game.active_requests:
		_add_card(DB.custom_requests[r["id"]])


func _add_card(data: Dictionary) -> void:
	var card := UI.drop_zone(Rect2(Vector2.ZERO, CARD_SIZE),
		func(it, _src): return it["kind"] == "potion",
		func(it, _src): CustomRequests.deliver(it, data["id"]),
		_requests)
	var l := UI.label("", Vector2(6, 5), card)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.size = CARD_SIZE - Vector2(12, 8)
	l.text = "%s\n%s" % [data["client"], data["text"]]   # 너비를 정한 뒤에 넣어야 줄바꿈된다
