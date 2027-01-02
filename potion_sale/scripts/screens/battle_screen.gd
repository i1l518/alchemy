class_name BattleScreen
extends Control
## 전투 화면 (정면 시점). 탐험 화면 위에 덮이고, 끝나서 "계속"을 누르면 finished를 보내고 사라진다.
## 규칙은 Battle이 맡고, 여기서는 명령을 받아 전달하고 그리기만 한다.

signal finished

const SCENE := "res://scenes/battle/battle.tscn"
const ENEMY_Y := 62.0
const PANEL := Rect2(8, 244, 624, 110)
const LOG_RECT := Rect2(92, 8, 330, 94)
const STATUS_X := 440.0
const MAX_LINES := 7
const RESULT_TEXT := {"won": "이겼다!", "lost": "쓰러졌다...", "fled": "도망쳤다."}

var battle: Battle
var _views: Array[EnemyView] = []
var _menu: CommandMenu
var _log: Label
var _status: Label
var _hint: Label
var _pending: Callable          ## 목표를 고르면 부를 행동. 고르는 중이 아니면 빈 Callable
var _next: Button


static func open(parent: Node, fight: Battle, bg_path: String, bg_color: Color) -> BattleScreen:
	var s: BattleScreen = load(SCENE).instantiate()
	s.battle = fight
	UI.bg(bg_path, bg_color, s)
	parent.add_child(s)
	return s


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = MOUSE_FILTER_STOP
	var x := (size.x - EnemyView.SIZE.x * battle.enemies.size()) / 2.0
	for e in battle.enemies:
		var v := EnemyView.create(e)
		v.position = Vector2(x, ENEMY_Y)
		v.pressed.connect(_on_enemy_pressed.bind(e))
		add_child(v)
		_views.append(v)
		x += EnemyView.SIZE.x
	_hint = UI.label("", Vector2(0, 226), self, "TitleLabel")
	_hint.size.x = size.x
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	var panel := UI.panel(PANEL, self)
	_log = UI.label("", LOG_RECT.position, panel)
	_log.size = LOG_RECT.size
	_log.clip_text = true
	_log.text = "%s이(가) 나타났다!" % ", ".join(battle.enemies.map(func(e): return e["data"]["name"]))
	_status = UI.label("", Vector2(STATUS_X, 10), panel)
	_menu = CommandMenu.new()
	_menu.battle = battle
	_menu.position = Vector2(10, 10)
	panel.add_child(_menu)
	_menu.skill_chosen.connect(_on_skill)
	_menu.throw_chosen.connect(func(p): _ask_target(func(e): battle.throw_potion(p, e)))
	_menu.drink_chosen.connect(_on_drink)
	_menu.flee_chosen.connect(func(): _do(battle.flee))
	_menu.list_toggled.connect(func(on): _log.visible = not on)
	_next = UI.button("계속", Vector2(540, 82), _leave, panel, "PrimaryButton")
	_next.visible = false
	_refresh()
	_menu.start_turn()


# ---------------- 명령 ----------------

func _on_skill(id: String) -> void:
	if DB.battle_skills[id]["kind"] == "guard":
		_do(battle.use_skill.bind(id))
	else:
		_ask_target(func(e): battle.use_skill(id, e))


## 어제도 각성제를 마셨으면 한 번 더 묻는다.
func _on_drink(potion: Dictionary) -> void:
	if potion["id"] == "stimulant" and Clock.stimulant_yesterday and not Clock.stimulant_today:
		ConfirmPopup.open(self, "어제도 각성제를 마셨다. 이틀 연속으로 마시면 심장이 멈출 것이다.\n그래도 마실까?",
			func(): _do(battle.drink_potion.bind(potion)), func(): pass, "마신다", "안 마신다")
		return
	_do(battle.drink_potion.bind(potion))


## 적이 하나면 바로, 여럿이면 누구에게 할지 고른다.
func _ask_target(action: Callable) -> void:
	var targets := battle.alive()
	if targets.size() == 1:
		_do(action.bind(targets[0]))
		return
	_pending = action
	_hint.text = "누구에게? (Esc: 취소)"
	for v in _views:
		v.set_choosable(v.enemy["hp"] > 0)
	for v in _views:
		if v.enemy["hp"] > 0:
			v.grab_focus()
			break


func _on_enemy_pressed(enemy: Dictionary) -> void:
	if _pending.is_valid():
		_do(_pending.bind(enemy))


func _do(action: Callable) -> void:
	_stop_choosing()
	_menu.close_list()
	action.call()
	_refresh()
	if battle.result == "":
		_menu.start_turn()
	elif battle.result != Battle.ENDED:
		_menu.set_enabled(false)
		_hint.text = RESULT_TEXT[battle.result]
		_next.visible = true
		_next.grab_focus()


func _stop_choosing() -> void:
	_pending = Callable()
	_hint.text = ""
	for v in _views:
		v.set_choosable(false)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and battle.result == "":
		_stop_choosing()
		_menu.start_turn()
		get_viewport().set_input_as_handled()


func _leave() -> void:
	queue_free()
	finished.emit()


# ---------------- 그리기 ----------------

func _refresh() -> void:
	for v in _views:
		v.refresh()
		v.set_choosable(false)
	if not battle.lines.is_empty():
		_log.text = "\n".join(battle.lines.slice(-MAX_LINES))
	var mine := "중독" if battle.poisoned else ""
	var states := BattleStatus.text(battle.states)
	if states != "":
		mine += ("\n" if mine != "" else "") + states
	_status.text = "HP %d / %d\nMP %d / %d\n%s" % [Game.hp, Game.MAX_HP, Game.mp, Game.MAX_MP, mine]
