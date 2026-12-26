class_name HouseBoard
extends Control
## 집 배치도 판: 위쪽 단축키 칸 9개 + 4×4 격자 (집 배치 명세서 7장).
## 격자와 단축키 칸 사이로 끌기 때문에 그리기와 끌기를 한 노드에서 한다.
## - 방(또는 단축키 칸)을 클릭 → room_clicked (그 방으로 이동)
## - 방을 끌어 격자에 놓기 → 옮김. 단축키 칸에 놓기 → 그 숫자 키에 방을 정함
## - 단축키 칸의 방을 다른 칸에 놓기 → 바꿈, 칸 밖(격자 밖)에 놓기 → 빈칸
## - 우클릭 또는 R → 돌리기 (끄는 중이면 끄는 조각, 아니면 그 자리에서)
## 방 그림은 아직 없어서 색 칸으로 그린다.

signal room_clicked(room_id: String)
signal status(text: String)

const SLOT_SIZE := Vector2(38, 26)
const SLOT_STEP := 42.0
const SLOT_POS := Vector2(13, 4)
const GRID_POS := Vector2(96, 54)
const CELL := 52.0
const DRAG_START := 4.0
const SUN_COLOR := Color(1.0, 0.85, 0.35, 0.22)
const SUN_TEXT := Color(1.0, 0.85, 0.45)
const FLOOR_COLOR := Color(0.22, 0.18, 0.16)
const LINE_COLOR := Color(0.38, 0.32, 0.28)
const DOOR_COLOR := Color(0.95, 0.8, 0.45)
const OK_COLOR := Color(0.4, 0.9, 0.4, 0.55)
const BAD_COLOR := Color(0.95, 0.3, 0.3, 0.55)

var _press := {}   ## 누른 것 {"room", "from": "grid"|"slot", "slot", "index", "pos"}
var _drag := {}    ## 끄는 중 (_press + "rot")
var _mouse := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	tooltip_text = " "   # _get_tooltip이 불리게 비워 두지 않는다
	Game.changed.connect(queue_redraw)


# ---------------- 자리 ----------------

func slot_rect(i: int) -> Rect2:
	return Rect2(SLOT_POS + Vector2(i * SLOT_STEP, 0), SLOT_SIZE)


func slot_at(pos: Vector2) -> int:
	for i in HouseLayout.HOTKEY_SLOTS:
		if slot_rect(i).has_point(pos):
			return i
	return -1


func grid_rect() -> Rect2:
	return Rect2(GRID_POS, Vector2.ONE * CELL * HouseLayout.SIZE)


func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(GRID_POS + Vector2(c) * CELL, Vector2(CELL, CELL))


func cell_at(pos: Vector2) -> Vector2i:
	var v := (pos - GRID_POS) / CELL
	return Vector2i(floori(v.x), floori(v.y))


## 이 자리의 방 ("" = 없음).
func room_under(pos: Vector2) -> String:
	if not grid_rect().has_point(pos):
		return ""
	return HouseLayout.room_at(cell_at(pos))


func is_dragging() -> bool:
	return not _drag.is_empty()


## 끄는 조각을 지금 마우스 자리에 놓으면 왼쪽 위가 어디인가. 잡은 칸이 마우스 밑에 오게 한다.
func drag_origin() -> Vector2i:
	var grabbed: Vector2i = HouseLayout.shape(_drag["room"], _drag["rot"])[_drag["index"]]
	return cell_at(_mouse) - grabbed


# ---------------- 입력 ----------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		if not _press.is_empty() and _drag.is_empty() and _mouse.distance_to(_press["pos"]) > DRAG_START:
			_drag = _press.duplicate()
			_drag["rot"] = Game.house[_drag["room"]]["rot"]
		if is_dragging():
			queue_redraw()
	elif e is InputEventMouseButton:
		_mouse = e.position
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_on_press(e.position)
			else:
				_on_release(e.position)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			rotate_key()
			accept_event()


func _on_press(pos: Vector2) -> void:
	_press = {}
	var slot := slot_at(pos)
	if slot >= 0:
		var id := HouseLayout.hotkey_room(slot)
		if id != "":
			_press = {"room": id, "from": "slot", "slot": slot, "index": 0, "pos": pos}
		return
	var room := room_under(pos)
	if room != "":
		_press = {"room": room, "from": "grid", "slot": -1, "index": HouseLayout.cells_of(room).find(cell_at(pos)), "pos": pos}


func _on_release(pos: Vector2) -> void:
	if _press.is_empty():
		return
	if not is_dragging():
		var id: String = _press["room"]
		_press = {}
		room_clicked.emit(id)
		return
	_drop(pos)
	_press = {}
	_drag = {}
	queue_redraw()


func _drop(pos: Vector2) -> void:
	var room: String = _drag["room"]
	var slot := slot_at(pos)
	if slot >= 0:
		HouseLayout.set_hotkey(slot, room)
	elif _drag["from"] == "slot":
		if not grid_rect().has_point(pos):
			HouseLayout.clear_hotkey(_drag["slot"])
	elif grid_rect().has_point(pos):
		var err := HouseLayout.place(room, drag_origin(), _drag["rot"])
		if err != "":
			status.emit(err)


