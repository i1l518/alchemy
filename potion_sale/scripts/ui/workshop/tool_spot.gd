class_name ToolSpot
extends DropSpot
## 손질 도구 하나 (칼·절구·냄비·건조대). 재료를 놓으면 개수를 고르고 손질을 시작한다.
## 누르면 넣을 재료 창(ToolWindow)이 옆에 뜬다.
## 도구 설명은 마우스를 올리면 나온다. 건조대는 남은 시간을 그림 아래에 늘 보여 준다.

const TIMES_SHOWN := 3    ## 건조대 아래에 보여 줄 묶음 수. 나머지는 "외 n묶음", 전체는 설명에서 본다
const TIMES_Y := 28.0

var tool := ""
var host: Control         ## 개수 창과 조작 패널을 띄울 화면
var plan: Callable = func(): return {}   ## 레시피북에서 고른 제조 기록 (없으면 {})
var _window: GameWindow
var _times: Label


static func create(tool_id: String, rect: Rect2, screen: Control) -> ToolSpot:
	var s := ToolSpot.new()
	s.tool = tool_id
	s.host = screen
	s.position = rect.position
	s.size = rect.size
	return s


func _ready() -> void:
	accept = func(it, src): return src == "inventory" and it["kind"] == "ingredient" and not it["processed"]
	suits = _suits
	on_drop = func(it, _src): _on_item(it)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	gui_input.connect(_on_input)
	if tool == "dryer":
		_times = UI.label("", Vector2(2, TIMES_Y), self)
		_times.add_theme_constant_override("line_spacing", 1)
		_times.add_theme_color_override("font_outline_color", Color.BLACK)
		_times.add_theme_constant_override("outline_size", 4)
		_times.mouse_filter = MOUSE_FILTER_IGNORE
	Game.changed.connect(_refresh)
	Clock.time_changed.connect(_refresh)
	_refresh()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_window = GameWindow.toggle(_window, func(): return ToolWindow.create(tool, Rect2(position, size), plan.call()), host)


## 손질할 수 있고 개수도 충분한가. 아니어도 놓을 수는 있고, 놓으면 이유를 알려 준다.
func _suits(item: Dictionary) -> bool:
	if Preprocess.check(item) != "":
		return false
	return Preprocess.max_input(item, tool) >= (1 if tool == "dryer" else Preprocess.min_input(tool))


func _on_item(item: Dictionary) -> void:
	var err := Preprocess.check(item)
	if err != "":
		Game.notify(err)
	elif tool == "dryer":
		_ask_drying(item)
	else:
		_ask_manual(item)


func _ask_drying(item: Dictionary) -> void:
	var maxv := Preprocess.max_input(item, tool)
	if maxv < 1:
		Game.notify("건조대가 꽉 찼다.")
		return
	CountPopup.open(host, "%s 몇 개 널까?" % _name_of(item), maxv,
		func(n): Preprocess.start_drying(Preprocess.pick(item, n)), 1,
		func(n): return "%s 뒤 %d개 (재료 %s)\n%s" % [Clock.duration_text(Preprocess.dry_time(Preprocess.tool_data(tool)["dry_minutes"])), n, Quality.name_of(Preprocess.finished_quality(Preprocess.pick(item, n), int(Preprocess.tool_data(tool)["quality_change"]))), _tag_change(item)])


func _ask_manual(item: Dictionary) -> void:
	var maxv := Preprocess.max_input(item, tool)
	var minv := Preprocess.min_input(tool)
	if maxv < minv:
		Game.notify("%s은(는) %d개 이상 넣어야 1개가 나온다." % [Preprocess.tool_data(tool)["name"], minv])
		return
	CountPopup.open(host, "%s 몇 개 넣을까?" % _name_of(item), maxv,
		func(n): _open_panel(Preprocess.pick(item, n)), minv,
		func(n): return "→ %d개 (재료 %s)\n%s" % [Preprocess.output_count(tool, n), Quality.name_of(Preprocess.result_quality(Preprocess.pick(item, n))), _tag_change(item)])


## 첫 조작 뒤에는 다른 방으로 가서 취소할 수도 없다.
func _open_panel(batch: Array) -> void:
	var p := ManualPanel.open(host, tool, batch)
	if host.has_signal("lock_nav"):
		p.busy.connect(func(on): host.emit_signal("lock_nav", on))


## 손질하면 바뀔 태그.
func _tag_change(item: Dictionary) -> String:
	var tags: Dictionary = DB.ingredients[item["id"]]["tags"]
	return "지금: %s\n손질 뒤: %s" % [ItemIcon.tag_text(tags), ItemIcon.tag_text(PrepTags.apply(tags, tool))]


func _name_of(item: Dictionary) -> String:
	return DB.ingredients[item["id"]]["name"]


func _refresh() -> void:
	if not is_inside_tree():
		return
	var e := Preprocess.tool_data(tool)
	var text := "%s\n%s" % [e["name"], PrepTags.EFFECT_TEXT[tool]]
	if tool == "dryer":
		text += "\n%s, 한 번에 %d개" % [Clock.duration_text(Preprocess.dry_time(e["dry_minutes"])), e["capacity"]]
		text += "\n재료 품질 %s" % CraftScore.change_text(int(e["quality_change"]))
	else:
		text += "\n%d%s, 나오는 양 ×%s" % [HouseLayout.manual_count(int(e["count"])), "바퀴" if tool == "mortar" else "번", str(e["yield"])]
		if e["ease"] > 0:
			text += "\n실수 여유 +%d" % e["ease"]
	if _times:
		var lines := _drying_lines()
		var shown := lines.slice(0, TIMES_SHOWN)
		if lines.size() > TIMES_SHOWN:
			shown.append("외 %d묶음" % (lines.size() - TIMES_SHOWN))
		_times.text = "\n".join(shown)
		if not lines.is_empty():
			text += "\n" + "\n".join(lines)
	tooltip_text = text


## 빨리 끝나는 순서.
func _drying_lines() -> Array:
	var batches := Game.drying.duplicate()
	batches.sort_custom(func(a, b): return a["work_left"] < b["work_left"])
	return batches.map(func(b):
		var left := Preprocess.minutes_left(b)
		return "%s ×%d  %d:%02d 남음" % [_name_of(b["items"][0]), b["items"].size(), left / 60, left % 60])
