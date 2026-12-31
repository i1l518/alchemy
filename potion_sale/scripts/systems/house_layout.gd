class_name HouseLayout
## 집 배치. 집 배치 명세서.md (v1.0)
## 4×4 격자. 맨 위 줄(y = 0)이 남쪽 햇빛 칸이다. 방은 테트리스 조각이고 90도씩 돌린다.
## 배치 상태: Game.house = {방 id: {"x", "y", "rot"}} (조각의 왼쪽 위 기준). 방은 전부 집 안에 있다.
## 단축키 칸: Game.hotkeys = 9칸, 방 id 또는 "". 칸 i는 숫자 키 i + 1.
## 효과는 data/rooms.tres(햇빛, 칸당)와 data/room_links.tres(인접 짝)에서 읽는다.

const SIZE := 4
const SUN_ROW := 0
const HOTKEY_SLOTS := 9
const MIN_MANUAL := 3   ## 최고 등급 도구도 이만큼은 조작한다
const MULTIPLY := ["manual_count"]   ## 곱하는 효과. 나머지는 더한다
const HIDDEN := ["bad_customers"]    ## 아직 작동하지 않는 효과: 화면에 안 보인다 (나쁜 손님이 생기면 뺀다)
const MIN_DRY_FACTOR := 0.1
const MIN_SLEEP := 60


# ---------------- 시작 ----------------

static func start_layout() -> Dictionary:
	var out := {}
	for id in DB.rooms:
		var s: Array = DB.rooms[id]["start"]
		out[id] = {"x": s[0], "y": s[1], "rot": s[2]}
	return out


static func start_hotkeys() -> Array:
	var out := ["shop", "workshop", "bedroom"]
	out.resize(HOTKEY_SLOTS)
	for i in HOTKEY_SLOTS:
		if out[i] == null:
			out[i] = ""
	return out


# ---------------- 모양 ----------------

## 회전한 모양. 칸 순서는 데이터 순서 그대로라서 문 칸 번호가 유지된다.
static func shape(room_id: String, rot: int) -> Array:
	var cells: Array = []
	for c in DB.rooms[room_id]["cells"]:
		var v := Vector2i(c[0], c[1])
		for i in posmod(rot, 4):
			v = Vector2i(-v.y, v.x)   # 시계 방향 90도 (y가 아래로)
		cells.append(v)
	var min_x := 99
	var min_y := 99
	for v in cells:
		min_x = mini(min_x, v.x)
		min_y = mini(min_y, v.y)
	return cells.map(func(v): return v - Vector2i(min_x, min_y))


static func cells_at(room_id: String, origin: Vector2i, rot: int) -> Array:
	return shape(room_id, rot).map(func(v): return v + origin)


static func origin_of(room_id: String) -> Vector2i:
	var p: Dictionary = Game.house[room_id]
	return Vector2i(p["x"], p["y"])


static func cells_of(room_id: String) -> Array:
	return cells_at(room_id, origin_of(room_id), Game.house[room_id]["rot"])


## 문 칸 (없으면 null).
static func door_at(room_id: String, origin: Vector2i, rot: int) -> Variant:
	var i: int = DB.rooms[room_id]["door"]
	if i < 0:
		return null
	return cells_at(room_id, origin, rot)[i]


static func door_of(room_id: String) -> Variant:
	return door_at(room_id, origin_of(room_id), Game.house[room_id]["rot"])


static func on_edge(c: Vector2i) -> bool:
	return c.x == 0 or c.y == 0 or c.x == SIZE - 1 or c.y == SIZE - 1


static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE and c.y < SIZE


## 이 칸에 있는 방 (없으면 "").
static func room_at(c: Vector2i) -> String:
	for id in Game.house:
		if cells_of(id).has(c):
			return id
	return ""


# ---------------- 놓기 ----------------

## 배치를 바꿀 수 없으면 이유.
static func edit_block_reason() -> String:
	if Selling.shop_open:
		return "영업 중에는 방을 옮길 수 없다."
	if Clock.exploring:
		return "탐험 중에는 방을 옮길 수 없다."
	if Game.ended:
		return "게임이 끝났다."
	return ""


## 이 자리에 놓을 수 없으면 이유. 자기 자신이 있던 칸은 비어 있다고 본다.
static func check_place(room_id: String, origin: Vector2i, rot: int) -> String:
	for c in cells_at(room_id, origin, rot):
		if not inside(c):
			return "집 밖으로 나간다."
		var other := room_at(c)
		if other != "" and other != room_id:
			return "%s과(와) 겹친다." % DB.rooms[other]["name"]
	var door: Variant = door_at(room_id, origin, rot)
	if door != null and not on_edge(door):
		return "%s 문은 집 바깥쪽에 닿아야 한다." % DB.rooms[room_id]["name"]
	return ""


