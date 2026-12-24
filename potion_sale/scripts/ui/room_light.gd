class_name RoomLight
extends Node
## 방 배경의 시간별 빛. 시계를 따라 레이어 투명도와 창밖 그림을 바꾼다.
## 시각별 값은 모든 방이 ShopLightTable을 같이 쓴다 (상점 화면·빛 명세서 3장).

@export var outside_textures := {}   ## "day", "sunset", "evening", "dawn" → 창밖 그림
@export var sun_layers: Array[Sprite2D] = []
@export var sunset_layers: Array[Sprite2D] = []
@export var night_layers: Array[Sprite2D] = []
@export var outside: Sprite2D
@export var outside_next: Sprite2D
@export var lamp: Sprite2D


func _ready() -> void:
	Clock.time_changed.connect(follow_clock)
	follow_clock()


func follow_clock() -> void:
	show_at(Clock.DAY_START + Clock.total_minutes)


## minute = 첫날 00:00부터 센 분 (하루를 넘어도 된다).
func show_at(minute: float) -> void:
	var s := ShopLightTable.sample(minute)
	_set_alpha(sun_layers, s["sun"])
	_set_alpha(sunset_layers, s["sunset"])
	_set_alpha(night_layers, s["night"])
	outside.texture = outside_textures[s["outside"]]
	outside_next.texture = outside_textures[s["outside_next"]]
	outside_next.modulate.a = s["mix"]
	lamp.frame = 1 if s["lamp_on"] else 0


func _set_alpha(layers: Array[Sprite2D], alpha: float) -> void:
	for layer in layers:
		layer.modulate.a = alpha
