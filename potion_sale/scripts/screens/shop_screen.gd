extends Control
## 상점 화면. 종을 울리면 판매 칸 시작, 손님에게 물약을 끌어다 놓아 판다.
## 일반 손님은 증상을 말한다. 맞는 태그의 물약을 골라 준다 (틀리면 하루 끝에 항의).
## 서랍: 왼쪽 = 재료, 가운데 = 물약, 오른쪽 = 의뢰서·장부 / 레시피북.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const DRAWER_POS := {"left": Vector2(46, 310), "center": Vector2(244, 310), "right": Vector2(442, 310)}
const DRAWER_OPEN_OFFSET := Vector2(0, -4)
const CUSTOMER_RECT := Rect2(272, 122, 96, 128)
const BUBBLE_RECT := Rect2(130, 30, 380, 84)
const PANEL_RECT := Rect2(16, 228, 608, 78)

var queue: Array = []
var selling := false
var current: Dictionary = {}
var open_drawer := ""
var right_tab := "requests"     ## "requests" | "recipes"

var _drawers := {}
var _customer_zone: DropZone
var _customer_view: Control
var _bubble: Panel
var _bubble_text: Label
var _bubble_btn: Button
var _panel: Control


func _ready() -> void:
	UI.bg("res://art/bg/shop.png", Color(0.4, 0.3, 0.25), self)
	_customer_zone = UI.drop_zone(CUSTOMER_RECT, _accept_for_customer, _drop_on_customer, self)
	_customer_zone.self_modulate.a = 0.0
	_build_bubble()
	_build_drawers()
	var bell := Button.new()
	bell.flat = true
	bell.position = Vector2(572, 246)
	bell.size = Vector2(56, 44)
	bell.tooltip_text = "종을 울려 가게 열기 (1칸)"
	bell.pressed.connect(_start_sale)
	add_child(bell)
	_show_idle()


# ---------------- 판매 ----------------

func _show_idle() -> void:
	selling = false
	current = {}
	_set_customer_view({})
	lock_nav.emit(false)
	_bubble.visible = true
	_bubble_text.text = "오른쪽 종을 누르면 가게 문을 연다. (1칸)\n%s 손님 약 %d명 예상" % [
		Clock.slot_name(), Selling.customer_count(Clock.slot)]
	_bubble_btn.visible = false


func _start_sale() -> void:
	if selling:
		return
	if not Clock.can_spend(1):
		Game.notify("지금은 가게를 열 수 없다. (잠 잘 시간이 남아야 함)")
		return
	queue = Selling.build_queue()
	selling = true
	lock_nav.emit(true)
	if queue.is_empty():
		Game.notify("아무도 오지 않았다...")
	_next_customer()


func _next_customer() -> void:
	if queue.is_empty():
		_end_sale()
		return
	current = queue.pop_front()
	_set_customer_view(current)
	_bubble.visible = true
	_bubble_btn.visible = true
	if current["type"] == "request":
		var r: Dictionary = DB.custom_requests[current["id"]]
		_bubble_text.text = "[의뢰] %s\n\"%s\"" % [r["client"], r["text"]]
		_bubble_btn.text = "의뢰 받기"
	else:
		var c: Dictionary = DB.customers[current["id"]]
		_bubble_text.text = "%s  (남은 손님 %d)\n\"%s\"" % [c["name"], queue.size(), current["line"]]
		_bubble_btn.text = "돌려보내기"


func _on_bubble_button() -> void:
	if current.is_empty():
		return
	if current["type"] == "request":
		CustomRequests.accept(current["id"])
	else:
		Selling.send_away()
	_next_customer()


func _accept_for_customer(item: Dictionary, _src: String) -> bool:
	return selling and not current.is_empty() and current["type"] == "normal" and item["kind"] == "potion"


func _drop_on_customer(item: Dictionary, _src: String) -> void:
	var err := Selling.try_sell(item, current["id"])
	if err != "":
		Game.notify(err)
		return
	_next_customer()


func _end_sale() -> void:
	selling = false
	Game.notify("가게 문을 닫았다.")
	Clock.spend(1)
	if not Game.ended:
		_show_idle()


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
		b.tooltip_text = {"left": "재료 서랍", "center": "물약 서랍", "right": "의뢰서·장부·레시피북 서랍"}[id]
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
			_add_right_tabs()
			if right_tab == "recipes":
				_fill_recipe_panel()
			else:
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


func _add_right_tabs() -> void:
	var x := 300
	for pair in [["의뢰서·장부", "requests"], ["레시피북", "recipes"]]:
		var b := UI.button(pair[0], Vector2(x, 1), func():
			right_tab = pair[1]
			_reopen_drawer(), _panel)
		b.add_theme_font_size_override("font_size", 8)
		b.disabled = right_tab == pair[1]
		x += 72


## 레시피북: 아는 레시피의 재료와 태그.
func _fill_recipe_panel() -> void:
	UI.label("레시피북 (아는 레시피 %d개)" % Game.known_recipes.size(), Vector2(6, 2), 9, _panel)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(6, 18)
	scroll.size = Vector2(PANEL_RECT.size.x - 12, PANEL_RECT.size.y - 20)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	scroll.add_child(grid)
	for pid in Game.known_recipes:
		var p: Dictionary = DB.potions[pid]
		var parts: Array = p["recipe"].map(func(i): return DB.ingredients[i]["name"])
		var l := UI.label("%s = %s  [%s]" % [p["name"], " + ".join(parts), ", ".join(p["tags"])], Vector2.ZERO, 8)
		l.custom_minimum_size = Vector2(290, 0)
		grid.add_child(l)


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
