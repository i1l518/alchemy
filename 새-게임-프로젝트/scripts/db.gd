class_name DB
## 프로토타입 데이터. 근거 문서: ../프로토타입 데이터 초안.md
## 순서가 화면 표시 순서다.

## 전처리 도구
static var TOOLS := {
	"knife": {"name": "칼"},
	"pot": {"name": "냄비"},
	"rack": {"name": "건조대", "hours": 2.0},
}

## prep: 필요한 도구 id ("" = 손질 필요 없음), verb: 손질 동작 이름
static var MATERIALS := {
	"red_herb": {"name": "붉은 약초", "prep": "pot", "verb": "삶기", "price": 5, "color": Color("c0392b")},
	"antidote_herb": {"name": "해독초", "prep": "knife", "verb": "자르기", "price": 6, "color": Color("27ae60")},
	"honey": {"name": "숲 꿀", "prep": "", "verb": "", "price": 8, "color": Color("f39c12")},
	"boar_tusk": {"name": "멧돼지 엄니", "prep": "knife", "verb": "자르기", "price": 10, "color": Color("ecf0f1")},
	"evening_primrose": {"name": "달맞이꽃", "prep": "rack", "verb": "말리기", "price": 8, "color": Color("f1c40f")},
	"moon_moss": {"name": "달빛 이끼", "prep": "rack", "verb": "말리기", "price": 7, "color": Color("7fb3d5")},
	"fire_stone": {"name": "화염석", "prep": "knife", "verb": "가루 내기", "price": 12, "color": Color("e67e22")},
	"poison_mushroom": {"name": "독버섯", "prep": "rack", "verb": "말리기", "price": 9, "color": Color("8e44ad")},
	"frost_crystal": {"name": "서리 수정", "prep": "knife", "verb": "가루 내기", "price": 15, "color": Color("aed6f1")},
	"golem_core": {"name": "골렘 핵", "prep": "pot", "verb": "녹이기", "price": 60, "color": Color("922b21"), "catalyst": 20},
}

## recipe: 손질한 재료 id 목록 (골렘 핵 같은 촉매는 빼고 비교)
## category: 직업 보너스 분류 (body = 신체, magic = 마법, heal = 치유)
## hidden: 처음엔 레시피 책에 없음
static var POTIONS := {
	"healing": {"effect": {"heal": 30}, "name": "치유 물약", "recipe": ["red_herb"], "tags": ["치유"], "category": "heal", "price": 30, "color": Color("e74c3c")},
	"antidote": {"effect": {"antidote": true, "heal": 10}, "name": "해독 물약", "recipe": ["antidote_herb", "red_herb"], "tags": ["해독", "치유"], "category": "heal", "price": 45, "color": Color("2ecc71")},
	"strength": {"effect": {"atk_up": 0.3}, "name": "힘 물약", "recipe": ["boar_tusk", "honey"], "tags": ["활력"], "category": "body", "price": 55, "color": Color("d4ac0d")},
	"stamina": {"effect": {"fatigue": -40}, "name": "피로 회복 물약", "recipe": ["honey", "red_herb"], "tags": ["활력", "치유"], "category": "body", "price": 50, "color": Color("f5b041")},
	"fire": {"effect": {"throw": 25, "element": "fire"}, "name": "화염 물약", "recipe": ["fire_stone"], "tags": ["온기"], "category": "magic", "price": 50, "color": Color("d35400")},
	"frost": {"effect": {"throw": 25, "element": "frost"}, "name": "냉기 물약", "recipe": ["frost_crystal"], "tags": ["냉기"], "category": "magic", "price": 65, "color": Color("5dade2")},
	"poison": {"effect": {"dot": 10, "turns": 3}, "name": "독 물약", "recipe": ["poison_mushroom"], "tags": ["독"], "category": "magic", "price": 45, "color": Color("7d3c98")},
	"calm": {"effect": {"weaken": 0.2}, "name": "진정 물약", "recipe": ["moon_moss"], "tags": ["진정"], "category": "magic", "price": 25, "color": Color("85c1e9")},
	"sleep": {"effect": {"stun": 2}, "name": "수면 물약", "recipe": ["evening_primrose", "moon_moss"], "tags": ["진정", "수면"], "category": "magic", "price": 40, "color": Color("a569bd")},
	"warm_sleep": {"effect": {"stun": 2}, "name": "따뜻한 수면 물약", "recipe": ["evening_primrose", "fire_stone", "moon_moss"], "tags": ["온기", "진정", "수면"], "category": "magic", "price": 90, "color": Color("e59866"), "hidden": true},
	"failed": {"effect": {}, "name": "실패한 물약", "recipe": [], "tags": [], "category": "", "price": 1, "color": Color("566573")},
}

