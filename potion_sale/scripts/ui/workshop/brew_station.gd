class_name BrewStation
extends Control
## 작업실의 솥과 레시피북.
## 레시피로: 레시피북 「제조 시작」 → 솥을 누르면 그 물약의 태그가 있는 재료만 나오는 솥 화면.
## 제조 기록까지 고르면 도구와 솥에 그 기록의 재료만 나온다.
## 직접: 솥을 누르거나 손질한 재료를 솥에 놓으면 모든 재료가 나오는 솥 화면.

const BOOK_RECT := Rect2(370, 130, 70, 50)
const CAULDRON_RECT := Rect2(456, 108, 160, 136)

var host: Control             ## 레시피북과 솥 화면을 띄울 화면
var sheets: Array = []        ## 솥 그림 (0 = 빈 솥, 1 = 재료가 든 솥)
var goal := ""                ## 레시피북에서 고른 물약 id
var plan := {}                ## 레시피북에서 고른 제조 기록 (BrewLog), 없으면 {}
var _guide_bar: GuideBar
var _spot: DropSpot


static func create(screen: Control, cauldron_sheets: Array) -> BrewStation:
	var s := BrewStation.new()
	s.host = screen
	s.sheets = cauldron_sheets
	return s


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = MOUSE_FILTER_IGNORE
	PotSession.new().cancel()   # 혹시 솥에 남은 재료가 있으면 서랍으로
	_build_book()
	_build_cauldron()
	_guide_bar = GuideBar.new()
	_guide_bar.cancel_pressed.connect(set_goal.bind(""))
	add_child(_guide_bar)
	Game.changed.connect(_refresh)
	_refresh()


func _build_book() -> void:
	var book := TextureButton.new()
	book.position = BOOK_RECT.position
	book.size = BOOK_RECT.size
	book.focus_mode = FOCUS_NONE
	book.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	book.tooltip_text = "레시피북 열기"
	book.pressed.connect(func(): RecipeBook.open(host, set_goal))
	add_child(book)


func _build_cauldron() -> void:
	_spot = DropSpot.new()
	_spot.position = CAULDRON_RECT.position
	_spot.size = CAULDRON_RECT.size
	_spot.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_spot.accept = func(it, src): return src == "inventory" and it["kind"] == "ingredient"
	_spot.suits = func(it): return it["processed"]
	_spot.on_drop = func(it, _src): _on_drop(it)
	_spot.gui_input.connect(_on_cauldron_input)
	add_child(_spot)


func _on_cauldron_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		open_pot()


## 끌어다 놓은 재료가 들어간 채로 솥 화면을 연다.
func _on_drop(item: Dictionary) -> void:
	if not item["processed"]:
		Game.notify("손질한 재료만 솥에 넣을 수 있다.")
		return
	open_pot()._put(item)


func open_pot() -> PotPanel:
	var p := PotPanel.open(host, goal, plan)
	p.finished.connect(_on_finished)
	return p


func _on_finished(r: Dictionary) -> void:
	Game.notify("%s ×%d 완성! (%s)" % [DB.potions[r["potion"]]["name"], r["count"], Quality.name_of(r["quality"])])
	set_goal("")


## 레시피북에서 만들 물약과 따라 할 기록을 고른다. ""이면 취소.
func set_goal(potion_id: String, record := {}) -> void:
	goal = potion_id
	plan = record
	for window in get_tree().get_nodes_in_group(GameWindow.GROUP):
		if window is ToolWindow:
			window.close()   # 옛 기록을 보여 주고 있다
	var text := ""
	if goal != "":
		text = "%s: %s" % [DB.potions[goal]["name"], "재료를 손질하고 솥을 눌러 넣기" if plan.is_empty() else BrewLog.parts_text(plan)]
	_guide_bar.show_step(text)
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	for sheet in sheets:
		sheet.frame = 0 if Game.cauldron.is_empty() else 1
	var c := Crafting.cauldron()
	_spot.tooltip_text = "%s\n한 번에 %d개까지" % [c["name"], c["capacity"]]
	_spot.marked = goal != ""
