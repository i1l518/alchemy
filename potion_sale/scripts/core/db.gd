extends Node
## 데이터 표를 읽어 id로 찾게 해 주는 자동로드 (DB).

const SLOT_NAMES := ["오전", "오후", "저녁", "새벽"]
const START_RECIPES := ["healing", "antidote", "fire"]

var balance := {}      ## 빚·손님 수·날짜 같은 전체 수치
var ingredients := {}
var potions := {}
var customers := {}
var custom_requests := {}
var equipment := {}
var dungeons := {}
var events := {}
var market_events := {}
var areas := {}
var battle_skills := {}
var enemies := {}
var rooms := {}
var room_links := {}


func _ready() -> void:
	balance = _load("balance")
	rooms = _load("rooms")
	room_links = _load("room_links")
	ingredients = _load("ingredients")
	potions = _load("potions")
	customers = _load("customers")
	custom_requests = _load("custom_requests")
	equipment = _load("equipment")
	dungeons = _load("dungeons")
	events = _load("events")
	market_events = _load("market_events")
	areas = _load("areas")
	battle_skills = _load("battle_skills")
	enemies = _load("enemies")


func _load(table: String) -> Dictionary:
	var res: DataTable = load("res://data/%s.tres" % table)
	var out := {}
	for e in res.entries:
		out[e["id"]] = e
	return out


func item_name(item: Dictionary) -> String:
	if item["kind"] == "potion":
		return potions[item["id"]]["name"]
	return PrepTags.part_text(item)
