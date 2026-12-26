class_name UI
## 화면 코드에서 자주 쓰는 작은 생성 함수들. 모양과 글자 크기는 UITheme이 정한다.
## style에는 UITheme의 종류 이름을 넣는다 (예: "TitleLabel", "SmallButton").

## 그리는 순서. 알림 글(0) < 창과 팝업 < 상단 바 < 하루 결과 < 끄는 아이템.
const Z_WINDOW := 1
const Z_BAR := 2
const Z_RESULT := 3
const Z_DRAG := 10


static func label(text: String, pos: Vector2, parent: Node = null, style := "") -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.theme_type_variation = style
	if parent:
		parent.add_child(l)
	return l


## 제목(금색)과 그 옆의 도움말(흐린 글). help가 비면 제목만.
static func heading(title: String, help: String, pos: Vector2, parent: Node) -> void:
	var row := HBoxContainer.new()
	row.position = pos
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	label(title, Vector2.ZERO, row, "TitleLabel")
	if help != "":
		label(help, Vector2.ZERO, row, "MutedLabel")
	parent.add_child(row)


static func button(text: String, pos: Vector2, cb: Callable, parent: Node = null, style := "") -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.theme_type_variation = style
	b.pressed.connect(cb)
	if parent:
		parent.add_child(b)
	return b


## 창 오른쪽 위의 닫기 버튼. width = 창 너비.
static func close_button(width: float, cb: Callable, parent: Node) -> Button:
	var icon := UITheme.picture("close")
	var b := button("" if icon else "X", Vector2(width - 22, 4), cb, null, "CloseButton")
	b.icon = icon
	b.tooltip_text = "닫기"
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b


static func panel(rect: Rect2, parent: Node = null) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	if parent:
		parent.add_child(p)
	return p


static func drop_zone(rect: Rect2, accept: Callable, on_drop: Callable, parent: Node = null) -> DropZone:
	var z := DropZone.new()
	z.position = rect.position
	z.size = rect.size
	z.theme_type_variation = "Inset"
	z.accept = accept
	z.on_drop = on_drop
	if parent:
		parent.add_child(z)
	return z


static func bg(path: String, fallback: Color, parent: Node) -> void:
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(t)
	else:
		var c := ColorRect.new()
		c.color = fallback
		c.size = Vector2(640, 360)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(c)
