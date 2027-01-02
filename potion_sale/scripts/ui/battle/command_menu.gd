class_name CommandMenu
extends Control
## 전투 명령 창. 왼쪽에 명령 5개, 고르면 오른쪽에 세부 목록. 결정하면 신호를 보낸다.
## 목표가 필요한 행동의 목표 고르기는 전투 화면이 한다.

signal skill_chosen(id: String)
signal throw_chosen(potion: Dictionary)
signal drink_chosen(potion: Dictionary)
signal flee_chosen
signal list_toggled(open: bool)   ## 목록이 열리면 전투 글을 가린다

const ROW := 19
const LIST_X := 82
const LIST_W := 330.0
const COLUMNS := 2
const NAMES := ["공격", "방어", "스킬", "물약", "도망"]

var battle: Battle
var _buttons: Array[Button] = []
var _list: Control


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var calls := [_attack, _open_guards, _open_skills, _open_potions, func(): flee_chosen.emit()]
	for i in NAMES.size():
		var b := UI.button(NAMES[i], Vector2(0, i * ROW - 2), calls[i], self, "SmallButton")
		b.size = Vector2(72, ROW - 1)
		_buttons.append(b)
	_list = Control.new()
	_list.position = Vector2(LIST_X, 0)
	_list.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_list)


func start_turn() -> void:
	close_list()
	set_enabled(true)
	_buttons[0].grab_focus()


func set_enabled(on: bool) -> void:
	for b in _buttons:
		b.disabled = not on


func close_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	list_toggled.emit(false)


func _attack() -> void:
	close_list()
	skill_chosen.emit("attack")


func _open_guards() -> void:
	_open_list(_skill_rows(func(s): return s["kind"] == "guard"))


func _open_skills() -> void:
	_open_list(_skill_rows(func(s): return s["kind"] != "guard" and s["id"] != "attack"))


func _skill_rows(keep: Callable) -> Array:
	var rows := []
	for id in Game.known_skills:
		var s: Dictionary = DB.battle_skills[id]
		if not keep.call(s):
			continue
		var cost := "  MP %d" % s["mp"] if s["mp"] > 0 else ""
		rows.append([s["name"] + cost, func(): skill_chosen.emit(id), Battle.why_not(id), _describe(s)])
	return rows


static func _describe(s: Dictionary) -> String:
	if s["kind"] == "guard":
		return "이번 턴 물리 피해 -%d%%, 마법 피해 -%d%%" % [roundi(s["cut"]["physical"] * 100), roundi(s["cut"]["magic"] * 100)]
	return "%s 위력 %d" % ["마법" if s["school"] == "magic" else "물리", s["power"]]


func _open_potions() -> void:
	var rows := []
	for p in battle.bag:
		var label := "%s (%s)" % [DB.item_name(p), Quality.name_of(p["quality"])]
		var tip := "태그: %s" % ", ".join(DB.potions[p["id"]]["tags"])
		var good := PotionEffects.good_effect(p)
		if good != "":
			tip += "\n좋은 품질: %s" % PotionEffects.GOOD_TEXT[good]
		if PotionEffects.can_throw(p):
			rows.append([label + " 던지기", func(): throw_chosen.emit(p), "", tip])
		if PotionEffects.can_drink(p):
			rows.append([label + " 마시기", func(): drink_chosen.emit(p), "", tip])
	_open_list(rows)


## rows = [[글, 누르면, 못 쓰는 이유, 도움말]]
func _open_list(rows: Array) -> void:
	close_list()
	list_toggled.emit(true)
	if rows.is_empty():
		UI.label("쓸 수 있는 것이 없다.", Vector2(0, 2), _list, "MutedLabel")
		return
	var w := LIST_W / COLUMNS
	for i in rows.size():
		var b := UI.button(rows[i][0], Vector2((i % COLUMNS) * w, (i / COLUMNS) * ROW), rows[i][1], _list, "SmallButton")
		b.size = Vector2(w - 4, ROW - 1)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = rows[i][2] != ""
		b.tooltip_text = rows[i][3] + ("\n" + rows[i][2] if rows[i][2] != "" else "")
		if i == 0 and not b.disabled:
			b.grab_focus()
