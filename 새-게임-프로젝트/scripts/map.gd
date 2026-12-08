extends Control
## 던전 지도: 물약을 가방에 챙기고, 주인공을 던전 위에 끌어다 놓아 출발한다.
## 던전 카드에는 지금 준비로 계산한 예상 성공률과 예상 재료 수가 보인다.

var _hero_row: HBoxContainer
var _drink: DropSlot
var _bag: DropSlot
var _shelf: HFlowContainer
var _cards := {}          # dungeon id -> DropSlot
var _previews := {}       # dungeon id -> preview 결과
var _log: Label
var _skills: Label
var _battle_holo: Hologram   # 탐험 중 던전 카드 위에서 싸우는 홀로그램


func _ready() -> void:
	var box := UI.screen_layout(self, "던전 지도")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	box.add_child(columns)

	# 왼쪽: 주인공과 준비
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 260
	columns.add_child(left)

	UI.caption(left, "주인공 (던전에 끌어다 놓기)")
	_hero_row = HBoxContainer.new()
	_hero_row.add_theme_constant_override("separation", 6)
	left.add_child(_hero_row)
	_drink = UI.slot("마시기", ["potion"])
	_drink.custom_minimum_size = Vector2(60, 40)
	_drink.tooltip_text = "피로 회복 물약을 끌어다 놓으면 마신다"
	_drink.item_dropped.connect(func(data: Dictionary) -> void: Game.drink(data.id))

	_skills = UI.caption(left, "")
	_skills.mouse_filter = Control.MOUSE_FILTER_PASS

	UI.caption(left, "가방 (물약을 끌어다 넣기)")
	var bag_row := HBoxContainer.new()
	left.add_child(bag_row)
	_bag = UI.slot("가방", ["potion"])
	_bag.use_wrap(200)
	_bag.item_dropped.connect(func(data: Dictionary) -> void: Game.load_potion(data.id))
	bag_row.add_child(_bag)
	bag_row.add_child(UI.button("비우기", Game.unload_all))

	UI.caption(left, "물약")
	_shelf = UI.flow(left)

	# 오른쪽: 던전과 결과
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	columns.add_child(right)

	UI.caption(right, "던전")
	var dungeons := HFlowContainer.new()
	dungeons.add_theme_constant_override("h_separation", 6)
	dungeons.add_theme_constant_override("v_separation", 6)
	right.add_child(dungeons)
	for id in DB.DUNGEONS:
		var card := UI.slot(DB.DUNGEONS[id].name, ["hero"])
		card.custom_minimum_size = Vector2(104, 64)
		card.item_dropped.connect(func(_data: Dictionary) -> void: Game.depart(id))
		dungeons.add_child(card)
		_cards[id] = card

	UI.caption(right, "지난 탐험 기록")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_log = Label.new()
	_log.size_flags_horizontal = SIZE_EXPAND_FILL
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_font_size_override("font_size", 10)
	scroll.add_child(_log)

	_battle_holo = Hologram.new()
	_battle_holo.visible = false
	add_child(_battle_holo)

	Game.inventory_changed.connect(_refresh_shelf)
	Game.expedition_changed.connect(_refresh)
	Game.job_quest_changed.connect(_refresh)
	Game.stats_changed.connect(_refresh_skills)
	_refresh_shelf()
	_refresh()
	_refresh_skills()


func _refresh() -> void:
	var job: Dictionary = DB.JOBS[Game.job]

	# 주인공: 탐험 중이면 끌 수 없다.
	for keep in [_drink]:
		if keep.get_parent() == _hero_row:
			_hero_row.remove_child(keep)
	UI.clear(_hero_row)
	if not Game.is_away():
		var hero := UI.item("hero", Game.job, job.name, Color("ecf0f1"))
		var b := Game.battle_bonus()
		hero.subtitle = "HP%d 공%s" % [job.hp + b.hp, snappedf(job.atk + b.atk, 0.1)]
		hero.hologram_job = Game.job
		_hero_row.add_child(hero)
		_hero_row.add_child(_drink)
	if Game.job == "apprentice":
		var note := UI.caption(_hero_row, "명성 %d부터\n전직 기회가 온다" % DB.JOB_QUEST_REP)
		note.size_flags_vertical = SIZE_SHRINK_CENTER

	# 가방
	var names: Array[String] = []
	for p in Game.loadout:
		names.append("%s Q%d" % [DB.POTIONS[p.id].name, p.quality])
	_bag.set_detail("%d/%d  %s" % [Game.loadout.size(), DB.MAX_LOADOUT, ", ".join(names)])

	# 미리보기: 준비가 바뀔 때마다 다시 계산
	for id in DB.DUNGEONS:
		_previews[id] = Battle.preview(Game.job, Game.loadout, id, Game.phase(), 200, Game.battle_bonus())
	_refresh_cards()

	_log.text = "\n".join(Game.last_log) if not Game.last_log.is_empty() else "아직 탐험 기록이 없다."


