extends Control
## 작업실 (수동). 재료를 칼·절구·냄비·건조대에 끌어다 놓고 개수를 고른다 (전처리 명세서 v0.4).
## 칼·절구·냄비는 조작 패널을 끝내면 완성, 건조대는 게임 시간이 지나면 완성. 물약 제조는 제조실에서.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const TOOL_RECTS := {
	"knife": Rect2(12, 140, 146, 88),
	"mortar": Rect2(166, 140, 146, 88),
	"pot": Rect2(320, 140, 146, 88),
	"dryer": Rect2(474, 140, 146, 88),
}
const ZONE_ALPHA := 0.55
const INVENTORY_RECT := Rect2(16, 232, 608, 120)

var _tool_labels := {}


func _ready() -> void:
	UI.bg("res://art/bg/workroom.png", Color(0.32, 0.22, 0.2), self)
	for tool in TOOL_RECTS:
		var z := UI.drop_zone(TOOL_RECTS[tool],
			func(it, src): return src == "inventory" and it["kind"] == "ingredient" and not it["processed"],
			func(it, _src): _on_drop(it, tool),
			self)
		z.self_modulate.a = ZONE_ALPHA
		_tool_labels[tool] = UI.label("", Vector2(4, 4), 9, z)
		_tool_labels[tool].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tool_labels[tool].size = TOOL_RECTS[tool].size - Vector2(8, 8)
	var inv := UI.panel(INVENTORY_RECT, self)
	UI.label("서랍 (흰 점 = 손질됨)", Vector2(6, 2), 9, inv)
	var grid := ItemGrid.new()
	grid.columns = 17
	grid.position = Vector2(6, 16)
	grid.size = INVENTORY_RECT.size - Vector2(12, 20)
	inv.add_child(grid)
	Game.changed.connect(_refresh)
	Clock.time_changed.connect(_refresh)
	_refresh()


func _on_drop(item: Dictionary, tool: String) -> void:
	var err := Preprocess.check(item, tool)
	if err != "":
		Game.notify(err)
		return
	var name: String = DB.ingredients[item["id"]]["name"]
	var maxv := Preprocess.max_input(item, tool)
	if tool == "dryer":
		if maxv < 1:
			Game.notify("건조대가 꽉 찼다.")
			return
		CountPopup.open(self, "%s 몇 개 널까?" % name, maxv,
			func(n): Preprocess.start_drying(Preprocess.pick(item, n)), 1,
			func(n): return "%d시간 뒤 %d개 (품질 %d)" % [int(Preprocess.tool_data(tool)["dry_minutes"]) / 60, n, Preprocess.result_quality(Preprocess.pick(item, n), tool)])
		return
	var minv := Preprocess.min_input(tool)
	if maxv < minv:
		Game.notify("%s은(는) %d개 이상 넣어야 1개가 나온다." % [Preprocess.tool_data(tool)["name"], minv])
		return
	CountPopup.open(self, "%s 몇 개 넣을까?" % name, maxv,
		func(n): ManualPanel.open(self, tool, Preprocess.pick(item, n)), minv,
		func(n): return "→ %d개 (품질 %d)" % [Preprocess.output_count(tool, n), Preprocess.result_quality(Preprocess.pick(item, n), tool)])


func _refresh() -> void:
	if not is_inside_tree():
		return
	for tool in TOOL_RECTS:
		var e := Preprocess.tool_data(tool)
		var t: String = e["name"]
		if tool == "dryer":
			t += "\n%d시간, 한 번에 %d개" % [int(e["dry_minutes"]) / 60, e["capacity"]]
			for b in Game.drying:
				var left := Preprocess.minutes_left(b)
				t += "\n%s ×%d  %d:%02d 남음" % [DB.ingredients[b["items"][0]["id"]]["name"], b["items"].size(), left / 60, left % 60]
		else:
			t += "\n%d%s, 나오는 양 ×%s" % [e["count"], "바퀴" if tool == "mortar" else "번", str(e["yield"])]
		if e["bonus"] > 0:
			t += "\n품질 +%d" % e["bonus"]
		_tool_labels[tool].text = t
