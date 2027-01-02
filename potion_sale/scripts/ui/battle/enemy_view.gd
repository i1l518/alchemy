class_name EnemyView
extends Button
## 전투 화면의 적 하나: 행동 예고, 그림(없으면 색 상자), 이름, HP 막대, 걸린 상태. 목표를 고를 때만 눌린다.

const SIZE := Vector2(140, 156)
const PICTURE := Rect2(38, 22, 64, 72)
const BAR := Rect2(20, 114, 100, 6)
const INTENT_COLORS := {"attack": Color("e9e4d0"), "strong": Color("ff9d76"), "ready": Color("e8c27a"), "screech": Color("c3b4c0")}
const HP_COLOR := Color("be5a5a")
const BACK_COLOR := Color("382b47")
const FLASH := Color(2.0, 2.0, 2.0)
const FLASH_SEC := 0.25

var enemy: Dictionary
var _intent: Label
var _states: Label
var _hp_text: Label
var _hp_bar: ColorRect
var _picture: Control
var _shown_hp := 0


static func create(e: Dictionary) -> EnemyView:
	var v := EnemyView.new()
	v.enemy = e
	return v


func _ready() -> void:
	custom_minimum_size = SIZE
	flat = true
	_shown_hp = enemy["hp"]
	_intent = _line(4)
	_intent.add_theme_color_override("font_outline_color", Color.BLACK)
	_intent.add_theme_constant_override("outline_size", 4)
	_picture = _make_picture()
	add_child(_picture)
	var title := _line(97)
	title.text = enemy["data"]["name"]
	title.theme_type_variation = "TitleLabel"
	_rect(BACK_COLOR, BAR)
	_hp_bar = _rect(HP_COLOR, BAR)
	_hp_text = _line(122)
	_states = _line(138)
	refresh()


func refresh() -> void:
	visible = enemy["hp"] > 0
	if not visible:
		return
	_intent.text = EnemyAI.intent_text(enemy)
	_intent.add_theme_color_override("font_color", INTENT_COLORS[EnemyAI.next_action(enemy)["kind"]])
	_hp_bar.size.x = BAR.size.x * enemy["hp"] / float(enemy["data"]["hp"])
	_hp_text.text = "HP %d / %d" % [enemy["hp"], enemy["data"]["hp"]]
	_states.text = BattleStatus.text(enemy["states"])
	if enemy["hp"] < _shown_hp:
		_picture.modulate = FLASH
		create_tween().tween_property(_picture, "modulate", Color.WHITE, FLASH_SEC)
	_shown_hp = enemy["hp"]


func set_choosable(on: bool) -> void:
	disabled = not on
	focus_mode = FOCUS_ALL if on else FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if on else CURSOR_ARROW


func _make_picture() -> Control:
	var path := "res://art/enemies/%s.png" % enemy["data"]["id"]
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		t.position = PICTURE.position
		t.size = PICTURE.size
		t.mouse_filter = MOUSE_FILTER_IGNORE
		return t
	var box := ColorRect.new()
	box.color = ItemIcon.placeholder_color(enemy["data"]["id"])
	box.position = PICTURE.position
	box.size = PICTURE.size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	return box


func _rect(color: Color, rect: Rect2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = rect.position
	r.size = rect.size
	r.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _line(y: float) -> Label:
	var l := UI.label("", Vector2(0, y), self)
	l.size.x = SIZE.x
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
