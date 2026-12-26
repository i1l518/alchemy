extends Node
## 상점 화면 테스트 (상점 화면·빛 명세서). 실행: godot --headless --path . res://tests/shop_test.tscn

var fails := 0
var main: Node


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	DB.balance["informant"]["chance_max"] = 0.0   # 정보 상인이 우연히 와서 손님 수가 달라지지 않게
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	_test_light_table()
	_test_layers()
	_test_windows()
	await _test_normal_session()
	await _test_dawn_awake()
	await _test_dawn_asleep()
	print("SHOP DONE, fails=", fails)
	get_tree().quit(fails)


func _light(minute: float, sun: float, sunset: float, night: float, outside: String, lamp: bool) -> void:
	var s := ShopLightTable.sample(minute)
	check(is_equal_approx(s["sun"], sun) and is_equal_approx(s["sunset"], sunset) and is_equal_approx(s["night"], night)
		and s["outside"] == outside and s["lamp_on"] == lamp, "light at %d: %s" % [minute, s])


func _test_light_table() -> void:
	for row in ShopLightTable.ROWS.slice(0, -1):
		_light(row[0], row[1], row[2], row[3], row[4], row[3] > ShopLightTable.LAMP_NIGHT)
	_light(8 * 60 + 30, 0.6, 0.0, 0.0, "day", false)       # 07:00과 10:00의 가운데
	_light(19 * 60 + 15, 0.0, 0.45, 0.625, "sunset", true)  # 18:30과 20:00의 가운데
	_light(24 * 60 + 12 * 60, 1.0, 0.0, 0.0, "day", false)  # 다음 날 12:00


func _test_layers() -> void:
	var shop: Control = main.current
	check(shop.door.sheets.size() == 6 and shop.light.sun_layers.size() == 4 and shop.light.sunset_layers.size() == 4
		and shop.light.night_layers.size() == 3, "scene layers connected")
	shop.light.show_at(12 * 60)
	check(is_equal_approx(shop.light.sun_layers[0].modulate.a, 1.0) and shop.light.lamp.frame == 0, "noon layers")
	shop.light.follow_clock()


func _test_windows() -> void:
	var shop: Control = main.current
	shop._toggle_potions()
	check(GameWindow.is_open(shop.potion_window), "potion window opens")
	main.hud._toggle_ledger()
	check(not GameWindow.is_open(shop.potion_window) and GameWindow.is_open(main.hud._ledger), "one window at a time")
	main.hud._toggle_ledger()
	check(not GameWindow.is_open(main.hud._ledger), "button closes ledger")


## 손님을 모두 돌려보내고 문을 닫을 수 있는 상태로 만든다.
func _open_and_serve() -> void:
	var shop: Control = main.current
	await shop._start_session()
	check(shop.door.sheets[0].frame == ShopDoor.FRAMES - 1, "door open")
	check(shop._bubble.visible == not Selling.current.is_empty(), "bubble only with customer")
	while not Selling.current.is_empty():
		shop._on_answered()
	check(Selling.can_close() and not shop._bubble.visible, "all served, bubble hidden")


## 하루가 끝나기 minutes 전으로 맞춘다.
func _go_before_dawn(minutes: int) -> void:
	var step := Clock.minutes_to_dawn() - minutes
	if step < 0:
		step += Clock.DAY_MINUTES
	Clock.advance(step)
	_close_results()


func _results() -> Array:
	return main.get_children().filter(func(c): return c is DayResult and not c.is_queued_for_deletion())


func _close_results() -> void:
	for r in _results():
		r.free()


func _test_normal_session() -> void:
	var shop: Control = main.current
	Clock.advance(6 * 60)   # 낮. 06:00을 안 넘긴다
	await _open_and_serve()
	var t0 := Clock.total_minutes
	shop._end_session()
	await _wait_clock(t0)
	check(shop._busy and shop.light.held and not Clock.is_running(), "light flows, input and clock stop")
	await shop.day_result_ready
	check(Clock.total_minutes == t0 + Selling.SESSION_MINUTES, "6h passed")
	check(shop.door.sheets[0].frame == 0 and not shop._busy and not shop.light.held, "door closed, flow done")
	check(_results().is_empty(), "no day result before dawn")


## 각성제를 마시고 06:00을 넘김 → 빛이 흐른 뒤에 하루 결과
func _test_dawn_awake() -> void:
	var shop: Control = main.current
	_go_before_dawn(3 * 60)
	Clock.stimulant_today = true
	await _open_and_serve()
	var t0 := Clock.total_minutes
	shop._end_session()
	await _wait_clock(t0)
	check(shop.light.held and _results().is_empty(), "awake: light first, no result yet")
	await shop.day_result_ready
	check(_results().size() == 1, "awake: day result after light")
	check(Clock.total_minutes == t0 + Selling.SESSION_MINUTES, "awake: only 6h")
	_close_results()


## 안 자고 06:00을 넘김 → 빛 흐름 없이 하루 결과가 바로
func _test_dawn_asleep() -> void:
	var shop: Control = main.current
	_go_before_dawn(3 * 60)
	Clock.slept_today = false
	Clock.stimulant_today = false
	await _open_and_serve()
	var t0 := Clock.total_minutes
	shop._end_session()
	await _wait_clock(t0)
	check(not shop.light.held and _results().size() == 1, "asleep: result at once, no light flow")
	check(Clock.total_minutes > t0 + Selling.SESSION_MINUTES, "asleep: slept 8h more")
	_close_results()


## 문이 닫히고 시계가 넘어갈 때까지 기다린다.
func _wait_clock(t0: int) -> void:
	while Clock.total_minutes == t0:
		await get_tree().process_frame
