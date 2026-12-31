extends Control
## 작업실. 재료를 도구에 끌어다 놓아 손질하고, 솥으로 물약을 만든다.
## (작업실·자동 작업실·침실 화면 명세서 3장)

signal lock_nav(locked: bool)   ## 손질을 시작하면 끝날 때까지 방 이동을 막는다

const TOOL_RECTS := {
	"dryer": Rect2(14, 88, 132, 78),
	"knife": Rect2(16, 172, 130, 76),
	"mortar": Rect2(156, 156, 124, 92),
	"pot": Rect2(286, 172, 144, 76),
}
const INGREDIENT_BUTTON_POS := Vector2(8, 334)

@onready var light: RoomLight = $Background/Light

var station: BrewStation
var ingredient_window: GameWindow
var _ingredient_button: Button


func _ready() -> void:
	for tool in TOOL_RECTS:
		var spot := ToolSpot.create(tool, TOOL_RECTS[tool], self)
		spot.plan = func(): return station.plan
		add_child(spot)
	station = BrewStation.create(self, [$Background/CauldronDay, $Background/CauldronNight])
	add_child(station)
	_ingredient_button = UI.button("재료", INGREDIENT_BUTTON_POS, _toggle_ingredients, self)
	_ingredient_button.focus_mode = FOCUS_NONE
	_toggle_ingredients()


func _toggle_ingredients() -> void:
	ingredient_window = GameWindow.toggle(ingredient_window, IngredientWindow.new, self)
