extends Control
## 작업실. 재료를 도구에 끌어다 놓아 손질하고, 솥으로 물약을 만든다.
## (작업실·자동 작업실·침실 화면 명세서 3장) 제조 중에는 재료 창 자리에 제조 칸이 뜬다.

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
		add_child(ToolSpot.create(tool, TOOL_RECTS[tool], self))
	station = BrewStation.create(self, [$Background/CauldronDay, $Background/CauldronNight])
	station.crafting_changed.connect(_on_crafting_changed)
	add_child(station)
	_ingredient_button = UI.button("재료", INGREDIENT_BUTTON_POS, _toggle_ingredients, self)
	_ingredient_button.focus_mode = FOCUS_NONE
	_toggle_ingredients()


func _toggle_ingredients() -> void:
	ingredient_window = GameWindow.toggle(ingredient_window, IngredientWindow.new, self)


## 재료 창과 제조 칸은 같은 자리라 번갈아 보인다.
func _on_crafting_changed(active: bool) -> void:
	_ingredient_button.disabled = active
	if GameWindow.is_open(ingredient_window) == active:
		_toggle_ingredients()
