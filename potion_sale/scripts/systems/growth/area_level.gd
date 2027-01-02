class_name AreaLevel
## 영역 레벨 (영역·스킬 명세서 2장). 그 영역의 행동을 하면 경험치가 쌓이고, 레벨이 1 오를 때마다 그 영역 포인트 1개.
## 레벨 자체는 위력이나 HP를 올리지 않는다. 상태는 Game.areas에 있다.


static func fresh() -> Dictionary:
	var out := {}
	for id in DB.areas:
		out[id] = {"level": 1, "exp": 0, "points": 0}
	return out


## 다음 레벨까지 필요한 경험치.
static func need(level: int) -> int:
	var g: Dictionary = DB.balance["growth"]
	return int(g["exp_base"]) + int(g["exp_step"]) * level


static func gain(area: String, amount: int) -> void:
	if amount <= 0:
		return
	var a: Dictionary = Game.areas[area]
	a["exp"] += amount
	while a["exp"] >= need(a["level"]):
		a["exp"] -= need(a["level"])
		a["level"] += 1
		a["points"] += 1
		Game.notify("%s Lv%d! 스킬 포인트 +1" % [DB.areas[area]["name"], a["level"]])
	Game.changed.emit()


## 가게·탐험 행동 (gather / prep / brew / sell)으로 손재주 경험치를 얻는다.
static func did(act: String) -> void:
	gain("craft", int(DB.areas["craft"]["exp"][act]))
