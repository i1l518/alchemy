class_name ItemIcon
extends Control
## 아이템 아이콘 하나. 끌어다 놓을 수 있다. 그림이 없으면 색 박스 + 글자 임시 그림.

const SIZE := Vector2(32, 32)

var item: Dictionary
var source := "inventory"
var draggable := true
var passive := false       ## true면 마우스를 받지 않는다 (버튼 안에 넣을 때)
var show_quality := true


static func create(it: Dictionary, src := "inventory") -> ItemIcon:
	var icon := ItemIcon.new()
	icon.item = it
	icon.source = src
	return icon


static func texture_for(it: Dictionary) -> Texture2D:
	var path: String
	if it["kind"] == "potion":
		path = "res://art/potions/%s.png" % it["id"]
	elif it.get("processed", false) and DB.ingredients[it["id"]]["tool"] != "":
		path = "res://art/ingredients/%s_processed.png" % it["id"]
	else:
		path = "res://art/ingredients/%s.png" % it["id"]
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func placeholder_color(id: String) -> Color:
	var h := float(hash(id) % 1000) / 1000.0
	return Color.from_hsv(h, 0.55, 0.85)


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE if passive else Control.MOUSE_FILTER_STOP
	tooltip_text = DB.item_name(item)
	if show_quality:
		tooltip_text += "\n품질 %d" % item["quality"]
	if item["kind"] == "potion" and not DB.potions[item["id"]]["tags"].is_empty():
		tooltip_text += "\n태그: %s" % ", ".join(DB.potions[item["id"]]["tags"])
	var tex := texture_for(item)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	else:
		_add_placeholder()
	if not show_quality:
		return
	var q := Label.new()
	q.text = str(item["quality"])
	q.add_theme_font_size_override("font_size", 8)
	q.add_theme_color_override("font_outline_color", Color.BLACK)
	q.add_theme_constant_override("outline_size", 3)
	q.position = Vector2(1, 20)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(q)


func _add_placeholder() -> void:
	var box := ColorRect.new()
	box.color = placeholder_color(item["id"])
	box.position = Vector2(2, 2)
	box.size = SIZE - Vector2(4, 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if item["kind"] == "potion":
		box.position = Vector2(6, 2)
		box.size = Vector2(20, 28)
	add_child(box)
	var l := Label.new()
	l.text = DB.item_name(item).substr(0, 2)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color.BLACK)
	l.position = Vector2(4, 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	if item["kind"] == "ingredient" and item["processed"] and DB.ingredients[item["id"]]["tool"] != "":
		var mark := ColorRect.new()
		mark.color = Color.WHITE
		mark.position = Vector2(24, 2)
		mark.size = Vector2(6, 6)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(mark)


func _get_drag_data(_pos: Vector2) -> Variant:
	if not draggable:
		return null
	var preview := ItemIcon.create(item)
	preview.draggable = false
	preview.modulate.a = 0.8
	var holder := Control.new()
	holder.add_child(preview)
	preview.position = -SIZE / 2
	set_drag_preview(holder)
	return {"item": item, "source": source}
