extends Control
## 침실. 침대를 클릭하면 바로 잔다 (작업실·자동 작업실·침실 화면 명세서 4장).

const BED_RECT := Rect2(320, 178, 272, 102)   ## 이불과 베개가 있는 곳. 위쪽 빈 벽은 뺀다

@onready var light: RoomLight = $Background/Light

var bed := TextureButton.new()


func _ready() -> void:
	bed.position = BED_RECT.position
	bed.size = BED_RECT.size
	bed.focus_mode = FOCUS_NONE
	bed.pressed.connect(Clock.sleep)
	add_child(bed)
	Clock.time_changed.connect(_refresh)
	_refresh()


## 못 자는 날에도 설명은 떠야 해서 버튼을 끄지는 않는다. Clock.sleep()이 알아서 막는다.
func _refresh() -> void:
	var can := Clock.can_sleep()
	bed.tooltip_text = "잠자기 (8시간, HP 모두 회복)" if can else "오늘은 더 잘 수 없다"
	bed.mouse_default_cursor_shape = CURSOR_POINTING_HAND if can else CURSOR_ARROW