## yield: 한 번에 나오는 물약 수, mult: 품질 배율
static var CAULDRONS := [
	{"name": "낡은 솥", "yield": 1, "mult": 0.9, "price": 0},
	{"name": "구리 솥", "yield": 3, "mult": 1.0, "price": 800},
	{"name": "은 솥", "yield": 5, "mult": 1.15, "price": 2500},
]

## 전처리 도구 등급별 손질 후 품질 보너스
static var TOOL_GRADES := [
	{"name": "", "bonus": 0, "price": 0},
	{"name": "좋은", "bonus": 10, "price": 400},
]

const CAULDRON_CAPACITY := 4

## 일반 손님. want: 요구 물약, min_q: 이 품질 미만은 안 삼, time: 주로 오는 시간대 (6단계에서 사용)
static var CUSTOMERS := [
	{"name": "다친 나무꾼", "want": "healing", "min_q": 0, "time": "day"},
	{"name": "모험가", "want": "healing", "min_q": 40, "time": "any"},
	{"name": "약초꾼", "want": "antidote", "min_q": 0, "time": "day"},
	{"name": "짐꾼", "want": "strength", "min_q": 0, "time": "day"},
	{"name": "경비병", "want": "stamina", "min_q": 0, "time": "night"},
	{"name": "대장장이", "want": "frost", "min_q": 30, "time": "day"},
	{"name": "사냥꾼", "want": "fire", "min_q": 0, "time": "dawn"},
	{"name": "농부", "want": "poison", "min_q": 0, "time": "day"},
	{"name": "시험을 앞둔 학생", "want": "calm", "min_q": 0, "time": "night"},
	{"name": "불면증 상인", "want": "sleep", "min_q": 0, "time": "night"},
]

## 손님이 기다려 주는 시간 (게임 시간)
const CUSTOMER_PATIENCE_HOURS := 4.0
## 품질이 이 이상이면 판매 시 명성 +1
const GOOD_QUALITY := 70

## 커스텀 의뢰. include 태그를 모두 갖고 exclude 태그는 하나도 없는 물약이면 정답.
## gold는 품질 50 기준이고 품질에 따라 0.5~1.5배.
static var CUSTOM_REQUESTS := [
	{
		"id": "cold_grandma", "name": "추위 타는 할머니",
		"story": "밤마다 추워서 잠을 못 자요. 이불을 몇 겹 덮어도 소용이 없네요.",
		"include": ["온기", "수면"], "exclude": [],
		"gold": 300, "rep": 5, "items": {"fire_stone": 5},
	},
	{
		"id": "miner_wife", "name": "광부의 아내",
		"story": "광산에서 일하는 남편이 매일 녹초가 되어 오는데, 요즘엔 기침까지 해요.",
		"include": ["활력", "치유"], "exclude": [],
		"gold": 200, "rep": 5, "items": {"honey": 5},
	},
	{
		"id": "barn_owner", "name": "곳간 주인",
		"story": "곳간에 쥐가 들끓어요. 그런데 우리 고양이가 쥐를 잡아먹으니 죽이는 약은 안 돼요.",
		"include": ["수면"], "exclude": ["독"],
		"gold": 250, "rep": 5, "items": {}, "tool_upgrade": "rack",
	},
]

## 커스텀 의뢰 손님이 오는 확률 (손님이 올 때마다)
const CUSTOM_CHANCE := 0.2

## 시간대별 손님이 오는 빈도 (낮 = 1)
static var PHASE_TRAFFIC := {"day": 1.0, "night": 0.5, "dawn": 0.15}
## 손님의 time이 지금 시간대와 맞으면 뽑힐 가중치 배수
const CUSTOMER_TIME_WEIGHT := 3.0


