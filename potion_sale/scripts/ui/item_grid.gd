class_name ItemGrid
extends ScrollContainer
## 가진 아이템 목록. filter(item) -> bool 로 보일 것을 고른다. Game.changed 때 다시 그린다.

var filter: Callable = func(_it): return true
var pool: Callable = func(): return Game.items   ## 보여 줄 목록
var source := "inventory"
var columns := 16
var _grid: GridContainer


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid = GridContainer.new()
	_grid.columns = columns
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	add_child(_grid)
	Game.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if not is_instance_valid(_grid):
		return
	for c in _grid.get_children():
		c.queue_free()
	var list: Array = pool.call().filter(filter)
	list.sort_custom(func(a, b): return [a["kind"], a["id"], a.get("tool", ""), -a["quality"]] < [b["kind"], b["id"], b.get("tool", ""), -b["quality"]])
	for it in list:
		_grid.add_child(ItemIcon.create(it, source))
