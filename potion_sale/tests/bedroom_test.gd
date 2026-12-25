extends Node
## 침실 화면 테스트. 실행: godot --headless --path . res://tests/bedroom_test.tscn

var fails := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main.show_screen("bedroom")
	await get_tree().process_frame
	var room: Control = main.current
	check(room.light.night_layers.size() == 1 and room.light.outside_textures.size() == 4, "scene layers connected")
	check(not room.bed.get_rect().has_point(Vector2(400, 155)) and room.bed.get_rect().has_point(Vector2(400, 200)), "wall above bed not clickable")
	# 침대로 자기
	Game.set_hp(40)
	var t0 := Clock.total_minutes
	check(room.bed.tooltip_text == "잠자기 (8시간, HP 모두 회복)", "bed says sleep 8h: %s" % room.bed.tooltip_text)
	room.bed.pressed.emit()
	check(Clock.total_minutes == t0 + Clock.SLEEP_MINUTES and Game.hp == Game.MAX_HP, "slept 8h, HP full")
	# 하루 한 번
	check(room.bed.tooltip_text == "오늘은 더 잘 수 없다", "bed says no")
	t0 = Clock.total_minutes
	room.bed.pressed.emit()
	check(Clock.total_minutes == t0, "no second sleep")
	# 각성제: 06:00에 안 쓰러지지만, 잘 수는 있다
	Clock.slept_today = false
	Clock.drink_stimulant()
	check(room.bed.tooltip_text.begins_with("잠자기"), "stimulant: bed still says sleep")
	Game.set_hp(40)
	var day := Clock.day
	Clock.advance(Clock.minutes_to_dawn())
	check(Clock.day == day + 1 and Clock.time_text() == "06:00" and Game.hp == 40, "stimulant: no forced sleep at dawn")
	Clock.stimulant_today = true
	t0 = Clock.total_minutes
	room.bed.pressed.emit()
	check(Clock.total_minutes == t0 + Clock.SLEEP_MINUTES and Game.hp == Game.MAX_HP, "stimulant: can sleep")
	print("BEDROOM DONE, fails=", fails)
	get_tree().quit(fails)
