extends Control
## 탐험 화면. 이벤트 카드의 선택지에 가방 물약을 끌어다 놓거나, 맨몸·받기·지나치기를 누른 뒤 "시도".
## 판정이 끝나면 선택지 자리에 결과 문장이 나온다.
## 이벤트 사이에 치유 물약을 마시기 칸에 끌어다 놓으면 마신다.
## 싸우기를 고르거나 적이 있는 카드에서 물약 판정에 실패하면 전투 화면(BattleScreen)이 덮인다.
## 이벤트를 하나 끝낼 때마다 게임 시간이 넘어간다. 안 잔 채 06:00이 되면 각성제를 물어보고, 안 마시면 기절.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const BG := {"mist_forest": "forest", "lava_cave": "cave", "lava_golem": "golem"}
const BG_COLOR := {"mist_forest": Color(0.22, 0.32, 0.28), "lava_cave": Color(0.35, 0.16, 0.12), "lava_golem": Color(0.42, 0.12, 0.08)}
const TYPE_NAMES := {"check": "", "trade": "거래", "favor": "부탁", "follow": "다시 만남"}
const CARD_RECT := Rect2(110, 58, 420, 206)
const TEXT_W := 400.0
const ROW_H := 18

var run: Exploration
var chosen := -1                 ## 고른 선택지 번호
var assigned: Dictionary = {}    ## 고른 선택지에 올린 물약
var resolved := false

var _card: Panel
var _choices_box: Control
var _bag_row: HBoxContainer
var _status: Label
var _try_btn: Button


func _ready() -> void:
	run = get_meta("args")["run"]
	lock_nav.emit.call_deferred(true)
	var d_id: String = run.dungeon["id"]
	UI.bg("res://art/bg/%s.png" % BG[d_id], BG_COLOR[d_id], self)
	UI.label(run.dungeon["name"], Vector2(16, 66), self, "TitleLabel")
	var bag_zone := UI.panel(Rect2(16, 270, 200, 62), self)
	UI.label("가방", Vector2(8, 7), bag_zone, "TitleLabel")
	_bag_row = HBoxContainer.new()
	_bag_row.position = Vector2(8, 22)
	bag_zone.add_child(_bag_row)
	var drink := UI.drop_zone(Rect2(228, 270, 100, 62),
		func(it, src): return src == "bag" and (chosen == -1 or resolved) and not run.battle,
		func(it, _src):
			Game.notify(run.drink(it))
			_refresh_bag(),
		self)
	UI.label("마시기\n(치유 물약,\n이벤트 사이)", Vector2(8, 10), drink, "MutedLabel")
	_show_event()


## 글은 너비를 정한 뒤에 넣는다. 먼저 넣으면 상자가 글 길이만큼 늘어나 줄바꿈이 안 된다.
func _wrap_label(text: String, pos: Vector2, w: float, parent: Node) -> Label:
	var l := UI.label("", pos, parent)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(w, 0)
	l.text = text
	return l


func _show_event() -> void:
	if _card:
		_card.queue_free()
	chosen = -1
	assigned = {}
	resolved = false
	_card = UI.panel(CARD_RECT, self)
	var ev := run.current_event()
	var tags := []
	if TYPE_NAMES[ev["type"]] != "":
		tags.append(TYPE_NAMES[ev["type"]])
	if ev["element"] == "fire":
		tags.append("화염")
	var head := "[%d/%d] %s" % [run.index + 1, run.deck.size(), ev["title"]]
	if not tags.is_empty():
		head += "  (%s)" % ", ".join(tags)
	UI.label(head, Vector2(10, 8), _card, "TitleLabel")
	if run.poisoned:
		UI.label("중독: 판정 -10%", Vector2(330, 8), _card)
	_wrap_label(ev["intro"], Vector2(10, 25), TEXT_W, _card)
	_choices_box = Control.new()
	_choices_box.position = Vector2(10, 90)
	_choices_box.size = Vector2(TEXT_W, 86)
	_card.add_child(_choices_box)
	var y := 0
	for i in ev["choices"].size():
		_add_choice_row(i, ev["choices"][i], y)
		y += ROW_H + 2
	_status = _wrap_label("", Vector2(10, 174), 330, _card)
	_status.text = "선택지에 물약을 끌어다 놓거나 버튼을 누른다."
	_try_btn = UI.button("시도", Vector2(352, 178), _try, _card, "PrimaryButton")
	_refresh_bag()


