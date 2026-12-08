class_name Hologram
extends Control
## 주인공 카드 위에 뜨는 홀로그램. 픽셀 아트가 들어오기 전까지 코드로 그린다.
## state: "idle" 제자리에서 둥실, "walk" 걷기 (카드를 끌 때), "attack" 허공에 공격 (전투 중)
## 직업 = 동작: 전사는 칼을 휘두르고, 마법사는 마법진을 그리고, 힐러는 신성한 빛을 내뿜는다.
## 견습 연금술사는 물약병을 던진다.

const COLOR := Color(0.45, 0.95, 1.0)
const ATTACK_PERIOD := 0.6

@export var state := "idle"
@export var job := "warrior"
## 끌려다니는 동안 움직이는 방향을 보게 한다.
@export var auto_face := false

var facing := 1.0
var _t := 0.0
var _last_x := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(24, 30)
	mouse_filter = MOUSE_FILTER_IGNORE
	_last_x = global_position.x


func _process(delta: float) -> void:
	# 전투 모션은 게임 시간을 따른다 (일시정지하면 멈춤).
	_t += Game.dt if state == "attack" else delta
	if auto_face:
		var dx := global_position.x - _last_x
		if absf(dx) > 0.5:
			facing = signf(dx)
		_last_x = global_position.x
	queue_redraw()


func _draw() -> void:
	var cx := size.x / 2.0
	var base := size.y - 2.0
	var alpha := 0.7 + 0.12 * sin(_t * 23.0)
	var glitch := 1.0 if fmod(_t, 2.3) < 0.06 else 0.0
	var c := Color(COLOR, alpha)

	# 바닥 발광기와 빛기둥
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 6, base), Vector2(cx + 6, base), Vector2(cx + 9, 2), Vector2(cx - 9, 2)]),
		Color(COLOR, 0.07))
	draw_rect(Rect2(cx - 7, base, 14, 2), Color(COLOR, 0.55))

	draw_set_transform(Vector2(cx * (1.0 - facing) + glitch, 0), 0.0, Vector2(facing, 1))
	var bob := 0.0
	if state == "idle":
		bob = roundf(sin(_t * 2.5))
	elif state == "walk":
		bob = roundf(absf(sin(_t * 10.0)))
	var top := base - 21.0 + bob
	var hip := Vector2(cx, top + 12)
	var shoulder := top + 6

	# 머리와 몸
	draw_rect(Rect2(cx - 2, top, 4, 4), c)
	draw_rect(Rect2(cx - 2, top + 5, 4, 7), c)

	# 다리
	var swing := sin(_t * 10.0) * 3.0 if state == "walk" else 0.0
	var stance := 1.5 if state == "attack" else 0.0
	draw_line(hip + Vector2(-1, 0), Vector2(cx - 1 + swing - stance, base - 1), c, 2)
	draw_line(hip + Vector2(1, 0), Vector2(cx + 1 - swing + stance, base - 1), c, 2)

	# 뒷팔
	draw_line(Vector2(cx - 2, shoulder), Vector2(cx - 3 - swing * 0.6, top + 11), c, 2)

	# 앞팔 + 무기
	if state == "attack":
		_draw_attack(cx, shoulder, top, c)
	else:
		draw_line(Vector2(cx + 2, shoulder), Vector2(cx + 3 + swing * 0.6, top + 11), c, 2)

	# 주사선
	draw_set_transform(Vector2.ZERO)
	for y in range(int(top), int(base), 2):
		draw_rect(Rect2(cx - 10, y, 20, 1), Color(0, 0, 0, 0.22))


func _draw_attack(cx: float, shoulder: float, top: float, c: Color) -> void:
	var f := fmod(_t, ATTACK_PERIOD) / ATTACK_PERIOD
	var start := Vector2(cx + 2, shoulder)
	var hand: Vector2
	if f < 0.45:                       # 치켜들기
		hand = start + Vector2(-1, -6)
	elif f < 0.7:                      # 내리치기 / 내지르기
		hand = start + Vector2(6, 1)
	else:                              # 거두기
		hand = start + Vector2(4, 5)
	draw_line(start, hand, c, 2)

	if job == "healer":
		if f >= 0.45 and f < 0.9:
			var glow := hand + Vector2(3, -1)
			var reach := 2.0 + (f - 0.45) * 8.0
			for i in 8:
				var dir := Vector2.RIGHT.rotated(TAU * i / 8.0)
				draw_line(glow + dir * 1.5, glow + dir * reach, Color(1.0, 0.95, 0.6, c.a * 0.9), 1)
	elif job == "apprentice":
		if f >= 0.45:
			var fly := (f - 0.45) / 0.55
			var flask := hand + Vector2(10 * fly, -4 * sin(fly * PI))
			draw_rect(Rect2(flask, Vector2(2, 3)), c)
	elif job == "mage":
		if f >= 0.45 and f < 0.9:
			var r := 2.0 + (f - 0.45) * 10.0
			draw_arc(hand + Vector2(r + 1, 0), r, 0, TAU, 12, c, 1)
			draw_rect(Rect2(hand + Vector2(r, -1), Vector2(2, 2)), c)
	else:
		var dir := (hand - start).normalized()
		draw_line(hand, hand + dir * 7, Color(c, c.a + 0.2), 1)
		if f >= 0.45 and f < 0.7:      # 베기 궤적
			draw_arc(start, 9, -1.2, 0.6, 8, Color(c, 0.35), 1)