## 솥에 든 재료 id들로 물약 id를 찾는다. 맞는 게 없으면 "failed".
static func find_potion(ids: Array) -> String:
	var key := ids.duplicate()
	key.sort()
	for pid in POTIONS:
		var recipe: Array = POTIONS[pid].recipe.duplicate()
		if recipe.is_empty():
			continue
		recipe.sort()
		if recipe == key:
			return pid
	return "failed"


## 레시피 설명 한 줄. 예: "해독 물약: 해독초(자르기) + 붉은 약초(삶기)"
static func recipe_text(pid: String) -> String:
	var parts: Array[String] = []
	for mid in POTIONS[pid].recipe:
		var m: Dictionary = MATERIALS[mid]
		parts.append(m.name + ("(%s)" % m.verb if m.verb != "" else ""))
	return "%s: %s  %s" % [POTIONS[pid].name, " + ".join(parts), tags_text(pid)]


## 예: "[온기][진정][수면]"
static func tags_text(pid: String) -> String:
	var out := ""
	for t in POTIONS[pid].tags:
		out += "[%s]" % t
	return out


static func matches_request(pid: String, req: Dictionary) -> bool:
	var tags: Array = POTIONS[pid].tags
	for t in req.include:
		if not tags.has(t):
			return false
	for t in req.exclude:
		if tags.has(t):
			return false
	return true


# ---------------------------------------------------------------- 전투

## guard: 받는 피해 감소, bonus: 효과가 1.2배 되는 물약 분류, throws: 한 번에 던지는 물약 수
static var JOBS := {
	"warrior": {"name": "전사", "hp": 120, "atk": 12, "guard": 0.2, "bonus": "body", "throws": 1},
	"mage": {"name": "마법사", "hp": 80, "atk": 16, "guard": 0.0, "bonus": "magic", "throws": 2},
}
const JOB_BONUS := 1.2
const MAX_LOADOUT := 4

## element: 속성 (fire 몬스터는 냉기에 2배, 화염에 0.5배). poison: 공격할 때마다 추가 독 피해
static var ENEMIES := {
	"wolf": {"name": "늑대", "hp": 30, "atk": 6},
	"spider": {"name": "독거미", "hp": 24, "atk": 4, "poison": 3},
	"big_wolf": {"name": "우두머리 늑대", "hp": 45, "atk": 8},
	"salamander": {"name": "불도마뱀", "hp": 40, "atk": 9, "element": "fire"},
	"fire_bat": {"name": "불박쥐", "hp": 30, "atk": 8, "element": "fire"},
	"salamander_chief": {"name": "불도마뱀 족장", "hp": 70, "atk": 11, "element": "fire"},
	"lava_golem": {"name": "용암 골렘", "hp": 200, "atk": 14, "element": "fire"},
}

## encounters: 차례로 싸우는 적. 한 번 이길 때마다 drops 표에서 rolls번 뽑는다.
## success_drops: 끝까지 성공해야 얻는 재료. time 가중치는 6단계 시간 시스템에서 적용.
static var DUNGEONS := {
	"mist_forest": {
		"name": "안개 숲", "hours": 4, "fatigue": 30,
		"encounters": ["wolf", "spider", "big_wolf"],
		"rolls": 2,
		"drops": [
			{"id": "red_herb", "w": 3}, {"id": "antidote_herb", "w": 2, "time": "day"},
			{"id": "honey", "w": 2, "time": "day"}, {"id": "boar_tusk", "w": 1, "time": "night"},
			{"id": "evening_primrose", "w": 1, "time": "night", "only": true}, {"id": "moon_moss", "w": 1, "time": "dawn"},
		],
		"success_drops": {}, "rep": 0,
	},
	"lava_cave": {
		"name": "용암 동굴", "hours": 6, "fatigue": 45,
		"encounters": ["salamander", "fire_bat", "salamander_chief"],
		"rolls": 2,
		"drops": [{"id": "fire_stone", "w": 3}, {"id": "poison_mushroom", "w": 2, "time": "night"}],
		"success_drops": {"frost_crystal": 2}, "rep": 2,
	},
	"lava_golem": {
		"name": "용암 골렘", "hours": 6, "fatigue": 60,
		"encounters": ["lava_golem"],
		"rolls": 3,
		"drops": [{"id": "fire_stone", "w": 1}],
		"success_drops": {"golem_core": 1}, "rep": 10,
	},
}
