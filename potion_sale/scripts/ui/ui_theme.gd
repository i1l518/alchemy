class_name UITheme
## 모든 화면이 함께 쓰는 Theme (그림·UI 개선 명세서 3장 A). main이 켜질 때 창(root)에 한 번 붙인다.
## 그림은 art/ui/에서 찾고, 없으면 비슷한 색의 단색 상자를 쓴다.
## 종류: Panel(창) / Inset(창 안의 칸) / Bar(상단 바, 안내 줄),
##       Button / SmallButton(낮은 버튼) / BarButton(상단 바) / ListButton(글자색에 뜻이 있는 목록 줄) /
##       PrimaryButton(그 화면의 주된 버튼) / CloseButton,
##       Label / TitleLabel(제목) / MutedLabel(도움말) / BigTitleLabel(결과 화면 제목)

const DIR := "res://art/ui/"
const FONT_SIZE := 10   ## Galmuri9의 도트가 고르게 나오는 크기. 크게 쓸 때는 정수배만.

const TEXT := Color("e9e4d0")
const TITLE := Color("e8c27a")
const MUTED := Color("c3b4c0")
const DISABLED := Color("d0d2cc")
const PRIMARY := Color("fff6d8")

const _BACK := Color("433455")
const _INSET := Color("382b47")
const _INSET_SHADE := Color(0.8, 0.8, 0.8)   ## 팔레트에 창 바탕보다 어두운 색이 검정뿐이라 그림을 조금 어둡게 칠한다
const _EDGE := Color("be955c")
const _BUTTON := {"normal": Color("9a4f50"), "hover": Color("387080"), "pressed": Color("8b5580"), "disabled": Color("5d6872")}


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	_add_labels(t)
	_add_panels(t)
	_add_buttons(t)
	_add_check_box(t)
	_add_scroll_bar(t)
	return t


## art/ui/의 그림. 없으면 null.
static func picture(name: String) -> Texture2D:
	var path := DIR + name + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func _add_labels(t: Theme) -> void:
	t.set_color("font_color", "Label", TEXT)
	for pair in [["TitleLabel", TITLE], ["MutedLabel", MUTED], ["BigTitleLabel", TITLE]]:
		t.set_type_variation(pair[0], "Label")
		t.set_color("font_color", pair[0], pair[1])
	t.set_font_size("font_size", "BigTitleLabel", FONT_SIZE * 2)


static func _add_panels(t: Theme) -> void:
	var window := _box("panel", Vector2(8, 8), Vector2(8, 8), _BACK)
	var inset := _inset_box(Vector2(4, 4))
	t.set_stylebox("panel", "Panel", window)
	t.set_stylebox("panel", "PanelContainer", inset)
	t.set_type_variation("Inset", "Panel")
	t.set_stylebox("panel", "Inset", inset)
	t.set_type_variation("Bar", "Panel")
	t.set_stylebox("panel", "Bar", _box("bar", Vector2(8, 6), Vector2(8, 4), _BACK))
	t.set_stylebox("panel", "TooltipPanel", _box("panel", Vector2(8, 8), Vector2(9, 7), _BACK))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", FONT_SIZE)


static func _add_buttons(t: Theme) -> void:
	_add_button_boxes(t, "Button", Vector2(8, 4))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TITLE)
	t.set_color("font_hover_pressed_color", "Button", TITLE)
	t.set_color("font_disabled_color", "Button", DISABLED)
	for pair in [["SmallButton", Vector2(8, 3)], ["ListButton", Vector2(8, 3)], ["CloseButton", Vector2(3, 3)]]:
		t.set_type_variation(pair[0], "Button")
		_add_button_boxes(t, pair[0], pair[1])
	t.set_stylebox("normal", "ListButton", _inset_box(Vector2(8, 3)))
	_add_bar_button(t)
	t.set_type_variation("PrimaryButton", "Button")
	t.set_color("font_color", "PrimaryButton", PRIMARY)
	t.set_color("font_focus_color", "PrimaryButton", PRIMARY)


## 상단 바 버튼. 높이가 14뿐이라 버튼 그림을 쓰면 글자가 밝은 윗줄과 겹친다. 그래서 단색에 양옆 금색 줄만 둔다.
static func _add_bar_button(t: Theme) -> void:
	t.set_type_variation("BarButton", "Button")
	_add_button_boxes(t, "BarButton", Vector2(8, 1))   # focus 모양까지 채운다
	for state in _BUTTON:
		var s := StyleBoxFlat.new()
		s.bg_color = _BUTTON[state]
		s.border_color = _EDGE
		s.border_width_left = 2
		s.border_width_right = 2
		s.content_margin_left = 8
		s.content_margin_right = 8
		s.content_margin_top = 1
		s.content_margin_bottom = 2
		t.set_stylebox(state, "BarButton", s)
	t.set_stylebox("hover_pressed", "BarButton", t.get_stylebox("pressed", "BarButton"))


static func _add_button_boxes(t: Theme, type: String, content: Vector2) -> void:
	for state in _BUTTON:
		t.set_stylebox(state, type, _box("button_" + state, Vector2(6, 4), content, _BUTTON[state]))
	t.set_stylebox("hover_pressed", type, t.get_stylebox("pressed", type))
	var focus := StyleBoxFlat.new()   # 키보드로 고른 버튼
	focus.draw_center = false
	focus.border_color = TITLE
	focus.set_border_width_all(1)
	t.set_stylebox("focus", type, focus)


static func _add_check_box(t: Theme) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var on := picture("check_on")
	var off := picture("check_off")
	if on and off:
		for suffix in ["", "_disabled"]:
			t.set_icon("checked" + suffix, "CheckBox", on)
			t.set_icon("unchecked" + suffix, "CheckBox", off)


static func _add_scroll_bar(t: Theme) -> void:
	for pair in [["scroll", _BACK], ["scroll_focus", _BACK], ["grabber", _EDGE], ["grabber_highlight", TITLE], ["grabber_pressed", TITLE]]:
		var s := StyleBoxFlat.new()
		s.bg_color = pair[1]
		s.set_content_margin_all(3)
		t.set_stylebox(pair[0], "VScrollBar", s)


## 창 안의 칸. 상자만 어두워지고 글자색은 그대로다.
static func _inset_box(content: Vector2) -> StyleBox:
	var box := _box("inset", Vector2(4, 4), content, _INSET)
	if box is StyleBoxTexture:
		box.modulate_color = _INSET_SHADE
	return box


## 9조각 상자. cut = 늘어나지 않는 가장자리 (좌우, 위아래), content = 글까지의 여백.
static func _box(name: String, cut: Vector2, content: Vector2, fallback: Color) -> StyleBox:
	var out: StyleBox
	var tex := picture(name)
	if tex:
		var s := StyleBoxTexture.new()
		s.texture = tex
		s.texture_margin_left = cut.x
		s.texture_margin_right = cut.x
		s.texture_margin_top = cut.y
		s.texture_margin_bottom = cut.y
		out = s
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = fallback
		s.border_color = _EDGE
		s.set_border_width_all(1)
		out = s
	out.content_margin_left = content.x
	out.content_margin_right = content.x
	out.content_margin_top = content.y
	out.content_margin_bottom = content.y
	return out
