class_name CauldronView
extends Control
## 솥 화면의 솥. 작업실과 같은 솥 시트를 쓴다 (0 = 빈 솥, 1 = 재료가 든 솥).
## 밤 그림의 진하기도 작업실과 같은 표(ShopLightTable)를 따른다.
## 뒤에는 작업실 배경의 벽난로를 같은 자리 맞춤으로 깐다. 벽난로 밖(책, 벽)은 안 보이게 자르고 양옆은 어둡게 둔다.

const DAY := preload("res://art/bg/workshop/05_cauldron_day_sheet.png")
const NIGHT := preload("res://art/bg/workshop/05_cauldron_night_sheet.png")
const BACK_DAY := preload("res://art/bg/workshop/02_back_day.png")
const BACK_NIGHT := preload("res://art/bg/workshop/02_back_night.png")
const FRAMES := 2
const ROOM_POS := Vector2(484, 116)                ## 작업실 배경에서 솥 그림의 왼쪽 위 (workshop_background.tscn)
const FIREPLACE := Rect2(446, 116, 182, 130)       ## 배경에서 벽난로가 있는 자리
const POT_POS := Vector2(48, 0)                    ## 이 칸 안의 솥 자리. 짝수라야 배경과 도트 칸이 맞는다
const SIDE := Color("2a2036")
const EDGE := Color("be955c")

var filled := false:
	set(value):
		filled = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Clock.time_changed.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SIDE)
	var frame := Vector2(DAY.get_width() / float(FRAMES), DAY.get_height())
	var at := Rect2(POT_POS, frame)
	var part := Rect2(Vector2(frame.x if filled else 0.0, 0.0), frame)
	var back_at := Rect2(at.position + FIREPLACE.position - ROOM_POS, FIREPLACE.size)
	var night: float = ShopLightTable.sample(Clock.DAY_START + Clock.total_minutes)["night"]
	var night_color := Color(1, 1, 1, night)
	# 배경을 낮·밤 다 섞은 뒤에 솥을 그린다. 순서가 바뀌면 밤 배경이 솥을 덮어 불빛이 비친다.
	draw_texture_rect_region(BACK_DAY, back_at, FIREPLACE)
	draw_texture_rect_region(BACK_NIGHT, back_at, FIREPLACE, night_color)
	draw_texture_rect_region(DAY, at, part)
	draw_texture_rect_region(NIGHT, at, part, night_color)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1), EDGE, false, 2.0)
