extends Control
## 상점 화면. 종을 눌러 영업을 시작한다 (시간 명세서 5장, v0.3). 손님에게 물약을 끌어다 놓아 판다.
## 일반 손님은 증상을 말한다. 맞는 태그의 물약을 골라 준다 (틀리면 하루 끝에 항의).
## 왼쪽 위에 손님 수를 보여준다 (영업 전 예상, 영업 중 남은 수). 영업 중에는 방 이동·잠을 막는다 (lock_nav).
## 마지막 손님이 떠난 뒤 "영업 종료"를 누르면 6시간이 지난다.
## 서랍: 왼쪽 = 재료, 가운데 = 물약, 오른쪽 = 의뢰서·장부.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const DRAWER_POS := {"left": Vector2(46, 310), "center": Vector2(244, 310), "right": Vector2(442, 310)}
const DRAWER_OPEN_OFFSET := Vector2(0, -4)
const CUSTOMER_RECT := Rect2(272, 122, 96, 128)
const BUBBLE_RECT := Rect2(130, 30, 380, 84)
const PANEL_RECT := Rect2(16, 228, 608, 78)
const COUNT_RECT := Rect2(8, 62, 118, 16)   ## 왼쪽 위, 알림 기록 아래

var open_drawer := ""

var _drawers := {}
var _customer_zone: DropZone
var _customer_view: Control
var _bubble: Panel
var _bubble_text: Label
var _bubble_btn: Button
var _panel: Control
var _count_label: Label


func _ready() -> void:
	UI.bg("res://art/bg/shop.png", Color(0.4, 0.3, 0.25), self)
	_customer_zone = UI.drop_zone(CUSTOMER_RECT, _accept_for_customer, _drop_on_customer, self)
	_customer_zone.self_modulate.a = 0.0
	_build_count_label()
	_build_bubble()
	_build_drawers()
	var bell := Button.new()
	bell.flat = true
	bell.position = Vector2(572, 246)
	bell.size = Vector2(56, 44)
	bell.tooltip_text = "종: 영업 시작"
	bell.pressed.connect(_on_bell)
	add_child(bell)
	Game.shop_changed.connect(_show_counter)
	Game.changed.connect(_refresh_idle_text)
	Clock.time_changed.connect(_refresh_idle_text)
	_show_counter()


# ---------------- 판매 ----------------

## 영업 중에는 종이 아무것도 안 한다 (중간에 닫을 수 없음).
func _on_bell() -> void:
	if Selling.shop_open or Game.ended:
		return
	if Clock.would_faint_within(Selling.SESSION_MINUTES):
		ConfirmPopup.open(self, "아직 안 잤다. 영업이 끝나기 전에 날이 밝는다.\n영업을 마치면 그대로 쓰러져 잠든다.\n그래도 영업할까?",
			func(): Selling.open_shop(), func(): pass, "영업한다", "그만둔다")
		return
	Selling.open_shop()


func _show_counter() -> void:
	if not is_inside_tree():
		return
	lock_nav.emit(Selling.shop_open)
	_refresh_count()
	var c: Dictionary = Selling.current
	_set_customer_view(c)
	_bubble.visible = true
	if c.is_empty():
		_refresh_idle_text()
		return
	_bubble_btn.visible = true
	if c["type"] == "request":
		var r: Dictionary = DB.custom_requests[c["id"]]
		_bubble_text.text = "[의뢰] %s\n\"%s\"" % [r["client"], r["text"]]
		_bubble_btn.text = "의뢰 받기"
	else:
		var d: Dictionary = DB.customers[c["id"]]
		_bubble_text.text = "%s\n\"%s\"" % [d["name"], c["line"]]
		_bubble_btn.text = "돌려보내기"


## 왼쪽 위 손님 수: 영업 전 = 예상, 영업 중 = 남은 손님 (카운터 손님 제외).
func _refresh_count() -> void:
	if Selling.shop_open:
		_count_label.text = "남은 손님 %d명" % Selling.customers_left
	else:
		_count_label.text = "예상 손님 %d명" % Selling.expected_customers()


func _refresh_idle_text() -> void:
	if not is_inside_tree() or not Selling.current.is_empty():
		return
	_refresh_count()
	if Selling.can_close():
		_bubble_text.text = "손님이 모두 다녀갔다.\n영업 종료를 누르면 6시간이 지난다."
		_bubble_btn.text = "영업 종료"
		_bubble_btn.visible = true
		return
	_bubble_btn.visible = false
	_bubble_text.text = "오른쪽 종을 누르면 영업을 시작한다. (끝나면 6시간이 지난다)\n%s, 명성 %.1f: 손님 %d명이 올 것 같다." % [Clock.slot_name(), Game.fame, Selling.expected_customers()]


func _on_bubble_button() -> void:
	var c: Dictionary = Selling.current
	if c.is_empty():
		Selling.close_shop()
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


