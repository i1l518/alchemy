extends Control
## 화면 전환 담당. 상점·작업실·침실·외출·탐험·결과 화면을 갈아 끼운다.

const SCREENS := {
	"shop": "res://scenes/shop/shop.tscn",
	"workshop": "res://scenes/workshop/workshop.tscn",
	"bedroom": "res://scenes/bedroom/bedroom.tscn",
	"outing": "res://scenes/outing/outing.tscn",
	"explore": "res://scenes/explore/explore.tscn",
	"result": "res://scenes/result/result.tscn",
}

@onready var screen_root: Control = $ScreenRoot
@onready var hud: HUD = $HUD

var current: Node
var current_id := ""
var _held_results: Array = []   ## 빛 흐름이 끝날 때까지 미뤄 둔 하루 결과


func _enter_tree() -> void:
	get_tree().root.theme = UITheme.build()   # 자식이 준비되기 전에. 툴팁까지 같은 모양이 된다


func _ready() -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	hud.navigate.connect(_on_navigate)
	Game.game_over.connect(_on_game_over)
	Game.day_ended.connect(_on_day_ended)
	show_screen("shop")


## 상점에서 빛이 흐르는 중이면 하루 결과 창을 그 뒤로 미룬다.
func _on_day_ended(summary: Dictionary) -> void:
	if current and current.has_method("holds_day_result") and current.holds_day_result():
		_held_results.append(summary)
		return
	_show_day_result(summary)


func _show_held_results() -> void:
	for summary in _held_results:
		_show_day_result(summary)
	_held_results.clear()


func _show_day_result(summary: Dictionary) -> void:
	add_child(DayResult.create(summary))
	Clock.set_paused("day_result", true)


## 상단 바·집 배치도·숫자 키로 이동. 지금 있는 방이면 다시 불러오지 않는다 (만들던 물약이 취소되지 않게).
func _on_navigate(id: String) -> void:
	if id != current_id:
		show_screen(id)


func show_screen(id: String, args := {}) -> void:
	hud.close_windows()
	Clock.exploring = id == "explore"
	current_id = id
	if current:
		current.queue_free()
	current = load(SCREENS[id]).instantiate()
	current.set_meta("args", args)
	screen_root.add_child(current)
	if current.has_signal("request_screen"):
		current.request_screen.connect(show_screen)
	if current.has_signal("lock_nav"):
		current.lock_nav.connect(hud.set_locked)
	if current.has_signal("day_result_ready"):
		current.day_result_ready.connect(_show_held_results)
	hud.screen_id = id
	hud.set_locked(false)
	hud.visible = id != "result"
	_show_held_results()


func restart() -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	show_screen("shop")


func _on_game_over(reason: String) -> void:
	show_screen.call_deferred("result", {"reason": reason})
