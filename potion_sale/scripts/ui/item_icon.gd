class_name ItemIcon
extends Control
## 아이템 아이콘 하나. 끌어다 놓을 수 있다. 그림이 없으면 색 박스 + 글자 임시 그림.
## 품질은 칸 테두리 색과 점 1~5개로 보여 준다 (물약 제조·품질 명세서 3장).

const SIZE := Vector2(32, 32)
const DOT := 2.0
const DARK := Color("433455")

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
	elif it.get("processed", false) and DB.ingredients[it["id"]]["needs_prep"]:
		path = "res://art/ingredients/%s_processed.png" % it["id"]
	else:
		path = "res://art/ingredients/%s.png" % it["id"]
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func placeholder_color(id: String) -> Color:
	var h := float(hash(id) % 1000) / 1000.0
	return Color.from_hsv(h, 0.55, 0.85)


## 태그 수치를 한 줄로: "생명 +3 (치유), 독성 -1 (해독)".
static func tag_text(sum: Dictionary) -> String:
	var lines: Array = []
	for t in sum:
		if sum[t] != 0:
			lines.append(TagAxis.text(t, sum[t]))
	return ", ".join(lines)


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE if passive else Control.MOUSE_FILTER_STOP
	tooltip_text = describe()
	_add_picture(UITheme.picture("slot"), self)
	var tex := texture_for(item)
	if tex:
		_add_picture(tex, self)
	else:
		_add_placeholder()
	if item.get("tool", "") != "":
		_add_tool_mark()
	if show_quality:
		var frame := Control.new()   # 그림보다 앞에 그린다
		frame.size = SIZE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.draw.connect(_draw_quality.bind(frame))
		add_child(frame)


## 마우스를 올렸을 때 나오는 글.
func describe() -> String:
	var text := DB.item_name(item)
	if show_quality:
		text += "\n%s: %s" % ["품질" if item["kind"] == "potion" else "재료", Quality.name_of(item["quality"])]
		if item.get("prep", -1) >= 0:
			text += "\n손질: %s" % Quality.name_of(item["prep"])
	var tags := ""
	if item["kind"] == "potion":
		tags = ", ".join(DB.potions[item["id"]]["tags"])
	else:
		tags = tag_text(PrepTags.of(item))
	if tags != "":
		text += "\n태그: %s" % tags
	if item["kind"] == "potion":
		text += "\n값: %d gold%s" % [PotionMath.price(item), _price_mark()]
	return text


## 시세 이벤트로 오르면 ▲, 내리면 ▼.
func _price_mark() -> String:
	var f := MarketEvents.price_factor(item["id"])
	return " ▲" if f > 1.0 else (" ▼" if f < 1.0 else "")


func _draw_quality(frame: Control) -> void:
	var grade := Quality.grade_of(item["quality"])
	frame.draw_rect(Rect2(Vector2.ONE, SIZE - Vector2(2, 2)), Quality.COLORS[grade], false, 2.0)
	var w := (grade + 1) * (DOT + 2.0) + 2.0
	frame.draw_rect(Rect2(SIZE.x - w - 2.0, SIZE.y - 8.0, w, 6.0), DARK)
	for i in grade + 1:
		frame.draw_rect(Rect2(SIZE.x - w + i * (DOT + 2.0), SIZE.y - 6.0, DOT, DOT), Quality.COLORS[grade])


## 부모를 꽉 채우는 그림. 가운데에 원래 크기로 놓는다. tex가 null이면 아무것도 안 한다.
func _add_picture(tex: Texture2D, parent: Control) -> void:
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.size = parent.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)


func _add_placeholder() -> void:
	var rect := Rect2(6, 2, 20, 28) if item["kind"] == "potion" else Rect2(2, 2, 28, 28)
	var box := ColorRect.new()
	box.color = placeholder_color(item["id"])
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var l := Label.new()
	l.text = DB.item_name(item).substr(0, 2)
	l.position = Vector2(5, 9)
	l.add_theme_color_override("font_color", Color.BLACK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)


## 손질한 도구 표시 (왼쪽 위). 그림이 없으면 도구 이름 첫 글자.
func _add_tool_mark() -> void:
	var back := ColorRect.new()
	back.color = DARK
	back.position = Vector2(2, 2)
	back.size = Vector2(10, 10)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var mark := UITheme.picture("tools/%s" % item["tool"])
	if mark:
		_add_picture(mark, back)
	else:
		UI.label(Preprocess.TOOL_NAMES[item["tool"]].substr(0, 1), Vector2(0, 0), back)


func _get_drag_data(_pos: Vector2) -> Variant:
	if not draggable:
		return null
	var preview := ItemIcon.create(item)
	preview.draggable = false
	preview.modulate.a = 0.8
	var holder := Control.new()
	holder.z_index = UI.Z_DRAG   # 창보다 앞에
	holder.add_child(preview)
	preview.position = -SIZE / 2
	set_drag_preview(holder)
	return {"item": item, "source": source}