func _set_customer_view(c: Dictionary) -> void:
	if _customer_view:
		_customer_view.queue_free()
		_customer_view = null
	if c.is_empty():
		return
	var path := "res://art/customers/%s.png" % (c["id"] if c["type"] == "normal" else "request_" + c["id"])
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		_customer_view = t
	else:
		var box := ColorRect.new()
		box.color = ItemIcon.placeholder_color(c["id"]).darkened(0.2)
		box.size = CUSTOMER_RECT.size
		var name_text: String = DB.customers[c["id"]]["name"] if c["type"] == "normal" else DB.custom_requests[c["id"]]["client"]
		UI.label(name_text, Vector2(4, 4), 9, box)
		_customer_view = box
	_customer_view.position = CUSTOMER_RECT.position
	_customer_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_customer_view)
	move_child(_customer_view, _customer_zone.get_index())


func _build_count_label() -> void:
	_count_label = UI.label("", COUNT_RECT.position, 10, self)
	_count_label.size = COUNT_RECT.size
	_count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_count_label.add_theme_constant_override("outline_size", 4)
	_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_bubble() -> void:
	_bubble = UI.panel(BUBBLE_RECT, self)
	_bubble_text = UI.label("", Vector2(8, 6), 10, _bubble)
	_bubble_text.size = Vector2(BUBBLE_RECT.size.x - 16, 50)
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_btn = UI.button("", Vector2(BUBBLE_RECT.size.x - 90, BUBBLE_RECT.size.y - 26), _on_bubble_button, _bubble)


# ---------------- 서랍 ----------------

func _build_drawers() -> void:
	for id in DRAWER_POS:
		var b := TextureButton.new()
		b.texture_normal = load("res://art/ui/drawer_closed.png")
		b.position = DRAWER_POS[id]
		b.tooltip_text = {"left": "재료 서랍", "center": "물약 서랍", "right": "의뢰서·장부 서랍"}[id]
		b.pressed.connect(_toggle_drawer.bind(id))
		add_child(b)
		_drawers[id] = b


func _toggle_drawer(id: String) -> void:
	var target := "" if open_drawer == id else id
	for k in _drawers:
		var b: TextureButton = _drawers[k]
		var is_open: bool = k == target
		b.texture_normal = load("res://art/ui/drawer_open.png" if is_open else "res://art/ui/drawer_closed.png")
		b.position = DRAWER_POS[k] + (DRAWER_OPEN_OFFSET if is_open else Vector2.ZERO)
	open_drawer = target
	if _panel:
		_panel.queue_free()
		_panel = null
	if target == "":
		return
	_panel = UI.panel(PANEL_RECT, self)
	match target:
		"left":
			_fill_items_panel("재료", func(it): return it["kind"] == "ingredient")
		"center":
			_fill_items_panel("물약 (손님에게 끌어다 놓기)", func(it): return it["kind"] == "potion")
			_add_drink_zone()
		"right":
			_fill_ledger_panel()


func _fill_items_panel(title: String, filter: Callable) -> void:
	UI.label(title, Vector2(6, 2), 9, _panel)
	var grid := ItemGrid.new()
	grid.filter = filter
	grid.columns = 15
	grid.position = Vector2(6, 16)
	grid.size = Vector2(PANEL_RECT.size.x - 90, PANEL_RECT.size.y - 20)
	_panel.add_child(grid)


func _add_drink_zone() -> void:
	var z := UI.drop_zone(Rect2(PANEL_RECT.size.x - 78, 16, 72, 56),
		func(it, _s): return it["kind"] == "potion" and it["id"] == "stimulant",
		func(it, _s):
			if Clock.drink_stimulant():
				Game.remove_item(it),
		_panel)
	UI.label("각성제\n마시기", Vector2(14, 12), 9, z)


func _reopen_drawer() -> void:
	var id := open_drawer
	_toggle_drawer(id)
	_toggle_drawer(id)


func _fill_ledger_panel() -> void:
	UI.label("의뢰서 (물약을 끌어다 놓아 납품)", Vector2(6, 2), 9, _panel)
	var x := 6
	if Game.active_requests.is_empty():
		UI.label("받은 의뢰가 없다.", Vector2(6, 20), 9, _panel)
	for r in Game.active_requests:
		var data: Dictionary = DB.custom_requests[r["id"]]
		var card := UI.drop_zone(Rect2(x, 16, 140, 58),
			func(it, _s): return it["kind"] == "potion",
			func(it, _s):
				CustomRequests.deliver(it, data["id"])
				_reopen_drawer(),
			_panel)
		var l := UI.label("%s\n%s" % [data["client"], data["text"]], Vector2(4, 2), 8, card)
		l.size = Vector2(132, 54)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.clip_text = true
		x += 146
	var lx := PANEL_RECT.size.x - 150
	UI.label("장부: 빚 %d / 소지금 %d" % [Game.debt, Game.gold], Vector2(lx, 4), 9, _panel)
	for i in 3:
		var amount: int = [10, 50, 999999][i]
		var b := UI.button(["10 갚기", "50 갚기", "전부"][i], Vector2(lx + i * 48, 26), func():
			DebtSystem.repay(amount)
			_reopen_drawer(), _panel)
		b.add_theme_font_size_override("font_size", 9)
