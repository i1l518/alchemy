class_name BrewStation
extends Control
## 작업실의 솥. 레시피북 → 재료 선택 → 제조 칸 → 솥에 넣기 → 끓이기.
## 솥에는 제조 칸의 재료만 넣을 수 있다. 취소·레시피북 다시 열기·비우기·방 이동 = 만들던 것 전부 취소.

signal crafting_changed(active: bool)   ## 제조를 시작했거나 끝냈다

const BOOK_RECT := Rect2(370, 130, 70, 50)
const CAULDRON_RECT := Rect2(456, 108, 160, 136)
const TRAY_RECT := Rect2(56, 254, 576, 102)
const BREW_POS := Vector2(450, 72)      ## 제조 칸 안, 솥 바로 아래
const CLEAR_POS := Vector2(512, 72)
const DONE_SHOW_SEC := 2.0
const HIGHLIGHT := Color(1, 0.85, 0.3)

var host: Control                       ## 레시피북과 재료 선택 창을 띄울 화면
var sheets: Array = []        ## 솥 그림 (0 = 빈 솥, 1 = 재료가 든 솥)
var guide := CraftGuide.new()
var _guide_bar: GuideBar
var _spot: DropSpot
var _tray: Panel
var _tray_grid: GridContainer
var _brew_btn: Button
var _was_active := false


static func create(screen: Control, cauldron_sheets: Array) -> BrewStation:
	var s := BrewStation.new()
	s.host = screen
	s.sheets = cauldron_sheets
	return s


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = MOUSE_FILTER_IGNORE
	guide.cancel()  # 혹시 솥에 남은 재료가 있으면 서랍으로
	_build_book()
	_build_cauldron()
	_build_tray()
	_guide_bar = GuideBar.new()
	_guide_bar.cancel_pressed.connect(cancel)
	add_child(_guide_bar)
	guide.updated.connect(_refresh)
	Game.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	Game.changed.disconnect(_refresh)
	guide.updated.disconnect(_refresh)
	guide.cancel()


func _build_book() -> void:
	var book := TextureButton.new()
	book.position = BOOK_RECT.position
	book.size = BOOK_RECT.size
	book.focus_mode = FOCUS_NONE
	book.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	book.tooltip_text = "레시피북 열기"
	book.pressed.connect(open_book)
	add_child(book)


func _build_cauldron() -> void:
	_spot = DropSpot.new()
	_spot.position = CAULDRON_RECT.position
	_spot.size = CAULDRON_RECT.size
	_spot.accept = func(_it, src): return src == "bench" and guide.active()
	_spot.on_drop = func(it, _src): guide.put_in_cauldron(it)
	add_child(_spot)


func _build_tray() -> void:
	_tray = UI.panel(TRAY_RECT, self)
	_tray.add_theme_stylebox_override("panel", GameWindow.back_style())
	UI.label("만드는 중 (솥에 끌어다 놓기)", Vector2(6, 3), 9, _tray)
	_tray_grid = GridContainer.new()
	_tray_grid.columns = 16
	_tray_grid.position = Vector2(6, 22)
	_tray_grid.add_theme_constant_override("h_separation", 2)
	_tray_grid.add_theme_constant_override("v_separation", 2)
	_tray.add_child(_tray_grid)
	_brew_btn = UI.button("끓이기", BREW_POS, _brew, _tray)
	UI.button("비우기", CLEAR_POS, cancel, _tray)


func open_book() -> void:
	cancel()
	RecipeBook.open(host, func(pid, n):
		IngredientPicker.open(host, pid, n, func(picked): guide.start(pid, n, picked)))


func cancel() -> void:
	if guide.active():
		Game.notify("만들던 것을 취소했다. 재료는 서랍으로 돌아갔다.")
	guide.cancel()


func _brew() -> void:
	var r := guide.brew()
	if r["error"] != "":
		Game.notify(r["error"])
		return
	var text := "%s ×%d 완성! (품질 %d)" % [DB.potions[r["potion"]]["name"], r["count"], r["quality"]]
	Game.notify(text)
	_guide_bar.show_step(text, false)
	get_tree().create_timer(DONE_SHOW_SEC).timeout.connect(func():
		if is_instance_valid(_guide_bar) and not guide.active():
			_guide_bar.show_step(""))


func _refresh() -> void:
	if not is_inside_tree():
		return
	var active := guide.active()
	for sheet in sheets:
		sheet.frame = 0 if Game.cauldron.is_empty() else 1
	_spot.tooltip_text = _cauldron_text()
	_spot.marked = active and not guide.bench.is_empty()
	_brew_btn.disabled = not guide.ready_to_brew()
	_brew_btn.modulate = HIGHLIGHT if guide.ready_to_brew() else Color.WHITE
	_tray.visible = active
	for icon in _tray_grid.get_children():
		icon.queue_free()
	for it in guide.bench:
		_tray_grid.add_child(ItemIcon.create(it, "bench"))
	if active:
		_guide_bar.show_step(guide.step_text())
	elif _was_active:
		_guide_bar.show_step("")
	if active != _was_active:
		_was_active = active
		crafting_changed.emit(active)


func _cauldron_text() -> String:
	var c := Crafting.cauldron()
	var text := "%s\n한 번에 %d개, 품질 ×%.2f" % [c["name"], c["capacity"], c["multiplier"]]
	for it in Game.cauldron:
		text += "\n· %s (품질 %d)" % [DB.item_name(it), it["quality"]]
	return text
