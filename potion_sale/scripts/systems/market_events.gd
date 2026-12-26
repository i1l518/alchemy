class_name MarketEvents
## 시세 이벤트 (시세 이벤트 명세서.md). 태그에 따라 물약 값과 손님이 며칠 동안 바뀐다. 한 번에 하나만.
## 다음 이벤트는 앞 이벤트가 시작될 때 미리 정해 둔다. 그래서 소문과 정보 상인이 맞는 말을 한다.
## 상태: Game.market = {"now", "ends", "next", "starts", "heard"}. now/next = 이벤트 id 또는 "", ends/starts = 날짜.


static func rule() -> Dictionary:
	return DB.balance["market"]


static func fresh() -> Dictionary:
	return {"now": "", "ends": 0, "next": _pick(""), "starts": _roll(rule()["first_day"]), "heard": false}


## 아는 레시피의 태그가 하나라도 들어 있는 것 중 무작위. 바로 앞 것은 뺀다.
static func _pick(last: String) -> String:
	var ids := DB.market_events.values().filter(func(e):
		return e["id"] != last and (e["up"] + e["down"]).any(PotionMath.tag_known)).map(func(e): return e["id"])
	return ids.pick_random() if not ids.is_empty() else ""


static func _roll(days: Array) -> int:
	return randi_range(int(days[0]), int(days[1]))


# ---------------- 날짜 ----------------

## 새 날 아침: 끝내고, 시작하고, 소문을 듣는다.
static func new_day(day: int) -> void:
	var m := Game.market
	if m["now"] != "" and day >= m["ends"]:
		_tell("%s이(가) 끝났다. 물약 값이 제자리로 돌아왔다." % DB.market_events[m["now"]]["name"])
		m["now"] = ""
	if m["next"] != "" and day >= m["starts"]:
		m["now"] = m["next"]
		m["ends"] = day + int(rule()["length"])
		m["next"] = _pick(m["now"])
		m["starts"] = day + _roll(rule()["gap_days"])
		m["heard"] = false
		var e: Dictionary = DB.market_events[m["now"]]
		_tell("%s! %s (%d일 동안)" % [e["name"], effect_text(e), rule()["length"]])
	if can_learn() and m["starts"] - day <= rumor_days(m["next"]):
		hear("소문")


## 며칠 전에 소문을 듣나. 관련 세력의 우호도가 높으면 더 일찍 듣는다.
static func rumor_days(id: String) -> int:
	var liked: float = Game.affinity.get(DB.market_events[id]["faction"], 0)
	var extra := 0
	for step in rule()["affinity_days"]:
		if liked >= step[0]:
			extra = maxi(extra, int(step[1]))
	return int(rule()["rumor_days"]) + extra


## 아직 모르는 다음 이벤트가 있나.
static func can_learn() -> bool:
	return Game.market["next"] != "" and not Game.market["heard"]


## 다음 이벤트를 알게 된다. from = "소문" 또는 "정보 상인".
static func hear(from: String) -> void:
	if not can_learn():
		return
	Game.market["heard"] = true
	var e: Dictionary = DB.market_events[Game.market["next"]]
	_tell("%s: \"%s\" %d일차부터 %s, %s" % [from, e["rumor"], Game.market["starts"], e["name"], effect_text(e)])


# ---------------- 효과 ----------------

static func current() -> Dictionary:
	return DB.market_events.get(Game.market.get("now", ""), {})


## 물약 값에 곱하는 수. 태그가 여러 개면 오르는 쪽이 먼저다.
static func price_factor(potion_id: String) -> float:
	return factor_in(current(), DB.potions[potion_id]["tags"], "up", "down")


## 그 태그 손님이 올 확률에 곱하는 수.
static func guest_factor(tag: String) -> float:
	return factor_in(current(), [tag], "guest_up", "guest_down")


static func factor_in(event: Dictionary, tags: Array, up_key: String, down_key: String) -> float:
	if event.is_empty():
		return 1.0
	if tags.any(func(t): return event["up"].has(t)):
		return float(rule()[up_key])
	if tags.any(func(t): return event["down"].has(t)):
		return float(rule()[down_key])
	return 1.0


# ---------------- 글 ----------------

## "치유 ▲ 활력 ▼"
static func effect_text(e: Dictionary) -> String:
	return " ".join(e["up"].map(func(t): return t + " ▲") + e["down"].map(func(t): return t + " ▼"))


## 상단 바에 쓸 짧은 이름. 알릴 게 없으면 "".
static func short_text() -> String:
	if not current().is_empty():
		return current()["short"]
	return "소문" if Game.market.get("heard", false) else ""


static func long_text(day: int) -> String:
	var lines: Array = []
	if not current().is_empty():
		lines.append("%s: %s, %d일 남음" % [current()["name"], effect_text(current()), Game.market["ends"] - day])
	if Game.market.get("heard", false):
		var e: Dictionary = DB.market_events[Game.market["next"]]
		lines.append("소문: %d일차부터 %s, %s" % [Game.market["starts"], e["name"], effect_text(e)])
	return "\n".join(lines)


static func _tell(text: String) -> void:
	Game.today["notes"].append(text)
	Game.notify(text)
	Game.changed.emit()
