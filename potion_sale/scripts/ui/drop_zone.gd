class_name DropZone
extends Panel
## 아이템을 받는 칸. accept(item, source) -> bool, on_drop(item, source).

var accept: Callable = func(_it, _src): return true
var on_drop: Callable = func(_it, _src): pass


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("item") and accept.call(data["item"], data["source"])


func _drop_data(_pos: Vector2, data: Variant) -> void:
	on_drop.call(data["item"], data["source"])
