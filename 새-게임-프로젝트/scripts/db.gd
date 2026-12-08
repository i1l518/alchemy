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
	# 전직 메인 퀘스트 전용 재료 (퀘스트 장소에서만 나온다)
	"iron_tusk": {"name": "무쇠 엄니", "prep": "knife", "verb": "갈기", "price": 20, "color": Color("95a5a6")},
	"star_dew": {"name": "별빛 이슬", "prep": "", "verb": "", "price": 20, "color": Color("d6eaf8")},
	"grave_lily": {"name": "묘지 백합", "prep": "pot", "verb": "삶기", "price": 20, "color": Color("fdfefe")},
	"golem_core": {"name": "골렘 핵", "prep": "pot", "verb": "녹이기", "price": 60, "color": Color("922b21"), "catalyst": 20},
}

## recipe: 손질한 재료 id 목록 (골렘 핵 같은 촉매는 빼고 비교)
## category: 직업 보너스 분류 (body = 신체, magic = 마법, heal = 치유)
## hidden: 처음엔 레시피 책에 없음
static var POTIONS := {
	"healing": {"effect": {"heal": 30}, "name": "치유 물약", "recipe": ["red_herb"], "tags": ["치유"], "category": "heal", "price": 1, "color": Color("e74c3c")},
	"antidote": {"effect": {"antidote": true, "heal": 10}, "name": "해독 물약", "recipe": ["antidote_herb", "red_herb"], "tags": ["해독", "치유"], "category": "heal", "price": 2, "color": Color("2ecc71")},
	"strength": {"effect": {"atk_up": 0.3}, "name": "힘 물약", "recipe": ["boar_tusk", "honey"], "tags": ["활력"], "category": "body", "price": 2, "color": Color("d4ac0d")},
	"stamina": {"effect": {"fatigue": -40}, "name": "피로 회복 물약", "recipe": ["honey", "red_herb"], "tags": ["활력", "치유"], "category": "body", "price": 2, "color": Color("f5b041")},
	"fire": {"effect": {"throw": 25, "element": "fire"}, "name": "화염 물약", "recipe": ["fire_stone"], "tags": ["온기"], "category": "magic", "price": 2, "color": Color("d35400")},
	"frost": {"effect": {"throw": 25, "element": "frost"}, "name": "냉기 물약", "recipe": ["frost_crystal"], "tags": ["냉기"], "category": "magic", "price": 3, "color": Color("5dade2")},
	"poison": {"effect": {"dot": 10, "turns": 3}, "name": "독 물약", "recipe": ["poison_mushroom"], "tags": ["독"], "category": "magic", "price": 2, "color": Color("7d3c98")},
	"calm": {"effect": {"weaken": 0.2}, "name": "진정 물약", "recipe": ["moon_moss"], "tags": ["진정"], "category": "magic", "price": 1, "color": Color("85c1e9")},
	"sleep": {"effect": {"stun": 2}, "name": "수면 물약", "recipe": ["evening_primrose", "moon_moss"], "tags": ["진정", "수면"], "category": "magic", "price": 2, "color": Color("a569bd")},
	"warm_sleep": {"effect": {"stun": 2}, "name": "따뜻한 수면 물약", "recipe": ["evening_primrose", "fire_stone", "moon_moss"], "tags": ["온기", "진정", "수면"], "category": "magic", "price": 3, "color": Color("e59866"), "hidden": true},
	# 전직 메인 퀘스트 물약: 내기가 시작되면 레시피를 알려 준다. 재료는 둘 다 그 퀘스트 장소에서 나온다.
	"valor": {"effect": {"atk_up": 0.4}, "name": "투지 물약", "recipe": ["iron_tusk", "boar_tusk"], "tags": ["활력"], "category": "body", "price": 4, "color": Color("7f8c8d"), "hidden": true},
	"focus": {"effect": {"weaken": 0.3}, "name": "집중 물약", "recipe": ["star_dew", "moon_moss"], "tags": ["진정"], "category": "magic", "price": 4, "color": Color("aed6f1"), "hidden": true},
	"purify": {"effect": {"heal": 40, "antidote": true}, "name": "정화 물약", "recipe": ["grave_lily", "red_herb"], "tags": ["해독", "치유"], "category": "heal", "price": 4, "color": Color("f9e79f"), "hidden": true},
	"failed": {"effect": {}, "name": "실패한 물약", "recipe": [], "tags": [], "category": "", "price": 0, "color": Color("566573")},
}

