class_name UI
## 화면 코드에서 자주 쓰는 작은 생성 함수들.


static func label(text: String, pos: Vector2, size := 10, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	if parent:
		parent.add_child(l)
	return l


static func button(text: String, pos: Vector2, cb: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(cb)
	if parent:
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
