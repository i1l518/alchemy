extends Control
## 스킬 트리: 스킬마다 쓸수록 쌓인 포인트를 그 스킬의 가지에 찍는다.
## 가지는 다 찍을 수 있지만 포인트가 모자라서 골라야 한다.

var _columns: HBoxContainer
var _desc: Label   # 마우스를 올린 가지의 효과
var _key := ""


func _ready() -> void:
	var box := UI.screen_layout(self, "스킬")
	UI.caption(box, "쓸수록 경험치가 쌓이고, 레벨이 오를 때마다 그 스킬 포인트 1개 (스킬마다 %d개뿐). 가지 5·10단계에 새 기능 ★" % (DB.SKILL_MAX - 1))
	_columns = HBoxContainer.new()
	_columns.size_flags_vertical = SIZE_EXPAND_FILL
	_columns.add_theme_constant_override("separation", 8)
	box.add_child(_columns)
	_desc = UI.caption(box, "가지에 마우스를 올리면 효과가 보인다.")
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Game.stats_changed.connect(_refresh, CONNECT_DEFERRED)
	_refresh()


func _refresh() -> void:
	var key := str(Game.skills)
	if key == _key:
		return
	_key = key
	UI.clear(_columns)
	for sid in DB.SKILLS:
		var sk: Dictionary = DB.SKILLS[sid]
		var s: Dictionary = Game.skills[sid]
		var col := VBoxContainer.new()
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		_columns.add_child(col)

		var head := Label.new()
		head.text = "%s Lv%d" % [sk.name, s.lv]
		head.add_theme_font_size_override("font_size", 14)
		col.add_child(head)
		var xp := "최대 레벨" if s.lv >= DB.SKILL_MAX else "경험치 %d/%d" % [s.xp, DB.skill_xp_need(s.lv)]
		var info := UI.caption(col, "%s · 포인트 %d\n%s 오름" % [xp, s.points, sk.how])
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if s.points > 0:
			info.add_theme_color_override("font_color", Color("f5d76e"))

		for bid in sk.branches:
			var b: Dictionary = sk.branches[bid]
			var rank: int = s.ranks[bid]
			var marks := ""
			for pk in b.perks:
				marks += " ★" if rank >= pk.at else " ☆"
			var btn := UI.button("+ %s %d/%d%s" % [b.name, rank, DB.BRANCH_MAX, marks], func() -> void: Game.spend_skill_point(sid, bid))
			btn.disabled = s.points <= 0 or rank >= DB.BRANCH_MAX
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 11)
			var text := "%s - %s (지금 %d/%d): 단계마다 %s" % [sk.name, b.name, rank, DB.BRANCH_MAX, b.desc]
			for pk in b.perks:
				text += "\n%s %d단계 「%s」 %s" % ["★" if rank >= pk.at else "☆", pk.at, pk.name, pk.desc]
			btn.mouse_entered.connect(func() -> void: _desc.text = text)
			col.add_child(btn)