## 놓는다. 못 놓으면 이유 (배치는 그대로).
static func place(room_id: String, origin: Vector2i, rot: int) -> String:
	var err := edit_block_reason()
	if err == "":
		err = check_place(room_id, origin, rot)
	if err != "":
		return err
	Game.house[room_id] = {"x": origin.x, "y": origin.y, "rot": posmod(rot, 4)}
	Game.changed.emit()
	return ""


## 제자리에서 돌린다. 모양의 왼쪽 위를 그대로 둔다.
static func rotate_in_place(room_id: String) -> String:
	return place(room_id, origin_of(room_id), Game.house[room_id]["rot"] + 1)


# ---------------- 효과 ----------------

static func sun_cells(room_id: String) -> int:
	return cells_of(room_id).filter(func(c): return c.y == SUN_ROW).size()


## 변을 맞댄 칸이 하나라도 있나. 꼭짓점만 닿으면 아니다.
static func adjacent(a: String, b: String) -> bool:
	var cb := cells_of(b)
	for c in cells_of(a):
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if cb.has(c + d):
				return true
	return false


## 지금 붙어 있는 인접 짝 (같은 짝은 한 번).
static func active_links() -> Array:
	return DB.room_links.values().filter(func(l): return adjacent(l["rooms"][0], l["rooms"][1]))


## 효과 합계. 곱하는 효과는 1에서 시작한다.
static func effect(key: String) -> float:
	var mult := MULTIPLY.has(key)
	var total := 1.0 if mult else 0.0
	for id in Game.house:
		var sun: Dictionary = DB.rooms[id]["sun"]
		if sun.has(key):
			total += float(sun[key]) * sun_cells(id)
	for l in active_links():
		if l["effects"].has(key):
			var v := float(l["effects"][key])
			total = total * v if mult else total + v
	return total


## 건조 속도. 건조 시간 -10%/칸이면 속도 = 1 ÷ 0.9.
static func dry_speed() -> float:
	return 1.0 / maxf(MIN_DRY_FACTOR, 1.0 + effect("dry_time"))


## 절구·칼·냄비 횟수. 올림, 최소 3 (전처리 명세서 3-0).
static func manual_count(base: int) -> int:
	return maxi(MIN_MANUAL, ceili(base * effect("manual_count") - 0.0001))


static func sleep_minutes() -> int:
	return maxi(MIN_SLEEP, Clock.SLEEP_MINUTES + roundi(effect("sleep_minutes")))


static func extra_customers() -> int:
	return roundi(effect("customers"))


static func effect_text(key: String, value: float) -> String:
	match key:
		"dry_time":
			return "건조 시간 %+d%%" % roundi(value * 100)
		"sleep_minutes":
			return "잠 %s%s" % ["+" if value >= 0 else "-", Clock.duration_text(absi(roundi(value)))]
		"manual_count":
			return "절구·칼·냄비 횟수 ×%s" % str(value)
		"customers":
			return "영업 손님 %+d명" % roundi(value)
	return "%s %s" % [key, str(value)]


## 방에 마우스를 올렸을 때 보여 줄 줄들.
static func room_lines(room_id: String) -> Array:
	var lines := [DB.rooms[room_id]["name"]]
	var n := sun_cells(room_id)
	var sun: Dictionary = DB.rooms[room_id]["sun"]
	for key in sun:
		if HIDDEN.has(key) or n == 0:
			continue
		lines.append("햇빛 %d칸: %s" % [n, effect_text(key, float(sun[key]) * n)])
	for l in active_links():
		if not l["rooms"].has(room_id):
			continue
		var other: String = l["rooms"][1] if l["rooms"][0] == room_id else l["rooms"][0]
		for key in l["effects"]:
			lines.append("%s (%s): %s" % [l["name"], DB.rooms[other]["name"], effect_text(key, float(l["effects"][key]))])
	return lines


# ---------------- 단축키 칸 ----------------

static func hotkey_room(slot: int) -> String:
	return Game.hotkeys[slot] if slot >= 0 and slot < HOTKEY_SLOTS else ""


static func hotkey_of(room_id: String) -> int:
	return Game.hotkeys.find(room_id)


## 칸에 방을 놓는다. 한 방은 한 칸에만: 다른 칸에 있던 방이면 두 칸을 바꾼다.
static func set_hotkey(slot: int, room_id: String) -> void:
	var old := hotkey_of(room_id)
	if old == slot:
		return
	if old >= 0:
		Game.hotkeys[old] = Game.hotkeys[slot]
	Game.hotkeys[slot] = room_id
	Game.changed.emit()


static func clear_hotkey(slot: int) -> void:
	Game.hotkeys[slot] = ""
	Game.changed.emit()
