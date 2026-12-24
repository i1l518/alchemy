class_name CustomerView
extends Control
## 카운터 뒤에 선 손님 그림. 그림이 없으면 색 박스와 이름. 카운터 레이어보다 뒤에 놓인다.


## c = Selling.current. 비어 있으면 아무도 안 보인다.
func show_customer(c: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	if c.is_empty():
		return
	var normal: bool = c["type"] == "normal"
	var path := "res://art/customers/%s.png" % (c["id"] if normal else "request_" + c["id"])
	if ResourceLoader.exists(path):
		var picture := TextureRect.new()
		picture.texture = load(path)
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(picture)
		return
	var box := ColorRect.new()
	box.color = ItemIcon.placeholder_color(c["id"]).darkened(0.2)
	box.size = size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	var who: String = DB.customers[c["id"]]["name"] if normal else DB.custom_requests[c["id"]]["client"]
	UI.label(who, Vector2(4, 4), 9, box)
