extends Node
## 집 배치 테스트 (집 배치 명세서.md). 실행: godot --headless --path . res://tests/house_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	DB.balance["informant"]["chance_max"] = 0.0   # 정보 상인이 우연히 와서 손님 수가 달라지지 않게
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	_test_start_layout()
	_test_rules()
	_test_sun_and_links()
	_test_drying()
	_test_hotkeys()
	await _test_navigation(main)
	await _test_board(main)
	print("HOUSE DONE, fails=", fails)
	get_tree().quit(fails)


## 시작 배치: 상점은 햇빛 3칸이고 아무 방과도 안 붙음, 작업실·침실은 붙음.
func _test_start_layout() -> void:
	var used := 0
	for id in Game.house:
		check(HouseLayout.check_place(id, HouseLayout.origin_of(id), Game.house[id]["rot"]) == "", "start: %s valid" % id)
		used += HouseLayout.cells_of(id).size()
	check(used == 12, "3 rooms = 12 cells")
	check(HouseLayout.sun_cells("shop") == 3 and HouseLayout.sun_cells("workshop") == 0 and HouseLayout.sun_cells("bedroom") == 0, "start sun cells")
	var links := HouseLayout.active_links().map(func(l): return l["id"])
	check(links == ["night_work"], "start links: %s" % [links])
	check(is_equal_approx(HouseLayout.dry_speed(), 1.0) and HouseLayout.sleep_minutes() == 480 and HouseLayout.extra_customers() == 0, "start effects")
	check(HouseLayout.manual_count(20) == 16 and HouseLayout.manual_count(4) == 4 and HouseLayout.manual_count(3) == 3, "manual ×0.8 round up, min 3")


func _test_rules() -> void:
	# 네 번 돌리면 제자리
	for id in DB.rooms:
		check(HouseLayout.shape(id, 4) == HouseLayout.shape(id, 0), "%s rot 4 = rot 0" % id)
	# 시작 빈칸: (0,0) (1,1) (3,1) (2,2)
	check(HouseLayout.check_place("bedroom", Vector2i(3, 3), 0) != "", "out of house")
	check(HouseLayout.check_place("bedroom", Vector2i(2, 1), 0) != "", "overlap rejected")
	# 상점 문이 안쪽(2,2)에 오면 안 됨: 바닥 쪽으로 내려 놓기
	Game.house = {"shop": {"x": 1, "y": 2, "rot": 0}, "workshop": {"x": 0, "y": 0, "rot": 1}, "bedroom": {"x": 1, "y": 0, "rot": 0}}
	check("문" in HouseLayout.check_place("shop", Vector2i(1, 2), 0), "door must touch outside")
	Game.house = HouseLayout.start_layout()
	# 돌리기: 침실 rot3 → rot0, (1,1)이 비어 있어 된다
	check(HouseLayout.rotate_in_place("bedroom") == "" and Game.house["bedroom"]["rot"] == 0, "rotate bedroom in place")
	check(HouseLayout.rotate_in_place("workshop") != "", "workshop can't rotate (no room)")
	Game.house = HouseLayout.start_layout()
	# 영업·탐험 중에는 못 옮김
	Selling.shop_open = true
	check(HouseLayout.rotate_in_place("bedroom") != "" and Game.house["bedroom"]["rot"] == 3, "no edit while shop open")
	Selling.shop_open = false
	Clock.exploring = true
	check(HouseLayout.edit_block_reason() != "", "no edit while exploring")
	Clock.exploring = false


## 배치 B: 작업실 맨 위 줄 4칸, 침실이 작업실·상점과 붙음.
## 배치 C: 상점·작업실 붙음, 침실 햇빛 1칸 + 상점과 붙음.
const LAYOUT_B := {"workshop": {"x": 0, "y": 0, "rot": 1}, "shop": {"x": 1, "y": 2, "rot": 2}, "bedroom": {"x": 1, "y": 1, "rot": 0}}
const LAYOUT_C := {"shop": {"x": 0, "y": 0, "rot": 0}, "workshop": {"x": 0, "y": 2, "rot": 1}, "bedroom": {"x": 2, "y": 0, "rot": 2}}


