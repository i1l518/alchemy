class_name IngredientWindow
extends GameWindow
## 재료 창. 가진 재료를 도구에 끌어다 놓아 손질한다. 화면 아래쪽에 뜬다.

const RECT := Rect2(56, 254, 576, 102)


func _init() -> void:
	setup("재료 (도구에 끌어다 놓기, 글자 = 손질한 도구)", RECT)


func _build() -> void:
	var grid := ItemGrid.new()
	grid.filter = func(it): return it["kind"] == "ingredient"
	grid.columns = 16
	grid.position = Vector2(6, CONTENT_Y)
	grid.size = Vector2(RECT.size.x - 12, RECT.size.y - CONTENT_Y - 6)
	add_child(grid)
