extends Control
## 작업실. 재료를 칼·절구·냄비·건조대에 끌어다 놓아 손질하고, 솥에 넣어 물약을 만든다. (칸 안 씀)

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const TOOL_RECTS := {
	"knife": Rect2(12, 152, 78, 76),
	"mortar": Rect2(94, 152, 78, 76),
	"pot": Rect2(176, 152, 78, 76),
	"dryer": Rect2(258, 152, 78, 76),
}
const ZONE_ALPHA := 0.55
const CAULDRON_RECT := Rect2(400, 56, 224, 176)
const INVENTORY_RECT := Rect2(16, 232, 608, 120)

var _cauldron_icons: HBoxContainer
var _preview: Label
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
		_tool_labels[tool].size = Vector2(70, 60)
	_build_cauldron()
	var inv := UI.panel(INVENTORY_RECT, self)
	UI.label("서랍 (흰 점 = 손질됨)", Vector2(6, 2), 9, inv)
	var grid := ItemGrid.new()
	grid.columns = 17
	grid.position = Vector2(6, 16)
	grid.size = INVENTORY_RECT.size - Vector2(12, 20)
	inv.add_child(grid)
	Game.changed.connect(_refresh)
	_refresh()


func _build_cauldron() -> void:
	var z := UI.drop_zone(CAULDRON_RECT,
		func(it, src): return src == "inventory" and it["kind"] == "ingredient",
		func(it, _src):
			Game.remove_item(it)
			Game.cauldron.append(it)
			Game.changed.emit(),
		self)
	z.self_modulate.a = ZONE_ALPHA
	_tool_labels["cauldron"] = UI.label("", Vector2(6, 4), 9, z)
	_cauldron_icons = HBoxContainer.new()
	_cauldron_icons.position = Vector2(6, 40)
	_cauldron_icons.add_theme_constant_override("separation", 2)
	z.add_child(_cauldron_icons)
	_preview = UI.label("", Vector2(6, 78), 9, z)
	_preview.add_theme_color_override("font_outline_color", Color.BLACK)
	_preview.add_theme_constant_override("outline_size", 4)
	UI.button("끓이기", Vector2(6, 146), _brew, z)
	UI.button("비우기", Vector2(70, 146), _empty, z)


func _brew() -> void:
	var r := Crafting.brew(Game.cauldron)
	if r["error"] != "":
		Game.notify(r["error"])
		return
	Game.cauldron.clear()
	Game.notify("%s ×%d 완성! (품질 %d)" % [DB.potions[r["potion"]]["name"], r["count"], r["quality"]])
	Game.changed.emit()


func _empty() -> void:
	for it in Game.cauldron:
		Game.items.append(it)
	Game.cauldron.clear()
	Game.changed.emit()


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
	var c := Crafting.cauldron()
	_tool_labels["cauldron"].text = "%s  (한 번에 %d개, 배율 %.2f)\n재료를 여기에 끌어다 놓기" % [c["name"], c["capacity"], c["multiplier"]]
	for ch in _cauldron_icons.get_children():
		ch.queue_free()
	for it in Game.cauldron:
		var icon := ItemIcon.create(it, "cauldron")
		icon.draggable = false
		_cauldron_icons.add_child(icon)
	if Game.cauldron.is_empty():
		_preview.text = ""
	else:
		var r := Crafting.preview(Game.cauldron)
		if r["error"] != "":
			_preview.text = r["error"]
		else:
			_preview.text = "예상: %s ×%d (품질 %d)" % [DB.potions[r["potion"]]["name"], r["count"], r["quality"]]