## 스킬 한 줄 + 마우스를 올리면 효과와 경험치
var _skills_key := ""


func _refresh_skills() -> void:
	var key := str(Game.skills)
	if key == _skills_key:
		return
	_skills_key = key
	var parts: Array[String] = []
	var tips: Array[String] = []
	for sid in DB.SKILLS:
		var sk: Dictionary = DB.SKILLS[sid]
		var s: Dictionary = Game.skills[sid]
		parts.append("%s %d%s" % [sk.name, s.lv, "(+%d)" % s.points if s.points > 0 else ""])
		var xp := "MAX" if s.lv >= DB.SKILL_MAX else "%d/%d" % [s.xp, DB.skill_xp_need(s.lv)]
		tips.append("%s Lv%d (%s), 남은 포인트 %d" % [sk.name, s.lv, xp, s.points])
	_skills.text = "스킬  " + " · ".join(parts)
	_skills.tooltip_text = "\n".join(tips) + "\n포인트는 4 스킬 화면에서 찍는다"


func _refresh_cards() -> void:
	for id in DB.DUNGEONS:
		var d: Dictionary = DB.DUNGEONS[id]
		var card: DropSlot = _cards[id]
		card.visible = Game.dungeon_open(id)
		if Game.is_away() and Game.expedition.dungeon == id:
			card.set_detail("탐험 중\n%d초" % ceili(Game.expedition.left))
			_battle_holo.position = card.global_position - global_position + Vector2(card.size.x - 34, 2)
		else:
			var pv: Dictionary = _previews[id]
			card.set_detail("성공 %d%%\n재료 ~%.0f · 피로 %d" % [roundi(pv.rate * 100), pv.items, d.fatigue])


var _shown_phase := ""


func _process(_delta: float) -> void:
	if Game.phase() != _shown_phase:
		_shown_phase = Game.phase()
		_refresh()   # 시간대가 바뀌면 얻는 재료가 달라지므로 미리보기를 다시 계산
	elif Game.is_away():
		_refresh_cards()
	_update_battle_scene()


## 탐험 중: 전투 로그를 시간에 맞춰 한 줄씩 보여주고, 그 줄에 맞게 홀로그램이 걷거나 싸운다.
func _update_battle_scene() -> void:
	_battle_holo.visible = Game.is_away()
	if not Game.is_away():
		return
	var lines: Array = Game.expedition.result.log
	var progress: float = 1.0 - Game.expedition.left / Game.expedition.total
	var shown := clampi(ceili(progress * lines.size()), 1, lines.size())
	var current: String = lines[shown - 1]
	_battle_holo.job = Game.job
	if current.contains("쓰러졌다"):
		_battle_holo.state = "idle"
	elif current.contains("들어섰다") or current.contains("처치"):
		_battle_holo.state = "walk"
	else:
		_battle_holo.state = "attack"
	var text := "\n".join(lines.slice(0, shown))
	if _log.text != text:
		_log.text = text


func _refresh_shelf() -> void:
	UI.clear(_shelf)
	for g in Game.potion_groups():
		var p: Dictionary = DB.POTIONS[g.id]
		var it := UI.item("potion", g.id, p.name, p.color)
		it.subtitle = "x%d Q%d" % [g.count, g.best]
		it.tooltip_text = "%s %s" % [p.name, DB.tags_text(g.id)]
		_shelf.add_child(it)
