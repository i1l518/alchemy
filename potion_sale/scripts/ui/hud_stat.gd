class_name HudStat
extends HBoxContainer
## 상단 바의 수치 하나: 구분선 + 아이콘 + 글. 이름은 마우스를 올리면 나온다. 그림이 없으면 이름을 글로 쓴다.
## 글 너비를 미리 잡아 두어서 숫자가 바뀌어도 옆 칸이 움직이지 않는다.

const HEIGHT := 18.0   ## 바 높이에서 맨 아래 검은 줄을 뺀 값. 14짜리 아이콘이 위아래 테두리 사이에 딱 들어간다
const GAP := 4         ## 수치와 수치 사이
const INNER_GAP := 2   ## 구분선·아이콘·글 사이. 숫자가 다섯 자리고 각성·정지가 다 떠도 버튼을 안 덮는 너비
const LINE_SIZE := Vector2(2, 10)
const LINE_COLOR := Color("8d6268")

var _title := ""
var _prefix := ""
var _label: Label


## text_w = 글 자리의 최소 너비.
static func create(title: String, icon: String, text_w: float, line := true) -> HudStat:
	var s := HudStat.new()
	s._title = title
	s._build(UITheme.picture("hud/" + icon), text_w, line)
	return s


func _build(picture: Texture2D, text_w: float, line: bool) -> void:
	custom_minimum_size.y = HEIGHT
	mouse_filter = MOUSE_FILTER_PASS
	tooltip_text = _title
	add_theme_constant_override("separation", INNER_GAP)
	if line:
		var bar := ColorRect.new()
		bar.color = LINE_COLOR
		bar.custom_minimum_size = LINE_SIZE
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(bar)
	if picture:
		var icon := TextureRect.new()
		icon.texture = picture
		icon.size_flags_vertical = SIZE_SHRINK_CENTER
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(icon)
	else:
		_prefix = _title + " "
	_label = UI.label("", Vector2.ZERO, self)
	_label.custom_minimum_size.x = text_w
	_label.size_flags_vertical = SIZE_SHRINK_CENTER


func show_text(text: String) -> void:
	_label.text = _prefix + text


## 이름이 상황에 따라 바뀔 때 (예상 손님 / 남은 손님).
func set_title(title: String) -> void:
	tooltip_text = title