func _add_choice_row(i: int, ch: Dictionary, y: int) -> void:
	var rect := Rect2(0, y, TEXT_W, ROW_H)
	if Exploration.needs_potion(ch):
		var z := UI.drop_zone(rect,
			func(it, src): return not resolved and src == "bag" and Exploration.fits(ch, it),
			func(it, _src): _assign(i, it),
			_choices_box)
		var t: String
		if ch["kind"] == "potion":
			t = "[%s] %s  난이도 %d" % [ch["tag"], ch["label"], run.difficulty(ch)]
		else:
			t = "[%s 물약을 준다] %s" % ["·".join(ch["tags"]), ch["label"]]
		UI.label(t, Vector2(6, 4), z)
	else:
		var extra := ""
		if ch["kind"] == "bare":
			extra = "  (25%)"
		elif ch["kind"] == "fight":
			extra = "  (%s)" % _enemy_text(run.current_event()["enemies"])
		var b := UI.button(ch["label"] + extra, rect.position, func(): _assign(i, {}), _choices_box, "SmallButton")
		b.size = rect.size
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT


## "늑대 2마리"
static func _enemy_text(ids: Array) -> String:
	return "%s %d마리" % [DB.enemies[ids[0]]["name"], ids.size()]


func _assign(i: int, potion: Dictionary) -> void:
	if resolved:
		return
	chosen = i
	assigned = potion
	var ch: Dictionary = run.current_event()["choices"][i]
	var what := "" if potion.is_empty() else " ← %s (%s)" % [DB.item_name(potion), Quality.name_of(potion["quality"])]
	var tail := ""
	if ch["kind"] == "potion" or ch["kind"] == "bare":
		tail = "  성공률 %d%%" % run.chance(ch, potion)
	_status.text = "%s%s%s" % [ch["label"], what, tail]


func _try() -> void:
	if run.battle:
		_open_battle()
		return
	if resolved:
		_next()
		return
	if chosen == -1:
		Game.notify("먼저 선택지를 고른다.")
		return
	resolved = true
	var ch: Dictionary = run.current_event()["choices"][chosen]
	var text := run.resolve(ch, assigned)
	_show_result(text)
	if not run.battle:   # 전투가 있으면 끝난 뒤에 시간이 넘어간다
		_pass_time()


func _open_battle() -> void:
	var d_id: String = run.dungeon["id"]
	var screen := BattleScreen.open(self, run.battle, "res://art/bg/%s.png" % BG[d_id], BG_COLOR[d_id])
	screen.finished.connect(func():
		_show_result(run.finish_battle())
		_pass_time())


func _show_result(text: String) -> void:
	for c in _choices_box.get_children():
		c.queue_free()
	var l := _wrap_label(text, Vector2.ZERO, TEXT_W, _choices_box)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	_status.text = ""
	_refresh_bag()
	if run.battle:
		_try_btn.text = "전투 시작"
	else:
		_try_btn.text = "공방으로" if run.finished else "다음"


## 이벤트 1장만큼 시간을 넘긴다. 안 잔 채 06:00을 넘기면 각성제 질문 → 기절.
func _pass_time() -> void:
	var m := run.event_minutes()
	if not Clock.would_faint_within(m):
		Clock.advance(m)
		return
	var stim := run.stimulant_in_bag()
	if stim.is_empty() or Clock.stimulant_today:
		_faint()
		return
	_try_btn.disabled = true
	ConfirmPopup.open(self, "날이 밝아 온다. 이대로면 쓰러진다.\n가방의 각성제를 마실까?", func():
		_try_btn.disabled = false
		Game.remove_same(run.bag, stim)
		Clock.drink_stimulant()
		_refresh_bag()
		if not Game.ended:
			Clock.advance(m),
	func():
		_try_btn.disabled = false
		_faint(), "마신다", "안 마신다")


func _faint() -> void:
	Clock.advance(Clock.minutes_to_dawn())
	_show_result(run.faint())


func _next() -> void:
	if run.finished:
		run.bring_home()
		lock_nav.emit(false)
		if not Game.ended:
			request_screen.emit("shop", {})
		return
	_show_event()


func _refresh_bag() -> void:
	for c in _bag_row.get_children():
		c.queue_free()
	for it in run.bag:
		_bag_row.add_child(ItemIcon.create(it, "bag"))
