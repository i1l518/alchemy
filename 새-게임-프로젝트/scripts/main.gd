extends Control
## 상단 탭(또는 숫자키 1·2·3)으로 공방, 가게, 던전 지도 화면을 전환한다.

const SCREENS := [
	{"name": "공방", "scene": preload("res://scenes/workshop.tscn")},
	{"name": "가게", "scene": preload("res://scenes/shop.tscn")},
	{"name": "던전 지도", "scene": preload("res://scenes/map.tscn")},
	{"name": "스킬", "scene": preload("res://scenes/skills.tscn")},
]

var _screens: Array[Control] = []
var _tabs: Array[Button] = []
var _status: Label
var _clock: Label
var _pause_button: Button
var _end_panel: PanelContainer


func _ready() -> void:
	var th := Theme.new()
	th.default_font_size = 12
	theme = th

	var bg := ColorRect.new()
	bg.color = Color("1d1a24")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var bar := HBoxContainer.new()
	root.add_child(bar)
	for i in SCREENS.size():
		var tab := Button.new()
		tab.text = "%d %s" % [i + 1, SCREENS[i].name]
		tab.toggle_mode = true
		tab.focus_mode = FOCUS_NONE
		tab.pressed.connect(show_screen.bind(i))
		bar.add_child(tab)
		_tabs.append(tab)

	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var stats := Label.new()
	bar.add_child(stats)
	var update_stats := func() -> void:
		stats.text = "%d gold · 명성 %.1f  " % [Game.gold, Game.reputation]
	Game.stats_changed.connect(update_stats)
	update_stats.call()

	_build_status_bar(root)

	var holder := Control.new()
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	holder.clip_contents = true
	root.add_child(holder)
	for s in SCREENS:
		var screen: Control = s.scene.instantiate()
		holder.add_child(screen)
		_screens.append(screen)

	_status = Label.new()
	_status.text = "재료나 물약을 끌어다 놓아 보세요."
	_status.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	root.add_child(_status)
	Game.message_posted.connect(func(text: String) -> void: _status.text = text)

	_build_end_panel()
	Game.game_ended.connect(_on_game_ended)
	show_screen(0)


## 시계, 피로도, 빚 + 일시정지·잠자기·빚 갚기 버튼
func _build_status_bar(root: Control) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 11)
	bar.add_child(_clock)

	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(spacer)

	_pause_button = UI.button("일시정지", Game.toggle_pause)
	_pause_button.tooltip_text = "스페이스바"
	bar.add_child(_pause_button)
	bar.add_child(UI.button("잠자기", func() -> void: Game.sleep()))

	var repay := MenuButton.new()
	repay.text = "빚 갚기"
	repay.flat = false
	var menu := repay.get_popup()
	for amount in [100, 500, 1000]:
		menu.add_item("%d gold" % amount, amount)
	menu.add_item("가진 돈 전부", 0)
	menu.id_pressed.connect(func(id: int) -> void: Game.repay(id if id > 0 else Game.gold))
	bar.add_child(repay)


func _process(_delta: float) -> void:
	var debt_text := "빚 없음" if Game.debt <= 0 else "빚 %d (기한 D-%d)" % [Game.debt, Game.deadline_days_left()]
	_clock.text = "  %s · 피로 %d/%d · %s" % [Game.clock_text(), Game.fatigue, Game.max_fatigue(), debt_text]
	_clock.add_theme_color_override("font_color", Color("e74c3c") if Game.fatigue >= 80 else Color.WHITE)
	_pause_button.text = "계속" if Game.paused else "일시정지"


func _build_end_panel() -> void:
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(PRESET_FULL_RECT)
	_end_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.09, 0.96)
	_end_panel.add_theme_stylebox_override("panel", style)
	add_child(_end_panel)


func _on_game_ended(kind: String) -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(box)

	var title := Label.new()
	title.text = "파산" if kind == "bankrupt" else "프로토타입 끝 (%d주)" % Game.PROTOTYPE_WEEKS
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var body := Label.new()
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.text = "남은 빚 %d gold\n가진 돈 %d gold\n번 돈 합계 %d gold\n명성 %.1f\n해결한 의뢰 %d / %d" % [
		Game.debt, Game.gold, Game.total_earned, Game.reputation,
		Game.solved_requests.size(), DB.CUSTOM_REQUESTS.size()]
	box.add_child(body)

	var again := UI.button("처음부터", _restart)
	again.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(again)
	_end_panel.visible = true


func _restart() -> void:
	Game.reset()
	get_tree().reload_current_scene()


func show_screen(index: int) -> void:
	for i in _screens.size():
		_screens[i].visible = i == index
		_tabs[i].button_pressed = i == index


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: show_screen(0)
			KEY_2: show_screen(1)
			KEY_3: show_screen(2)
			KEY_4: show_screen(3)
			KEY_SPACE: Game.toggle_pause()
