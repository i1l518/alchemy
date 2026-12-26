class_name PotionWindow
extends GameWindow
## 물약 창. 가진 물약을 손님에게 끌어다 놓아 판다. 각성제를 마시는 칸도 있다.
## 손님을 가리지 않게 화면 아래쪽에 뜬다.

const RECT := Rect2(96, 254, 448, 102)
const DRINK_W := 76.0


func _init() -> void:
	setup("물약", RECT, "손님에게 끌어다 놓기")


func _build() -> void:
	var grid := ItemGrid.new()
	grid.filter = func(it): return it["kind"] == "potion"
	grid.columns = 10
	grid.position = Vector2(8, CONTENT_Y)
	grid.size = Vector2(RECT.size.x - DRINK_W - 24, RECT.size.y - CONTENT_Y - 8)
	add_child(grid)
	var zone := UI.drop_zone(Rect2(RECT.size.x - DRINK_W - 8, CONTENT_Y, DRINK_W, RECT.size.y - CONTENT_Y - 8),
		func(it, _src): return it["kind"] == "potion" and it["id"] == "stimulant",
		_drink, self)
	var l := UI.label("각성제\n마시기", Vector2(0, 23), zone, "MutedLabel")
	l.size.x = DRINK_W
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _drink(item: Dictionary, _src: String) -> void:
	if Clock.drink_stimulant():
		Game.remove_item(item)
