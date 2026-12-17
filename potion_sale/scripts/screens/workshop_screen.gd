extends Control
## 작업실. 재료를 절구·냄비·건조대에 끌어다 놓아 손질한다. 물약 제조는 제조실에서. (칸 안 씀)

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const TOOL_RECTS := {
	"mortar": Rect2(12, 152, 100, 76),
	"pot": Rect2(124, 152, 100, 76),
	"dryer": Rect2(236, 152, 100, 76),
}
const ZONE_ALPHA := 0.55
const INVENTORY_RECT := Rect2(16, 232, 608, 120)

var _tool_labels := {}


func _ready() -> void:
	UI.bg("res://art/bg/workroom.png", Color(0.32, 0.22, 0.2), self)
	for tool in TOOL_RECTS:
		var z := UI.drop_zone(TOOL_RECTS[tool],
			func(it, src): return src == "inventory" and it["kind"] == "ingredient" and not it["processed"],
			func(it, _src):
				var err := Preprocess.apply(it, tool)
				if err != "":
					Game.notify(err),
			self)
		z.self_modulate.a = ZONE_ALPHA
		_tool_labels[tool] = UI.label("", Vector2(4, 4), 9, z)
		_tool_labels[tool].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tool_labels[tool].size = Vector2(92, 60)
	var inv := UI.panel(INVENTORY_RECT, self)
	UI.label("서랍 (흰 점 = 손질됨)", Vector2(6, 2), 9, inv)
	var grid := ItemGrid.new()
	grid.columns = 17
	grid.position = Vector2(6, 16)
	grid.size = INVENTORY_RECT.size - Vector2(12, 20)
	inv.add_child(grid)
	Game.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	for tool in TOOL_RECTS:
		var e: Dictionary = DB.equipment[Game.equip[tool]]
		var t: String = e["name"]
		if e["bonus"] > 0:
			t += " (품질 +%d)" % e["bonus"]
		if tool == "dryer" and not Game.drying.is_empty():
			t += "\n말리는 중 %d개" % Game.drying.size()
		_tool_labels[tool].text = t
