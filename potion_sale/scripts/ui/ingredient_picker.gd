class_name IngredientPicker
extends Control
## 재료 선택 패널. 레시피에 필요한 재료만, 재료별 줄에 손질된 재료를 품질별로 묶어 보여 준다.
## 누르면 선택: 필요 1개거나 묶음이 1개면 바로 1개, 아니면 개수 팝업. 선택된 묶음을 다시 누르면 풀린다.
## 다 차면 「확정」 → on_confirm(picked: Array).

const BOX := Rect2(40, 50, 560, 290)
const STACK_SIZE := Vector2(52, 50)

var potion_id := ""
var count := 1
var on_confirm: Callable = func(_picked): pass
var _selected := {}        ## "id|quality" -> 개수
var _body: VBoxContainer
var _quality: Label
var _ok: Button


static func open(parent: Node, pid: String, n: int, cb: Callable) -> IngredientPicker:
	var p := IngredientPicker.new()
	p.potion_id = pid
	p.count = n
	p.on_confirm = cb
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.size = size
	add_child(dim)
	var box := UI.panel(BOX, self)
	UI.label("%s ×%d 재료 고르기" % [DB.potions[potion_id]["name"], count], Vector2(8, 4), 10, box)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 24)
	scroll.size = BOX.size - Vector2(16, 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4)
	scroll.add_child(_body)
	_quality = UI.label("", Vector2(8, BOX.size.y - 28), 9, box)
	_ok = UI.button("확정", Vector2(BOX.size.x - 120, BOX.size.y - 30), _confirm, box)
	UI.button("취소", Vector2(BOX.size.x - 60, BOX.size.y - 30), queue_free, box)
	_redraw()


## 이 재료의 묶음들: [{quality, items}], 품질 높은 순.
func _stacks(ing: String) -> Array:
	var groups := {}
	for it in CraftGuide.usable(ing):
		if not groups.has(it["quality"]):
			groups[it["quality"]] = []
		groups[it["quality"]].append(it)
	var qs := groups.keys()
	qs.sort()
	qs.reverse()
	return qs.map(func(q): return {"quality": q, "items": groups[q]})


func _picked_of(ing: String) -> int:
	var n := 0
	for k in _selected:
		if k.begins_with(ing + "|"):
			n += _selected[k]
	return n


func _redraw() -> void:
	for c in _body.get_children():
		c.queue_free()
	var done := true
	for ing in DB.potions[potion_id]["recipe"]:
		var have := _picked_of(ing)
		if have < count:
			done = false
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var head := UI.label("%s %d/%d" % [DB.ingredients[ing]["name"], have, count], Vector2.ZERO, 9)
		head.custom_minimum_size = Vector2(90, STACK_SIZE.y)
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if have >= count:
			head.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		row.add_child(head)
		for st in _stacks(ing):
			row.add_child(_stack_button(ing, st))
		_body.add_child(row)
	_ok.disabled = not done
	_quality.text = "예상 품질: %s" % _expected_quality()


func _stack_button(ing: String, st: Dictionary) -> Button:
	var key := "%s|%d" % [ing, st["quality"]]
	var sel: int = _selected.get(key, 0)
	var b := Button.new()
	b.custom_minimum_size = STACK_SIZE
	b.toggle_mode = true
	b.button_pressed = sel > 0
	b.tooltip_text = "%s 품질 %d" % [DB.ingredients[ing]["name"], st["quality"]]
	var icon := ItemIcon.create(st["items"][0])
	icon.passive = true
	icon.draggable = false
	icon.position = Vector2(2, 2)
	b.add_child(icon)
	var n := UI.label("×%d" % st["items"].size(), Vector2(34, 2), 8, b)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sel > 0:
		var s := UI.label("선택 %d" % sel, Vector2(4, 34), 8, b)
		s.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(_on_stack.bind(ing, key, st["items"].size()))
	return b


func _on_stack(ing: String, key: String, stack_n: int) -> void:
	if _selected.has(key):
		_selected.erase(key)
		_redraw()
		return
	var left := count - _picked_of(ing)
	if left <= 0:
		Game.notify("%s은(는) 이미 다 골랐다." % DB.ingredients[ing]["name"])
		_redraw()
		return
	var maxv := mini(left, stack_n)
	if count == 1 or stack_n == 1 or maxv == 1:
		_selected[key] = 1
		_redraw()
		return
	CountPopup.open(self, "%s 몇 개 쓸까?" % DB.ingredients[ing]["name"], maxv, func(v):
		_selected[key] = v
		_redraw())
	_redraw()


func _picked_items() -> Array:
	var out: Array = []
	for ing in DB.potions[potion_id]["recipe"]:
		for st in _stacks(ing):
			var key := "%s|%d" % [ing, st["quality"]]
			out.append_array(st["items"].slice(0, _selected.get(key, 0)))
	return out


func _expected_quality() -> String:
	var items := _picked_items()
	if items.is_empty():
		return "-"
	var sum := 0.0
	for it in items:
		sum += it["quality"]
	var q := sum / items.size() * float(Crafting.cauldron()["multiplier"])
	return str(clampi(roundi(q), 1, 100))


func _confirm() -> void:
	on_confirm.call(_picked_items())
	queue_free()
