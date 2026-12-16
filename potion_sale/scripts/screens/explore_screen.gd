extends Control
## 탐험 화면. 이벤트 카드의 선택지에 가방 물약을 끌어다 놓거나 맨몸을 고른 뒤 "시도".
## 이벤트 사이에 치유 물약을 HP 칸에 끌어다 놓으면 마신다.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)

const BG := {"mist_forest": "forest", "lava_cave": "cave", "lava_golem": "golem"}
const BG_COLOR := {"mist_forest": Color(0.22, 0.32, 0.28), "lava_cave": Color(0.35, 0.16, 0.12), "lava_golem": Color(0.42, 0.12, 0.08)}

var run: Exploration
var chosen := -1                 ## 고른 선택지 번호, 맨몸 = 99
var assigned: Dictionary = {}    ## 고른 선택지에 올린 물약
var resolved := false

var _card: Panel
var _bag_row: HBoxContainer
var _result: Label


func _ready() -> void:
	run = get_meta("args")["run"]
	lock_nav.emit.call_deferred(true)
	var d_id: String = run.dungeon["id"]
	UI.bg("res://art/bg/%s.png" % BG[d_id], BG_COLOR[d_id], self)
	UI.label(run.dungeon["name"], Vector2(16, 56), 12, self)
	var bag_zone := UI.panel(Rect2(16, 268, 200, 64), self)
	UI.label("가방", Vector2(6, 2), 9, bag_zone)
	_bag_row = HBoxContainer.new()
	_bag_row.position = Vector2(6, 18)
	bag_zone.add_child(_bag_row)
	var drink := UI.drop_zone(Rect2(228, 268, 100, 64),
		func(it, src): return src == "bag" and resolved_or_start(),
		func(it, _src):
			Game.notify(run.drink(it))
			_refresh_bag(),
		self)
	UI.label("마시기\n(치유 물약,\n이벤트 사이)", Vector2(6, 4), 9, drink)
	_show_event()


func resolved_or_start() -> bool:
	return chosen == -1 or resolved


func _show_event() -> void:
	if _card:
		_card.queue_free()
	chosen = -1
	assigned = {}
	resolved = false
	_card = UI.panel(Rect2(140, 72, 360, 190), self)
	var ev := run.current_event()
	UI.label("[%d/%d] %s%s" % [run.index + 1, run.deck.size(), ev["title"], "  (화염)" if ev["element"] == "fire" else ""], Vector2(8, 6), 11, _card)
	var t := UI.label(ev["text"], Vector2(8, 24), 9, _card)
	t.size = Vector2(344, 28)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if run.poisoned:
		UI.label("중독 중: 판정 -10%", Vector2(250, 6), 9, _card)
	var y := 56
	for i in ev["choices"].size():
		var ch: Dictionary = ev["choices"][i]
		var z := UI.drop_zone(Rect2(8, y, 344, 24),
			func(it, src): return not resolved and src == "bag" and PotionMath.has_tag(it, ch["tag"]),
			func(it, _src): _assign(i, it),
			_card)
		z.set_meta("choice", i)
		UI.label("[%s] %s  난이도 %d" % [ch["tag"], ch["label"], ch["diff"]], Vector2(6, 4), 9, z)
		y += 28
	var bare := UI.button("맨몸으로", Vector2(8, y), func(): _assign(99, {}), _card)
	bare.add_theme_font_size_override("font_size", 9)
	_result = UI.label("선택지에 물약을 끌어다 놓거나 맨몸을 고른다.", Vector2(8, y + 26), 9, _card)
	_result.size = Vector2(250, 60)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button("시도", Vector2(300, 160), _try, _card)
	_refresh_bag()


func _choice(i: int) -> Dictionary:
	if i == 99:
		return {"tag": "", "label": "맨몸", "diff": 0}
	return run.current_event()["choices"][i]


func _assign(i: int, potion: Dictionary) -> void:
	if resolved:
		return
	chosen = i
	assigned = potion
	var rate := run.chance(_choice(i), potion)
	var what := "맨몸" if potion.is_empty() else DB.item_name(potion) + " (품질 %d)" % potion["quality"]
	_result.text = "%s → %s\n성공률 %d%%  — \"시도\"를 누르면 판정" % [_choice(i)["label"], what, rate]


func _try() -> void:
	if resolved:
		_next()
		return
	if chosen == -1:
		Game.notify("먼저 선택지를 고른다.")
		return
	resolved = true
	_result.text = run.resolve(_choice(chosen), assigned)
	_refresh_bag()
	var btn: Button = _card.get_children().filter(func(c): return c is Button and c.text == "시도")[0]
	btn.text = "공방으로" if run.finished else "다음"


func _next() -> void:
	if run.finished:
		run.bring_home()
		lock_nav.emit(false)
		Clock.spend(run.dungeon["cost"])
		if not Game.ended:
			request_screen.emit("shop", {})
		return
	_show_event()


func _refresh_bag() -> void:
	for c in _bag_row.get_children():
		c.queue_free()
	for it in run.bag:
		_bag_row.add_child(ItemIcon.create(it, "bag"))
