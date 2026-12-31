class_name PrepTags
## 손질한 도구에 따라 바뀌는 태그 (태그 축 명세서 4장). 세다 = 0에서 멀다.

const EFFECT_TEXT := {
	"knife": "태그 그대로, 많이 나온다",
	"mortar": "가장 센 태그가 1 세진다",
	"pot": "가장 센 태그 말고는 1씩 약해진다",
	"dryer": "모든 태그가 1씩 세진다",
}


## 재료 아이템의 지금 태그 (손질까지 반영).
static func of(item: Dictionary) -> Dictionary:
	return apply(DB.ingredients[item["id"]]["tags"], item["tool"])


static func apply(tags: Dictionary, tool: String) -> Dictionary:
	var out := tags.duplicate()
	match tool:
		"mortar":
			var top := _strongest(tags)
			if top != "":
				out[top] += signi(tags[top])
		"pot":
			var main := _strongest(tags)
			for t in tags:
				if t != main:
					out[t] -= signi(tags[t])
		"dryer":
			for t in tags:
				out[t] += signi(tags[t])
	return out


## 0에서 가장 먼 축. 같으면 먼저 적힌 것.
static func _strongest(tags: Dictionary) -> String:
	var top := ""
	for t in tags:
		if tags[t] != 0 and (top == "" or absi(tags[t]) > absi(tags[top])):
			top = t
	return top


## "붉은 약초(냄비)". 손질하지 않았으면 이름만. part = 아이템 또는 기록의 {"id", "tool"}.
static func part_text(part: Dictionary) -> String:
	var n: String = DB.ingredients[part["id"]]["name"]
	if part["tool"] != "":
		n += "(%s)" % Preprocess.TOOL_NAMES[part["tool"]]
	return n
