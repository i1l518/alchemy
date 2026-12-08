class_name DragItem
extends PanelContainer
## 끌어다 놓을 수 있는 것 (재료, 물약, 주인공).
## 드래그 데이터: {"kind", "id", "name", "source"} + payload

@export var kind := "material"
@export var item_id := ""
@export var display_name := ""
@export var subtitle := ""
@export var color := Color.WHITE
## 테두리 색. 투명이면 테두리 없음. (예: 손질한 재료는 금색 테두리)
@export var border_color := Color.TRANSPARENT
## 드래그 데이터에 함께 실어 보낼 값 (예: {"prepped": true})
var payload := {}
## 직업 id를 넣으면 색 네모 대신 주인공 홀로그램이 뜨고, 끌면 홀로그램이 걷는다.
var hologram_job := ""


func _ready() -> void:
	custom_minimum_size = Vector2(56, 0)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if tooltip_text == "":
		tooltip_text = display_name

	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.border_color = border_color
	style.set_border_width_all(1 if border_color.a > 0 else 0)
	style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)

	if hologram_job != "":
		var holo := Hologram.new()
		holo.job = hologram_job
		holo.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(holo)
	else:
		var icon := ColorRect.new()
		icon.color = color
		icon.custom_minimum_size = Vector2(16, 16)
		icon.size_flags_horizontal = SIZE_SHRINK_CENTER
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(icon)

	box.add_child(_label(display_name, 10, Color.WHITE))
	if subtitle != "":
		box.add_child(_label(subtitle, 9, Color(0.75, 0.75, 0.8)))


func _label(text: String, font_size: int, font_color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _get_drag_data(_at_position: Vector2) -> Variant:
	# 마우스 커서 가운데에 아이콘이 붙어 따라오게 한다.
	var holder := Control.new()
	if hologram_job != "":
		# 작은 카드 위에서 홀로그램이 걸어간다.
		var card := Panel.new()
		card.size = Vector2(28, 8)
		card.position = Vector2(-14, 4)
		holder.add_child(card)
		var holo := Hologram.new()
		holo.job = hologram_job
		holo.state = "walk"
		holo.auto_face = true
		holo.size = Vector2(24, 30)
		holo.position = Vector2(-12, -24)
		holder.add_child(holo)
	else:
		var icon := ColorRect.new()
		icon.color = color
		icon.size = Vector2(16, 16)
		icon.position = -icon.size / 2
		holder.add_child(icon)
	set_drag_preview(holder)

	modulate.a = 0.4
	var data := {"kind": kind, "id": item_id, "name": display_name, "source": self}
	data.merge(payload)
	return data


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		modulate.a = 1.0