## yield: 한 번에 나오는 물약 수, mult: 품질 배율
static var CAULDRONS := [
	{"name": "낡은 솥", "yield": 1, "mult": 0.9, "price": 0},
	{"name": "구리 솥", "yield": 3, "mult": 1.0, "price": 20},
	{"name": "은 솥", "yield": 5, "mult": 1.15, "price": 35},
]

## 전처리 도구 등급별 손질 후 품질 보너스
static var TOOL_GRADES := [
	{"name": "", "bonus": 0, "price": 0},
	{"name": "좋은", "bonus": 10, "price": 15},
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
## 품질이 이 이상이면 좋은 품질 (UI 표시용)
const GOOD_QUALITY := 70
const REP_PER_QUALITY := 0.01     # 판매 시 명성 += 품질 x 1%
const REP_LOST_CUSTOMER := 0.5    # 못 사고 돌아간 손님마다 명성 -0.5

## 커스텀 의뢰. include 태그를 모두 갖고 exclude 태그는 하나도 없는 물약이면 정답.
## gold는 품질 50 기준이고 품질에 따라 0.5~1.5배.
static var CUSTOM_REQUESTS := [
	{
		"id": "cold_grandma", "name": "추위 타는 할머니",
		"story": "밤마다 추워서 잠을 못 자요. 이불을 몇 겹 덮어도 소용이 없네요.",
		"include": ["온기", "수면"], "exclude": [],
		"gold": 15, "rep": 5, "items": {"fire_stone": 5},
	},
	{
		"id": "miner_wife", "name": "광부의 아내",
		"story": "광산에서 일하는 남편이 매일 녹초가 되어 오는데, 요즘엔 기침까지 해요.",
		"include": ["활력", "치유"], "exclude": [],
		"gold": 10, "rep": 5, "items": {"honey": 5},
	},
	{
		"id": "barn_owner", "name": "곳간 주인",
		"story": "곳간에 쥐가 들끓어요. 그런데 우리 고양이가 쥐를 잡아먹으니 죽이는 약은 안 돼요.",
		"include": ["수면"], "exclude": ["독"],
		"gold": 12, "rep": 5, "items": {}, "tool_upgrade": "rack",
	},
]

## 커스텀 의뢰 손님이 오는 확률 (손님이 올 때마다)
const CUSTOM_CHANCE := 0.2
## 전직 메인 퀘스트 "세 모험가의 내기"가 시작되는 명성 (견습일 때만)
const JOB_QUEST_REP := 20
## 전직 메인 퀘스트. 명성이 차면 가게에 온 다음 손님 셋 대신 전사, 마법사, 힐러가 차례로 찾아온다.
## 셋은 안개 곰을 누가 먼저 잡나 내기를 하고, 각자 물약을 부탁한다.
## 물약마다 핵심 재료가 다르고 그 재료는 각자의 퀘스트 장소에서만 나온다.
## 제한 시간 안에 장소 한 곳만 다녀올 수 있으니 한 사람만 도울 수 있다.
## 물약을 받은 사람이 내기에서 이기고, 보답으로 기술을 알려 준다 (그 직업으로 전직).
const JOB_QUEST := {
	"deadline_hours": 10,       # 내기가 시작된 뒤 물약을 건넬 때까지
	"retry_days": 3,            # 시간 안에 못 건네면 며칠 뒤 다시 찾아온다
	"rep": 5,
	"target": "안개 곰",
	"bet": "셋은 안개 숲 깊은 곳의 안개 곰을 누가 먼저 잡나 내기를 걸었다. 만반의 준비를 하려고 각자 물약을 부탁한다.",
	"visitors": [
		{"job": "warrior", "name": "떠돌이 전사 도르", "potion": "valor", "spot": "rock_hill",
			"line": "이 동네에서 제일 센 물약을 파는 데가 여기요? 안개 곰 사냥을 앞두고 있소.",
			"ask": "한 방이면 돼. 무쇠 엄니로 만든 투지 물약을 부탁하네.",
			"win": "투지 물약 덕에 검이 깃털처럼 가볍더군! 곰을 한 방에 눕혔지. 보답으로 내 검술을 가르쳐 주지."},
		{"job": "mage", "name": "젊은 마법사 엘린", "potion": "focus", "spot": "star_lake",
			"line": "도르보다 내가 먼저 곰을 잡을 거야. 마법진만 흔들리지 않으면 돼.",
			"ask": "별빛 호수의 이슬로 집중 물약을 만들어 줘. 손이 떨리면 끝이거든.",
			"win": "마력이 한 번도 흔들리지 않았어. 이런 물약은 처음이야. 대신 마법 다루는 법을 알려 줄게."},
		{"job": "healer", "name": "순례자 미라", "potion": "purify", "spot": "old_graveyard",
			"line": "두 분 다 다치기만 할 거예요. 오래 버티는 쪽이 이기는 법이죠.",
			"ask": "오래된 묘지의 백합으로 정화 물약을 부탁해요. 곰 발톱엔 독이 있대요.",
			"win": "독에도 상처에도 끄떡없었어요. 덕분에 이겼네요. 답례로 치유의 기도를 가르쳐 드릴게요."},
	],
}

## 시간대별 손님이 오는 빈도 (낮 = 1)
static var PHASE_TRAFFIC := {"day": 1.0, "night": 0.5, "dawn": 0.15}
## 명성이 오를수록 손님이 늘어난다: 배율 = BASE + 명성 x PER_REP (MIN~MAX)
## 명성 0이면 0.4배, 20이면 1배, 54 이상이면 2배
const TRAFFIC_BASE := 0.4
const TRAFFIC_PER_REP := 0.03
const TRAFFIC_MIN := 0.4
const TRAFFIC_MAX := 2.0
## 손님의 time이 지금 시간대와 맞으면 뽑힐 가중치 배수
const CUSTOMER_TIME_WEIGHT := 3.0


# ---------------------------------------------------------------- 스킬

## 스킬 트리. 쓸수록 그 스킬의 경험치가 쌓이고, 레벨이 오를 때마다 그 스킬의 포인트 1개.
## 포인트는 그 스킬의 가지(branch)에만 찍는다. 가지마다 최대 BRANCH_MAX단계.
## 단계마다 per만큼 좋아지고, 5단계와 10단계에서 새 기능(perks)이 해금된다.
## 스킬 레벨은 최대 SKILL_MAX라 포인트는 스킬마다 19개뿐: 가지를 다 찍기엔 모자라다.
static var SKILLS := {
	"gather": {"name": "채집", "how": "재료(식물·광물·몬스터)를 얻을 때", "xp": 1, "branches": {
		"amount": {"name": "양", "per": 0.05, "desc": "재료 하나 더 얻을 확률 +5%", "perks": [
			{"at": 5, "name": "짐꾼", "desc": "탐험에 성공하면 재료를 하나 더 챙겨 온다"},
			{"at": 10, "name": "샅샅이", "desc": "적을 쓰러뜨릴 때마다 재료를 한 번 더 뒤진다"}]},
		"quality": {"name": "품질", "per": 1.5, "desc": "얻는 재료 품질 +1.5", "perks": [
			{"at": 5, "name": "현장 손질", "desc": "칼로 손질하는 재료는 손질된 채로 얻는다"},
			{"at": 10, "name": "감별안", "desc": "얻는 재료 품질이 60 밑으로 떨어지지 않는다"}]},
		"rare": {"name": "레어", "per": 0.2, "desc": "드문 재료가 나올 확률 +20%", "perks": [
			{"at": 5, "name": "밤눈", "desc": "특정 시간대에만 나오는 재료가 다른 시간대에도 가끔 나온다"},
			{"at": 10, "name": "보물 감각", "desc": "탐험에 성공하면 그 던전의 드문 재료 하나를 반드시 얻는다"}]},
	}},
	"alchemy": {"name": "연금", "how": "물약을 만들거나 재료를 손질할 때", "xp": 1, "branches": {
		"save": {"name": "절약", "per": 0.04, "desc": "제작 때 재료가 안 줄어들 확률 +4% (재료마다)", "perks": [
			{"at": 5, "name": "실패 회수", "desc": "물약 제작에 실패하면 재료를 모두 돌려받는다"},
			{"at": 10, "name": "한 방울 더", "desc": "제작할 때마다 물약이 하나 더 나온다"}]},
		"quality": {"name": "품질", "per": 1.0, "desc": "물약 품질 +1", "perks": [
			{"at": 5, "name": "조합 감각", "desc": "레시피에 없는 조합이면 끓이기 전에 알아채고 멈춘다"},
			{"at": 10, "name": "명장의 손", "desc": "만든 물약 품질이 70 밑으로 떨어지지 않는다"}]},
		"prep": {"name": "손질", "per": 0.075, "desc": "재료 건조 시간 -7.5%", "perks": [
			{"at": 5, "name": "한꺼번에", "desc": "재료 하나를 손질하면 같은 재료를 전부 함께 손질한다"},
			{"at": 10, "name": "즉시 건조", "desc": "건조가 바로 끝난다"}]},
	}},
	"daily": {"name": "일상", "how": "물약을 팔 때", "xp": 1, "branches": {
		"rest": {"name": "휴식", "per": 0.025, "sleep": 0.25, "desc": "일할 때 피로 -2.5%, 자는 시간 -15분", "perks": [
			{"at": 5, "name": "숙면", "desc": "쓰러져 잠들어도 피로가 다 풀린다"},
			{"at": 10, "name": "개운한 아침", "desc": "자고 일어난 뒤 첫 탐험은 피로가 쌓이지 않는다"}]},
		"patience": {"name": "응대", "per": 0.05, "desc": "손님이 기다려 주는 시간 +5%", "perks": [
			{"at": 5, "name": "자리 하나 더", "desc": "가게 카운터 자리가 하나 늘어난다"},
			{"at": 10, "name": "입소문", "desc": "손님을 놓쳐도 명성이 깎이지 않는다"}]},
		"price": {"name": "흥정", "per": 0.025, "desc": "판매가 +2.5%", "perks": [
			{"at": 5, "name": "팁", "desc": "팔 때 25% 확률로 팁 1 gold를 더 받는다"},
			{"at": 10, "name": "말솜씨", "desc": "손님이 원하는 품질 기준을 20 낮춰서도 산다"}]},
		"stamina": {"name": "체력", "per": 5.0, "desc": "최대 피로도(스태미나) +5", "perks": [
			{"at": 5, "name": "기운 회복", "desc": "피로 회복 물약 효과 +50%"},
			{"at": 10, "name": "불굴", "desc": "피로가 가득 차도 쓰러지지 않는다"}]},
	}},
	"combat": {"name": "전투", "how": "적을 쓰러뜨릴 때", "xp": 1, "branches": {
		"hp": {"name": "체력", "per": 3.0, "desc": "HP +3", "perks": [
			{"at": 5, "name": "응급처치", "desc": "적을 쓰러뜨릴 때마다 HP 10% 회복"},
			{"at": 10, "name": "불사", "desc": "탐험마다 한 번, 쓰러질 피해를 HP 1로 버틴다"}]},
		"atk": {"name": "공격", "per": 0.5, "desc": "공격력 +0.5", "perks": [
			{"at": 5, "name": "선제공격", "desc": "전투가 시작되면 먼저 한 번 친다"},
			{"at": 10, "name": "치명타", "desc": "공격이 20% 확률로 2배 피해"}]},
		"potion": {"name": "물약 숙련", "per": 0.04, "desc": "전투 중 물약 효과 +4% (치유 포함)", "perks": [
			{"at": 5, "name": "양손 투척", "desc": "한 번에 던지는 물약 +1"},
			{"at": 10, "name": "아껴 쓰기", "desc": "물약을 써도 25% 확률로 가방에 남는다"}]},
		"endure": {"name": "강행군", "per": 0.03, "desc": "탐험 피로 -3%", "perks": [
			{"at": 5, "name": "지름길", "desc": "탐험 시간 -25%"},
			{"at": 10, "name": "주파", "desc": "탐험 시간 -50%"}]},
	}},
}
const SKILL_MAX := 20
const BRANCH_MAX := 10


## level에서 다음 레벨까지 필요한 경험치 (Lv1->2: 10, Lv10->11: 28, Lv19->20: 46)
static func skill_xp_need(level: int) -> int:
	return 8 + 2 * level


## 해금 기능 id. 예: "combat.atk.10"
static func perk_id(sid: String, bid: String, at: int) -> String:
	return "%s.%s.%d" % [sid, bid, at]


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
## apprentice: 전직 전 견습 연금술사 (전직은 메인 퀘스트 "세 모험가의 내기"로 중반부에)
## save: 물약을 써도 없어지지 않을 확률 (힐러), holy: 언데드에게 주는 피해 배수 (힐러)
static var JOBS := {
	"apprentice": {"name": "견습 연금술사", "hp": 90, "atk": 9, "guard": 0.0, "bonus": "", "throws": 1},
	"warrior": {"name": "전사", "hp": 120, "atk": 12, "guard": 0.2, "bonus": "body", "throws": 1},
	"mage": {"name": "마법사", "hp": 80, "atk": 16, "guard": 0.0, "bonus": "magic", "throws": 2},
	"healer": {"name": "힐러", "hp": 100, "atk": 11, "guard": 0.1, "bonus": "heal", "throws": 1, "save": 0.3, "holy": 1.5},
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
	"iron_boar": {"name": "무쇠 멧돼지", "hp": 40, "atk": 6},
	"wisp": {"name": "도깨비불", "hp": 30, "atk": 6},
	"skeleton": {"name": "해골 병사", "hp": 36, "atk": 6, "undead": true},
}

## encounters: 차례로 싸우는 적. 한 번 이길 때마다 drops 표에서 rolls번 뽑는다.
## rare: 드문 재료 (채집 스킬 "레어"로 더 잘 나온다)
## success_drops: 끝까지 성공해야 얻는 재료. time 가중치는 6단계 시간 시스템에서 적용.
static var DUNGEONS := {
	"mist_forest": {
		"name": "안개 숲", "hours": 4, "fatigue": 30,
		"encounters": ["wolf", "spider", "big_wolf"],
		"rolls": 2,
		"drops": [
			{"id": "red_herb", "w": 3}, {"id": "antidote_herb", "w": 2, "time": "day"},
			{"id": "honey", "w": 2, "time": "day"}, {"id": "boar_tusk", "w": 1, "time": "night", "rare": true},
			{"id": "evening_primrose", "w": 1, "time": "night", "only": true, "rare": true}, {"id": "moon_moss", "w": 1, "time": "dawn", "rare": true},
		],
		"success_drops": {}, "rep": 0,
	},
	"lava_cave": {
		"name": "용암 동굴", "hours": 6, "fatigue": 45,
		"encounters": ["salamander", "fire_bat", "salamander_chief"],
		"rolls": 2,
		"drops": [{"id": "fire_stone", "w": 3}, {"id": "poison_mushroom", "w": 2, "time": "night", "rare": true}],
		"success_drops": {"frost_crystal": 2}, "rep": 2,
	},
	"lava_golem": {
		"name": "용암 골렘", "hours": 6, "fatigue": 60,
		"encounters": ["lava_golem"],
		"rolls": 3,
		"drops": [{"id": "fire_stone", "w": 1}],
		"success_drops": {"golem_core": 1}, "rep": 10,
	},
	# 전직 메인 퀘스트 장소: 내기가 진행 중일 때만 지도에 나온다. 둘 다 다녀올 시간은 없다.
	# 퀘스트 물약 재료 두 가지(핵심 재료 + 나머지 재료)가 여기서 같이 나온다.
	"rock_hill": {
		"name": "바위 언덕", "hours": 6, "fatigue": 25, "quest_job": "warrior",
		"encounters": ["iron_boar"], "rolls": 1,
		"drops": [{"id": "boar_tusk", "w": 1}],
		"success_drops": {"iron_tusk": 2, "boar_tusk": 2}, "rep": 0,
	},
	"star_lake": {
		"name": "별빛 호수", "hours": 6, "fatigue": 25, "quest_job": "mage",
		"encounters": ["wisp"], "rolls": 1,
		"drops": [{"id": "moon_moss", "w": 1}],
		"success_drops": {"star_dew": 2, "moon_moss": 2}, "rep": 0,
	},
	"old_graveyard": {
		"name": "오래된 묘지", "hours": 6, "fatigue": 25, "quest_job": "healer",
		"encounters": ["skeleton"], "rolls": 1,
		"drops": [{"id": "red_herb", "w": 1}],
		"success_drops": {"grave_lily": 2, "red_herb": 2}, "rep": 0,
	},
}
