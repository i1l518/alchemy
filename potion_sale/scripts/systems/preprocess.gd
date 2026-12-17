class_name Preprocess
## 전처리: 절구·냄비는 바로, 건조대는 다음 칸에 끝난다. 좋은 도구는 품질 +10.


static func tool_bonus(tool: String) -> int:
	return int(DB.equipment[Game.equip[tool]]["bonus"])


## 성공하면 "" 반환, 실패하면 이유 문자열.
static func apply(item: Dictionary, tool: String) -> String:
	if item["kind"] != "ingredient":
		return "물약은 손질할 수 없다."
	if item["processed"]:
		return "이미 손질한 재료다."
	var need: String = DB.ingredients[item["id"]]["tool"]
	if need != tool:
		return "%s은(는) %s(으)로 손질해야 한다." % [DB.ingredients[item["id"]]["name"], DB.TOOL_NAMES[need]]
	Game.remove_item(item)
	item["quality"] = clampi(item["quality"] + tool_bonus(tool), 1, 100)
	if tool == "dryer":
		Game.drying.append(item)
		Game.notify("건조대에 널었다. 다음 칸이 되면 마른다.")
	else:
		item["processed"] = true
		Game.add_item(item)
		Game.notify("%s 손질 완료 (품질 %d)" % [DB.item_name(item), item["quality"]])
	Game.changed.emit()
	return ""


static func finish_drying() -> void:
	if Game.drying.is_empty():
		return
	for item in Game.drying:
		item["processed"] = true
		Game.items.append(item)
	Game.notify("건조대의 재료 %d개가 다 말랐다." % Game.drying.size())
	Game.drying.clear()
	Game.changed.emit()
