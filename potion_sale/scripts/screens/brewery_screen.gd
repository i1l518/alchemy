extends Control
## 제조실. 레시피북 → 재료 선택 → 작업대 → 솥에 넣기 → 끓이기. (칸 안 씀)
## 솥에는 작업대 재료만 넣을 수 있다. 취소·레시피북 다시 열기·비우기·화면 이동 = 만들던 것 전부 취소.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const ZONE_ALPHA := 0.55
const BOOK_POS := Vector2(16, 92)
const BENCH_RECT := Rect2(16, 120, 368, 112)
const CAULDRON_RECT := Rect2(400, 92, 224, 200)
const DONE_SHOW_SEC := 2.0
const HIGHLIGHT := Color(1, 0.85, 0.3)

var guide := CraftGuide.new()
var _guide_bar: GuideBar
var _bench_grid: GridContainer
var _bench_hint: Label
var _cauldron_label: Label
var _cauldron_icons: HBoxContainer
var _cauldron_mark: ReferenceRect
var _brew_btn: Button


func _ready() -> void:
	UI.bg("res://art/bg/workroom.png", Color(0.32, 0.22, 0.2), self)  # 임시 배경 (작업실과 같음)
	guide.cancel()  # 혹시 솥에 남은 재료가 있으면 서랍으로
	_guide_bar = GuideBar.new()
	_guide_bar.cancel_pressed.connect(_cancel)
	add_child(_guide_bar)
	UI.button("레시피북", BOOK_POS, _open_book, self)
	_build_bench()
	_build_cauldron()
	guide.updated.connect(_refresh)
	Game.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	Game.changed.disconnect(_refresh)
	guide.updated.disconnect(_refresh)
	guide.cancel()


func _build_bench() -> void:
	var p := UI.panel(BENCH_RECT, self)
	UI.label("작업대", Vector2(6, 2), 9, p)
	_bench_hint = UI.label("레시피북에서 물약을 골라 「제조 시작」", Vector2(6, 40), 9, p)
	_bench_grid = GridContainer.new()
	_bench_grid.columns = 10
	_bench_grid.position = Vector2(6, 16)
	_bench_grid.add_theme_constant_override("h_separation", 2)
	_bench_grid.add_theme_constant_override("v_separation", 2)
	p.add_child(_bench_grid)


func _build_cauldron() -> void:
	var z := UI.drop_zone(CAULDRON_RECT,
		func(_it, src): return src == "bench" and guide.active(),
		func(it, _src): guide.put_in_cauldron(it),
		self)
	z.self_modulate.a = ZONE_ALPHA
	_cauldron_label = UI.label("", Vector2(6, 4), 9, z)
	_cauldron_icons = HBoxContainer.new()
	_cauldron_icons.position = Vector2(6, 40)
	_cauldron_icons.add_theme_constant_override("separation", 2)
	z.add_child(_cauldron_icons)
	_brew_btn = UI.button("끓이기", Vector2(6, CAULDRON_RECT.size.y - 30), _brew, z)
	UI.button("비우기", Vector2(70, CAULDRON_RECT.size.y - 30), _cancel, z)
	_cauldron_mark = ReferenceRect.new()
	_cauldron_mark.editor_only = false
	_cauldron_mark.border_color = HIGHLIGHT
	_cauldron_mark.border_width = 2.0
	_cauldron_mark.position = CAULDRON_RECT.position - Vector2(2, 2)
	_cauldron_mark.size = CAULDRON_RECT.size + Vector2(4, 4)
	_cauldron_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cauldron_mark)


func _open_book() -> void:
	_cancel()
	RecipeBook.open(self, func(pid, n):
		IngredientPicker.open(self, pid, n, func(picked): guide.start(pid, n, picked)))


func _cancel() -> void:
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
	var c := Crafting.cauldron()
	_cauldron_label.text = "%s  (한 번에 %d개, 배율 %.2f)" % [c["name"], c["capacity"], c["multiplier"]]
	for ch in _cauldron_icons.get_children():
		ch.queue_free()
	for it in Game.cauldron:
		var icon := ItemIcon.create(it, "cauldron")
		icon.draggable = false
		_cauldron_icons.add_child(icon)
	for ch in _bench_grid.get_children():
		ch.queue_free()
	for it in guide.bench:
		_bench_grid.add_child(ItemIcon.create(it, "bench"))
	_bench_hint.visible = not guide.active()
	_cauldron_mark.visible = guide.active() and not guide.bench.is_empty()
	_brew_btn.disabled = not guide.ready_to_brew()
	_brew_btn.modulate = HIGHLIGHT if guide.ready_to_brew() else Color.WHITE
	if guide.active():
		_guide_bar.show_step(guide.step_text())