## 우클릭·R: 끄는 중이면 끄는 조각을, 아니면 마우스 밑 방을 그 자리에서 돌린다.
func rotate_key() -> void:
	if is_dragging():
		if _drag["from"] == "grid":
			_drag["rot"] += 1
			queue_redraw()
		return
	var room := room_under(_mouse)
	if room == "":
		return
	var err := HouseLayout.rotate_in_place(room)
	if err != "":
		status.emit(err)


func _get_tooltip(at: Vector2) -> String:
	if is_dragging():
		return ""
	var slot := slot_at(at)
	if slot >= 0:
		var id := HouseLayout.hotkey_room(slot)
		return "%d번 키: %s" % [slot + 1, DB.rooms[id]["name"] if id != "" else "비어 있음"]
	var room := room_under(at)
	if room == "":
		return ""
	return "\n".join(HouseLayout.room_lines(room))


# ---------------- 그리기 ----------------

static func room_color(id: String) -> Color:
	return Color.html(DB.rooms[id]["color"])


func _draw() -> void:
	var font := get_theme_default_font()
	for i in HouseLayout.HOTKEY_SLOTS:
		_draw_slot(i, font)
	draw_string(font, GRID_POS + Vector2(0, -6), "남쪽 · 햇빛 ▼", HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FONT_SIZE, SUN_TEXT)
	for y in HouseLayout.SIZE:
		for x in HouseLayout.SIZE:
			var r := cell_rect(Vector2i(x, y))
			draw_rect(r, FLOOR_COLOR)
			draw_rect(r, LINE_COLOR, false, 1.0)
	for id in Game.house:
		var col := room_color(id)
		if is_dragging() and _drag["from"] == "grid" and _drag["room"] == id:
			col.a = 0.35
		_draw_room(id, HouseLayout.cells_of(id), HouseLayout.door_of(id), col, font)
	for x in HouseLayout.SIZE:
		draw_rect(cell_rect(Vector2i(x, HouseLayout.SUN_ROW)), SUN_COLOR)
	if is_dragging():
		_draw_drag(font)


func _draw_slot(i: int, font: Font) -> void:
	var r := slot_rect(i)
	draw_rect(r, FLOOR_COLOR)
	draw_rect(r, LINE_COLOR, false, 1.0)
	draw_string(font, r.position + Vector2(3, 10), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FONT_SIZE, Color(0.8, 0.75, 0.6))
	var id := HouseLayout.hotkey_room(i)
	if id == "" or (is_dragging() and _drag["from"] == "slot" and _drag["slot"] == i):
		return
	_draw_tag(id, Rect2(r.position + Vector2(2, 11), Vector2(r.size.x - 4, 13)), font)


## 방 이름표 (단축키 칸, 끄는 중).
func _draw_tag(id: String, r: Rect2, font: Font) -> void:
	draw_rect(r, room_color(id))
	draw_string(font, r.position + Vector2(0, r.size.y - 3), DB.rooms[id]["name"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UITheme.FONT_SIZE, Color.WHITE)


func _draw_room(id: String, cells: Array, door: Variant, col: Color, font: Font) -> void:
	var center := Vector2.ZERO
	for c in cells:
		var r := cell_rect(c)
		draw_rect(r.grow(-2), col)
		# 같은 방 칸 사이 틈을 메워 한 조각으로 보이게 한다
		if cells.has(c + Vector2i.RIGHT):
			draw_rect(Rect2(r.position + Vector2(CELL - 2, 2), Vector2(4, CELL - 4)), col)
		if cells.has(c + Vector2i.DOWN):
			draw_rect(Rect2(r.position + Vector2(2, CELL - 2), Vector2(CELL - 4, 4)), col)
		center += r.get_center()
	center /= cells.size()
	if door != null:
		_draw_door(door, cells, col.a)
	var text_col := Color(1, 1, 1, col.a)
	draw_string(font, center + Vector2(-CELL, 4), DB.rooms[id]["name"], HORIZONTAL_ALIGNMENT_CENTER, CELL * 2, UITheme.FONT_SIZE, text_col)


## 문: 문 칸에서 집 바깥쪽(없으면 방 바깥쪽)을 향한 변에 짧은 막대.
func _draw_door(door: Vector2i, cells: Array, alpha: float) -> void:
	var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var side: Vector2i = Vector2i.ZERO
	for d in dirs:
		if not HouseLayout.inside(door + d):
			side = d
			break
	if side == Vector2i.ZERO:
		for d in dirs:
			if not cells.has(door + d):
				side = d
				break
	var r := cell_rect(door)
	var c := r.get_center() + Vector2(side) * (CELL / 2 - 3)
	var bar := Vector2(CELL * 0.4, 5) if side.y != 0 else Vector2(5, CELL * 0.4)
	var col := DOOR_COLOR
	col.a = alpha
	draw_rect(Rect2(c - bar / 2, bar), col)


func _draw_drag(font: Font) -> void:
	var room: String = _drag["room"]
	if _drag["from"] == "grid" and grid_rect().has_point(_mouse):
		var origin := drag_origin()
		var ok := HouseLayout.edit_block_reason() == "" and HouseLayout.check_place(room, origin, _drag["rot"]) == ""
		var cells := HouseLayout.cells_at(room, origin, _drag["rot"])
		_draw_room(room, cells, HouseLayout.door_at(room, origin, _drag["rot"]), OK_COLOR if ok else BAD_COLOR, font)
		return
	_draw_tag(room, Rect2(_mouse - Vector2(20, 8), Vector2(40, 15)), font)
