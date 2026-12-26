class_name ToolWindow
extends GameWindow
## 전처리 도구를 누르면 옆에 뜨는 재료 창. 여기서 도구에 끌어다 놓는다.
## 제조 기록을 골랐으면 그 도구로 손질했던 재료만 나오고, 「모든 재료 보기」로 전부 볼 수 있다.

const SIZE := Vector2(190, 112)
const GAP := 4.0
const COLUMNS := 5

var tool := ""
var record := {}           ## 고른 제조 기록, 없으면 {}
var _show_all := false
var _grid: ItemGrid
var _empty: Label


static func create(tool_id: String, spot: Rect2, plan: Dictionary) -> ToolWindow:
	var w := ToolWindow.new()
	w.tool = tool_id
	w.record = plan
	w.setup("%s에 넣을 재료" % Preprocess.TOOL_NAMES[tool_id], Rect2(Vector2(spot.end.x + GAP, spot.position.y), SIZE))
	return w


func _build() -> void:
	_grid = ItemGrid.new()
	_grid.pool = shown_items
	_grid.columns = COLUMNS
	_grid.position = Vector2(6, CONTENT_Y)
	_grid.size = Vector2(SIZE.x - 12, 68)
	add_child(_grid)
	_empty = UI.label("", Vector2(8, CONTENT_Y + 4), 9, self)
	_empty.mouse_filter = MOUSE_FILTER_IGNORE
	if not record.is_empty():
		var all := CheckBox.new()
		all.text = "모든 재료 보기"
		all.position = Vector2(4, 90)
		all.add_theme_font_size_override("font_size", 9)
		all.focus_mode = FOCUS_NONE
		all.toggled.connect(_on_show_all)
		add_child(all)
	Game.changed.connect(_refresh_empty)
	_refresh_empty()


## 손질할 수 있는 재료 중 보여 줄 것.
func shown_items() -> Array:
	var raw := Game.items.filter(func(i): return i["kind"] == "ingredient" and Preprocess.check(i) == "")
	if record.is_empty() or _show_all:
		return raw
	var ids := BrewLog.ids_for_tool(record, tool)
	return raw.filter(func(i): return ids.has(i["id"]))


func _on_show_all(on: bool) -> void:
	_show_all = on
	_grid.refresh()
	_refresh_empty()


func _refresh_empty() -> void:
	if not is_inside_tree():
		return
	_empty.text = ""
	if not shown_items().is_empty():
		return
	if not record.is_empty() and not _show_all and BrewLog.ids_for_tool(record, tool).is_empty():
		_empty.text = "기록에 이 도구를 쓴\n재료가 없다."
	else:
		_empty.text = "손질할 재료가 없다."