func _use(layout: Dictionary) -> void:
	Game.house = layout.duplicate(true)
	for id in Game.house:
		check(HouseLayout.check_place(id, HouseLayout.origin_of(id), Game.house[id]["rot"]) == "", "test layout: %s valid" % id)


func _test_sun_and_links() -> void:
	_use(LAYOUT_B)
	check(HouseLayout.sun_cells("workshop") == 4, "B: workshop 4 sun")
	check(is_equal_approx(HouseLayout.dry_speed(), 1.0 / 0.6), "B: dry -40%")
	check(HouseLayout.sleep_minutes() == 540, "B: noisy +1h = 9h")
	check(HouseLayout.extra_customers() == 0, "B: no smell")
	_use(LAYOUT_C)
	var base := roundi(Selling.base_customers(Clock.slot) * Selling.fame_multiplier())
	check(HouseLayout.extra_customers() == 1 and Selling.expected_customers() == maxi(base + 1, 1), "C: smell +1 customer")
	check(HouseLayout.sleep_minutes() == 480 - 15 + 60, "C: bedroom 1 sun -15m, noisy +1h")
	var lines := HouseLayout.room_lines("bedroom")
	check(lines.size() == 4 and "햇빛 1칸" in lines[1], "bedroom tooltip lines: %s" % [lines])
	check(not "\n".join(HouseLayout.room_lines("shop")).contains("햇빛"), "bad customer effect hidden")
	Game.house = HouseLayout.start_layout()


## 햇빛은 작업실이 햇빛 칸에 있는 동안만 빠르게 한다.
func _test_drying() -> void:
	var saved := Game.drying.duplicate()
	Game.drying.clear()
	_use(LAYOUT_B)
	var moss: Dictionary = Game.make_ingredient("moon_moss", 50)
	Game.add_item(moss)
	Preprocess.start_drying([moss])
	var b: Dictionary = Game.drying[0]
	check(Preprocess.minutes_left(b) == 288, "8h × 0.6 = 4h48m: %d" % Preprocess.minutes_left(b))
	Clock.advance(120)
	check(is_equal_approx(b["work_left"], 280.0), "2h in sun = 200m dried: %s" % b["work_left"])
	Game.house = HouseLayout.start_layout()
	check(Preprocess.minutes_left(b) == 280, "moved out of sun: 280m left")
	Clock.advance(279)
	check(not moss["processed"], "not dry 1m early")
	Clock.advance(1)
	check(moss["processed"] and Game.drying.is_empty(), "dried")
	Game.remove_item(moss)
	Game.drying = saved


func _test_hotkeys() -> void:
	check(Game.hotkeys.slice(0, 3) == ["shop", "workshop", "bedroom"] and Game.hotkeys.size() == 9, "start hotkeys")
	HouseLayout.set_hotkey(4, "shop")
	check(Game.hotkeys[0] == "" and Game.hotkeys[4] == "shop", "one room one slot")
	HouseLayout.set_hotkey(1, "shop")
	check(Game.hotkeys[1] == "shop" and Game.hotkeys[4] == "workshop", "swap with occupied slot")
	HouseLayout.clear_hotkey(4)
	check(Game.hotkeys[4] == "" and HouseLayout.hotkey_of("workshop") == -1, "clear slot")
	Game.hotkeys = HouseLayout.start_hotkeys()


