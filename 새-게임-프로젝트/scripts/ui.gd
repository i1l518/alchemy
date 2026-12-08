class_name UI
## 임시 화면을 코드로 빠르게 짜기 위한 도우미. 픽셀 아트가 들어오면 씬 편집으로 대체한다.


## 화면 전체를 덮는 여백 + 세로 상자를 만들고, 제목을 붙여 돌려준다.
static func screen_layout(parent: Control, title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	parent.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 16)
	box.add_child(label)
	return box


## "설명: [항목들]" 형태의 가로 줄을 만든다.
static func row(parent: Control, caption: String) -> HBoxContainer:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	parent.add_child(label)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	parent.add_child(line)
	return line


static func item(kind: String, id: String, name: String, color: Color) -> DragItem:
	var it := DragItem.new()
	it.kind = kind
	it.item_id = id
	it.display_name = name
	it.color = color
	return it


static func slot(name: String, accepts: PackedStringArray) -> DropSlot:
	var s := DropSlot.new()
	s.slot_name = name
	s.accepts = accepts
	return s


## 회색 설명 글씨 한 줄.
static func caption(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	label.add_theme_font_size_override("font_size", 10)
	parent.add_child(label)
	return label


## 줄이 넘치면 다음 줄로 넘어가는 가로 배치.
static func flow(parent: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 4)
	f.add_theme_constant_override("v_separation", 4)
	parent.add_child(f)
	return f


static func button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_pressed)
	return b


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
