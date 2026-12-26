class_name CustomerView
extends Control
## 카운터 뒤에 선 손님 그림. 그림이 없으면 색 박스와 이름. 카운터 레이어보다 뒤에 놓인다.


## c = Selling.current. 비어 있으면 아무도 안 보인다.
func show_customer(c: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	if c.is_empty():
		return
	var id: String = {"normal": c.get("id", ""), "request": "request_" + c.get("id", ""), "informant": "informant"}[c["type"]]
	var path := "res://art/customers/%s.png" % id
	if ResourceLoader.exists(path):
		var picture := TextureRect.new()
		picture.texture = load(path)
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(picture)
		return
	var box := ColorRect.new()
	box.color = ItemIcon.placeholder_color(id).darkened(0.2)
	box.size = size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	UI.label(_name_of(c), Vector2(4, 4), box)


static func _name_of(c: Dictionary) -> String:
	match c["type"]:
		"normal":
			return DB.customers[c["id"]]["name"]
		"request":
			return DB.custom_requests[c["id"]]["client"]
	return Informant.NAME
