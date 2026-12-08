extends Control
## 가게 카운터: 영업 중에 손님이 오고, 물약을 손님에게 끌어다 준다.
## 일반 손님은 기다리다 떠나고, 커스텀 의뢰는 해결할 때까지 남는다.

const COUNTER_SIZE := 3

var is_open := false
var customers: Array = []          # 자리마다 손님 Dictionary 또는 null. left = 남은 실제 초
var request: Dictionary = {}       # 지금 받은 커스텀 의뢰

var _spawn_left := 2.0
var _cards: Array[DropSlot] = []
var _request_slot: DropSlot
var _open_button: Button
var _shelf: HFlowContainer


func _ready() -> void:
	var box := UI.screen_layout(self, "가게 카운터")

	_open_button = UI.button("영업 시작", toggle_open)
	_open_button.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 8)
	add_child(_open_button)

	UI.caption(box, "손님 (원하는 물약을 끌어다 주세요)")
	var counter := HBoxContainer.new()
	counter.add_theme_constant_override("separation", 6)
	box.add_child(counter)
	for i in COUNTER_SIZE:
		customers.append(null)
		var card := UI.slot("", [])
		card.custom_minimum_size = Vector2(120, 60)
		card.item_dropped.connect(_on_sell.bind(i))
		counter.add_child(card)
		_cards.append(card)

	UI.caption(box, "커스텀 의뢰 (사연을 듣고 알맞은 물약을 골라 주세요)")
	_request_slot = UI.slot("", [])
	_request_slot.use_wrap(420)
	_request_slot.item_dropped.connect(_on_fulfill)
	box.add_child(_request_slot)

	UI.caption(box, "선반 (마우스를 올리면 태그와 가격)")
	_shelf = UI.flow(box)

	Game.inventory_changed.connect(_refresh_shelf)
	Game.expedition_changed.connect(_on_expedition_changed)
	Game.slept.connect(_on_slept)
	_refresh_shelf()
	_refresh_counter()


## 주인공이 던전으로 떠나면 가게 문을 닫는다.
func _on_expedition_changed() -> void:
	if Game.is_away() and is_open:
		toggle_open()


func _on_slept() -> void:
	if is_open:
		toggle_open()


func toggle_open() -> void:
	if not is_open and Game.is_away():
		Game.post("주인공이 던전에 가 있어서 가게를 열 수 없다.")
		return
	is_open = not is_open
	_open_button.text = "영업 종료" if is_open else "영업 시작"
	if is_open:
		Game.post("가게 문을 열었다.")
	else:
		for i in customers.size():
			customers[i] = null
		Game.post("가게 문을 닫았다. 기다리던 손님들이 돌아갔다.")
	_refresh_counter()


func _process(_delta: float) -> void:
	if not is_open:
		return

	var delta_game := Game.dt
	Game.add_fatigue(delta_game / Game.GAME_HOUR_SECONDS * Game.SHOP_FATIGUE_PER_HOUR)
	_spawn_left -= delta_game * DB.PHASE_TRAFFIC[Game.phase()]
	if _spawn_left <= 0:
		_spawn_left = randf_range(0.6, 1.2) * Game.GAME_HOUR_SECONDS
		_spawn_customer()

	for i in customers.size():
		var c = customers[i]
		if c == null:
			continue
		c.left -= delta_game
		if c.left <= 0:
			customers[i] = null
			Game.post("%s이(가) 기다리다 돌아갔다." % c.name)
	_refresh_counter()


func _spawn_customer() -> void:
	var open_requests := DB.CUSTOM_REQUESTS.filter(
		func(r: Dictionary) -> bool: return not Game.solved_requests.has(r.id))
	if request.is_empty() and not open_requests.is_empty() and randf() < DB.CUSTOM_CHANCE:
		request = open_requests.pick_random()
		Game.post("%s이(가) 사연이 있는 듯한 얼굴로 들어왔다." % request.name)
		return

	var seat := customers.find(null)
	if seat == -1:
		return
	var c: Dictionary = _pick_customer().duplicate()
	c.left = DB.CUSTOMER_PATIENCE_HOURS * Game.GAME_HOUR_SECONDS
	customers[seat] = c


## 지금 시간대에 주로 오는 손님이 더 자주 뽑힌다.
func _pick_customer() -> Dictionary:
	var weights: Array[float] = []
	for c in DB.CUSTOMERS:
		var fits: bool = c.time == "any" or c.time == Game.phase()
		weights.append(DB.CUSTOMER_TIME_WEIGHT if fits else 1.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return DB.CUSTOMERS[rng.rand_weighted(weights)]


func _on_sell(data: Dictionary, seat: int) -> void:
	if customers[seat] != null and Game.sell(customers[seat], data.id):
		customers[seat] = null
		_refresh_counter()


func _on_fulfill(data: Dictionary) -> void:
	if not request.is_empty() and Game.fulfill(request, data.id):
		request = {}
		_refresh_counter()


func _refresh_counter() -> void:
	for i in customers.size():
		var card := _cards[i]
		var c = customers[i]
		if c == null:
			card.slot_name = "빈 자리"
			card.accepts = []
			card.set_detail("")
			continue
		card.slot_name = c.name
		card.accepts = ["potion"]
		var want: String = DB.POTIONS[c.want].name
		if c.min_q > 0:
			want += " (Q%d+)" % c.min_q
		card.set_detail("%s\n%d초" % [want, ceili(c.left)])

	if request.is_empty():
		_request_slot.slot_name = "받은 의뢰 없음"
		_request_slot.accepts = []
		_request_slot.set_detail("")
	else:
		_request_slot.slot_name = request.name
		_request_slot.accepts = ["potion"]
		_request_slot.set_detail("\"%s\"" % request.story)


func _refresh_shelf() -> void:
	UI.clear(_shelf)
	for g in Game.potion_groups():
		var p: Dictionary = DB.POTIONS[g.id]
		var it := UI.item("potion", g.id, p.name, p.color)
		it.subtitle = "x%d Q%d" % [g.count, g.best]
		it.tooltip_text = "%s %s\n최고 품질 가격 %d gold" % [p.name, DB.tags_text(g.id), Game.potion_price(g.id, g.best)]
		_shelf.add_child(it)
