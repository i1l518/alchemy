class_name ShopLight
extends Node
## 상점 배경의 빛. 시계를 따라 레이어 투명도를 바꾸고, 영업이 끝나면 빛을 빠르게 흘려보낸다.
## (상점 화면·빛 명세서 3장, 5장)

const FLOW_SECONDS := 1.5
const OUTSIDE := {
	"day": preload("res://art/bg/shop/01_outside_day.png"),
	"sunset": preload("res://art/bg/shop/01_outside_sunset.png"),
	"evening": preload("res://art/bg/shop/01_outside_evening.png"),
	"dawn": preload("res://art/bg/shop/01_outside_dawn.png"),
}

@export var sun_layers: Array[Sprite2D] = []
@export var sunset_layers: Array[Sprite2D] = []
@export var night_layers: Array[Sprite2D] = []
@export var outside: Sprite2D
@export var outside_next: Sprite2D
@export var lamp: Sprite2D

var held := false   ## 켜 두면 시계가 넘어가도 빛이 그대로 있다 (빛 흐름 준비)


func _ready() -> void:
	Clock.time_changed.connect(follow_clock)
	follow_clock()


func follow_clock() -> void:
	if not held:
		show_at(Clock.DAY_START + Clock.total_minutes)


## minute = 첫날 00:00부터 센 분 (하루를 넘어도 된다).
func show_at(minute: float) -> void:
	var s := ShopLightTable.sample(minute)
	_set_alpha(sun_layers, s["sun"])
	_set_alpha(sunset_layers, s["sunset"])
	_set_alpha(night_layers, s["night"])
	outside.texture = OUTSIDE[s["outside"]]
	outside_next.texture = OUTSIDE[s["outside_next"]]
	outside_next.modulate.a = s["mix"]
	lamp.frame = 1 if s["lamp_on"] else 0


## 빛만 from → to로 흘려보낸다 (둘 다 Clock.total_minutes 값). 끝나면 다시 시계를 따라간다.
func flow(from_total: int, to_total: int) -> void:
	held = true
	var tween := create_tween()
	tween.tween_method(show_at, float(Clock.DAY_START + from_total), float(Clock.DAY_START + to_total), FLOW_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	held = false
	follow_clock()


func _set_alpha(layers: Array[Sprite2D], alpha: float) -> void:
	for layer in layers:
		layer.modulate.a = alpha
