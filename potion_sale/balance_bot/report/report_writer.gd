extends RefCounted
## 보고서.md와 기록.csv를 쓴다.

const Rating := preload("res://balance_bot/score/curve.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const Growth := preload("res://balance_bot/score/growth.gd")
const NAMES := {"cadence": "업그레이드 주기", "feel": "업그레이드 체감", "growth": "수입 성장", "chore": "손질 귀찮음",
	"ending": "엔딩까지 길이", "variety": "물약 종류 수", "balance": "균형", "boredom": "지루함"}
const PART_NAMES := {"styles": "성향끼리 번 돈", "spending": "업그레이드 먼저 / 빚 먼저", "average_seized": "보통 봇이 이자를 못 낸 비율",
	"novice_seized": "서툰 봇이 이자를 못 낸 비율", "events": "시세 이벤트 때 수입"}
const WORST := 5


static func write(folder: String, logs: Array, result: Dictionary, fails: Array, settings: Dictionary) -> void:
	_save(folder.path_join("보고서.md"), _report(logs, result, fails, settings))
	_save(folder.path_join("기록.csv"), "\ufeff" + _csv(logs, result))   # BOM: 엑셀에서 한글이 안 깨지게


static func _save(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("못 씀: %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	f.store_string(text)


static func _report(logs: Array, r: Dictionary, fails: Array, settings: Dictionary) -> String:
	var lines := ["# 밸런스 봇 보고서", "", "**총점 %.1f / 100**  (봇 %d가지, %d판)" % [r["total"], r["types"].size(), logs.size()], ""]
	if fails.is_empty():
		lines.append("탈락 조건: 없음")
	else:
		lines.append("**탈락 조건에 걸림**")
		for f in fails:
			lines.append("- " + f)
	lines.append_array(_items(r, settings["weights"]))
	lines.append_array(_worst_gaps(logs, r))
	lines.append_array(_types(r))
	lines.append_array(_flow(logs, r))
	lines.append_array(_potions(logs))
	lines.append_array(_events(logs, r["group"]))
	lines.append_array(_group(r["group"]))
	return "\n".join(lines) + "\n"


static func _points(score: float, weight: float) -> String:
	return "채점 안 함" if score == Rating.SKIP else "%.1f" % (score * weight)


static func _items(r: Dictionary, weights: Dictionary) -> Array:
	var out := ["", "## 항목별 점수", "", "| 항목 | 점수 | 배점 |", "| --- | --- | --- |"]
	for item in NAMES:
		out.append("| %s | %s | %d |" % [NAMES[item], _points(r["items"][item], weights[item]), weights[item]])
	return out


## 다음 업그레이드 값을 버는 데 가장 오래 걸린 구간. 유형마다 하나만.
static func _worst_gaps(logs: Array, r: Dictionary) -> Array:
	var worst := {}
	for i in logs.size():
		for g in r["runs"][i]["cadence"]["gaps"]:
			var t: String = logs[i].name()
			if not worst.has(t) or g["days"] > worst[t]["days"]:
				worst[t] = g
	var keys := worst.keys()
	keys.sort_custom(func(a, b): return worst[a]["days"] > worst[b]["days"])
	var out := ["", "## 가장 답답한 구간", ""]
	for t in keys.slice(0, WORST):
		var g: Dictionary = worst[t]
		out.append("- %s: %d일차부터 %.1f일 동안 %s (%d gold) 값을 %s" % [t, int(g["from"] / PlayLog.DAY) + 1, g["days"], g["next"], g["price"],
			"모았다" if g["reached"] else "끝까지 못 모았다"])
	return out


static func _types(r: Dictionary) -> Array:
	var out := ["", "## 봇별 총점", "", "| 봇 | 총점 |", "| --- | --- |"]
	var keys: Array = r["types"].keys()
	keys.sort_custom(func(a, b): return r["types"][a]["total"] < r["types"][b]["total"])
	for t in keys:
		out.append("| %s | %.1f |" % [t, r["types"][t]["total"]])
	return out


static func _flow(logs: Array, r: Dictionary) -> Array:
	var early: Array = []
	var late: Array = []
	var bought: Array = []
	var idle: Array = []
	var start: Array = []
	var last: Array = []
	for i in logs.size():
		early.append(r["runs"][i]["growth"]["early"])
		late.append(r["runs"][i]["growth"]["late"])
		bought.append(float(logs[i].bought.size()))
		idle.append(r["runs"][i]["boredom"]["idle"] * 100.0)
		if r["runs"][i]["chore"]["score"] != Rating.SKIP:
			start.append(r["runs"][i]["chore"]["start"])
			last.append(r["runs"][i]["chore"]["last"])
	var out := ["", "## 흐름 (한 판 평균)", ""]
	out.append("- 하루 수입: 첫 7일 %.1f → 마지막 7일 %.1f gold" % [Rating.mean(early), Rating.mean(late)])
	out.append("- 산 것: %.1f개" % Rating.mean(bought))
	out.append("- 할 일 없이 기다린 시간: 깨어 있는 시간의 %.0f%%" % Rating.mean(idle))
	if not start.is_empty():
		out.append("- 물약 1개당 조작: 처음 %.1f번 → 끝 %.1f번 (도구를 산 판만)" % [Rating.mean(start), Rating.mean(last)])
	return out


static func _potions(logs: Array) -> Array:
	var gold := {}
	var sold := {}
	var used := {}
	var sum := 0.0
	for l in logs:
		for e in l.income:
			gold[e["potion"]] = gold.get(e["potion"], 0) + e["gold"]
			sold[e["potion"]] = sold.get(e["potion"], 0) + 1
			sum += e["gold"]
		for e in l.used:
			used[e["potion"]] = used.get(e["potion"], 0) + 1
	var out := ["", "## 물약", "", "| 물약 | 수입 비율 | 판 개수 (한 판) | 탐험에 쓴 개수 (한 판) |", "| --- | --- | --- | --- |"]
	for p in DB.potions.values():
		if p["id"] != "failed":
			out.append("| %s | %.0f%% | %.1f | %.1f |" % [p["name"], Rating.ratio(gold.get(p["id"], 0), sum) * 100.0,
				sold.get(p["id"], 0) / float(logs.size()), used.get(p["id"], 0) / float(logs.size())])
	return out


static func _events(logs: Array, g: Dictionary) -> Array:
	var counts := {}
	var info := 0
	for l in logs:
		info += l.info.size()
		for e in l.events:
			counts[e["id"]] = counts.get(e["id"], 0) + 1
	var total := 0
	for id in counts:
		total += counts[id]
	var out := ["", "## 시세 이벤트", ""]
	out.append("- 한 판에 %.1f번, 정보 산 것 %.1f번" % [total / float(logs.size()), info / float(logs.size())])
	if g["event_income"] >= 0.0:
		out.append("- 이벤트 때 하루 수입: 평소의 %.2f배" % g["event_income"])
	for id in counts:
		out.append("- %s %d번" % [DB.market_events[id]["name"], counts[id]])
	return out


static func _group(g: Dictionary) -> Array:
	var out := ["", "## 봇끼리 견주기", ""]
	out.append("- 성향별 21일 수입: " + _pairs(g["styles"], "%.0f"))
	out.append("- 돈 쓰는 방식별 결과 (돈 + 산 것 + 줄인 빚): " + _pairs(g["spending"], "%.0f"))
	out.append("- 이자를 못 낸 비율: " + _pairs(g["seized"], "%.2f"))
	for key in PART_NAMES:
		var part: float = g["parts"][key]
		out.append("- %s: %s" % [PART_NAMES[key], "채점 안 함" if part == Rating.SKIP else "%d점 / 100" % roundi(part * 100)])
	return out


static func _pairs(values: Dictionary, format: String) -> String:
	return ", ".join(values.keys().map(func(k): return "%s %s" % [k, format % values[k]]))


static func _csv(logs: Array, r: Dictionary) -> String:
	var rows := ["실력,성향,돈 쓰기,시드,끝난 날,번 돈,남은 돈,남은 빚,명성,산 것,못 낸 이자 횟수,조작 횟수,기다린 분,탐험 횟수," + ",".join(NAMES.values()) + ",날마다 수입,산 때"]
	for i in logs.size():
		var l: PlayLog = logs[i]
		var row := [l.who["skill"]["name"], l.who["style"]["name"], l.who["spending"]["name"], l.who["seed"], l.end["days"],
			PlayLog.total(l.income, "gold"), l.end["gold"], l.end["debt"], "%.1f" % l.end["fame"], l.bought.size(),
			l.interest.filter(func(e): return e["short"] > 0).size(), PlayLog.total(l.preps, "ops"), l.idle_minutes, l.trips.size()]
		for item in NAMES:
			var s: float = r["runs"][i][item]["score"]
			row.append("" if s == Rating.SKIP else "%.3f" % s)
		row.append(" ".join(Growth.daily_income(l).map(func(v): return str(int(v)))))
		row.append(" ".join(l.bought.map(func(b): return "%d일:%s" % [int(b["at"] / PlayLog.DAY) + 1, b["id"]])))
		rows.append(",".join(row.map(func(v): return str(v))))
	return "\n".join(rows) + "\n"
