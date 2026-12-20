extends Control
## 화면 전환 담당. 상점·작업실·제조실·외출·탐험·결과 화면을 갈아 끼운다.

const SCREENS := {
	"shop": "res://scenes/shop/shop.tscn",
	"workshop": "res://scenes/workshop/workshop.tscn",
	"brewery": "res://scenes/brewery/brewery.tscn",
	"outing": "res://scenes/outing/outing.tscn",
	"explore": "res://scenes/explore/explore.tscn",
	"result": "res://scenes/result/result.tscn",
}

@onready var screen_root: Control = $ScreenRoot
@onready var hud: HUD = $HUD

var current: Node


func _ready() -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	hud.navigate.connect(show_screen)
	Game.game_over.connect(_on_game_over)
	Game.day_ended.connect(_on_day_ended)
	show_screen("shop")


func _on_day_ended(summary: Dictionary) -> void:
	add_child(DayResult.create(summary))
	Clock.set_paused("day_result", true)


func show_screen(id: String, args := {}) -> void:
	if current:
		current.queue_free()
	current = load(SCREENS[id]).instantiate()
	current.set_meta("args", args)
	screen_root.add_child(current)
	if current.has_signal("request_screen"):
		current.request_screen.connect(show_screen)
	if current.has_signal("lock_nav"):
		current.lock_nav.connect(hud.set_locked)
	hud.set_locked(false)
	hud.visible = id != "result"
	Clock.exploring = id == "explore"


func restart() -> void:
	Game.reset()
	Clock.reset()
	Selling.reset()
	show_screen("shop")


func _on_game_over(reason: String) -> void:
	show_screen.call_deferred("result", {"reason": reason})