func _key(hud: Node, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	hud._unhandled_key_input(e)


func _test_navigation(main: Node) -> void:
	var hud: HUD = main.hud
	main.show_screen("shop")
	await get_tree().process_frame
	_key(hud, KEY_2)
	await get_tree().process_frame
	check(main.current_id == "workshop", "key 2 → workshop")
	var screen: Node = main.current
	_key(hud, KEY_2)
	check(main.current == screen, "same room key does not reload")
	_key(hud, KEY_9)
	check(main.current_id == "workshop", "empty slot does nothing")
	hud.set_locked(true)
	_key(hud, KEY_3)
	check(main.current_id == "workshop", "locked: no move")
	_key(hud, KEY_M)
	check(GameWindow.is_open(hud._house), "M opens house even when locked")
	hud._house.room_chosen.emit("bedroom")
	check(main.current_id == "workshop", "locked: house click no move")
	hud.set_locked(false)
	hud._house.room_chosen.emit("bedroom")
	await get_tree().process_frame
	check(main.current_id == "bedroom" and not GameWindow.is_open(hud._house), "house click → bedroom, window closed")
	_key(hud, KEY_M)
	_key(hud, KEY_M)
	check(not GameWindow.is_open(hud._house), "M toggles")


func _press(board: HouseBoard, pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.button_index = button
	e.pressed = pressed
	board._gui_input(e)


func _move(board: HouseBoard, pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	board._gui_input(e)


func _cell(board: HouseBoard, x: int, y: int) -> Vector2:
	return board.cell_rect(Vector2i(x, y)).get_center()


func _test_board(main: Node) -> void:
	var hud: HUD = main.hud
	hud.toggle_house()
	await get_tree().process_frame
	var board: HouseBoard = hud._house.board
	# 침실(시작: (0,2) (0,1) (1,2))을 (0,2)를 잡고 (0,1)에 놓기 → 왼쪽 위 (0,0)
	_press(board, _cell(board, 0, 2), true)
	_move(board, _cell(board, 0, 2) + Vector2(10, 0))
	_move(board, _cell(board, 0, 1))
	check(board.is_dragging(), "drag started")
	_press(board, _cell(board, 0, 1), false)
	check(Game.house["bedroom"]["x"] == 0 and Game.house["bedroom"]["y"] == 0, "bedroom dragged to (0,0): %s" % Game.house["bedroom"])
	# 놓을 수 없는 곳 → 그대로, 이유 표시
	_press(board, _cell(board, 0, 0), true)
	_move(board, _cell(board, 3, 3))
	_press(board, _cell(board, 3, 3), false)
	check(Game.house["bedroom"]["y"] == 0 and hud._house._status.text != HouseWindow.HELP, "bad drop: stays, reason shown")
	# 끄는 중 우클릭으로 돌리기
	Game.house = HouseLayout.start_layout()
	_press(board, _cell(board, 0, 2), true)
	_move(board, _cell(board, 1, 1))
	_press(board, _cell(board, 1, 1), true, MOUSE_BUTTON_RIGHT)
	check(board._drag["rot"] == 4, "right click rotates dragged piece")
	_press(board, _cell(board, 0, 2) + Vector2(400, 0), false)   # 판 밖에 놓기 → 취소
	check(Game.house["bedroom"] == {"x": 0, "y": 1, "rot": 3}, "drop outside grid: unchanged")
	# 격자의 방 → 단축키 칸 5
	_press(board, _cell(board, 0, 3), true)
	_move(board, board.slot_rect(4).get_center())
	_press(board, board.slot_rect(4).get_center(), false)
	check(Game.hotkeys[4] == "workshop" and Game.hotkeys[1] == "", "grid room → slot 5")
	# 단축키 칸에서 밖으로 → 빈칸
	_press(board, board.slot_rect(4).get_center(), true)
	_move(board, Vector2(5, 250))
	_press(board, Vector2(5, 250), false)
	check(Game.hotkeys[4] == "", "slot dragged out: cleared")
	Game.hotkeys = HouseLayout.start_hotkeys()
	# 영업 중: 방은 못 옮김
	Selling.shop_open = true
	_press(board, _cell(board, 0, 2), true)
	_move(board, _cell(board, 0, 1))
	_press(board, _cell(board, 0, 1), false)
	check(Game.house["bedroom"]["y"] == 1, "shop open: no move")
	Selling.shop_open = false
	# 클릭 → 그 방으로
	_press(board, _cell(board, 2, 0), true)
	_press(board, _cell(board, 2, 0), false)
	await get_tree().process_frame
	check(main.current_id == "shop", "click shop → shop")
	Game.house = HouseLayout.start_layout()
