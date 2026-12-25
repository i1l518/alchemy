extends Node
## 데이터 표를 읽어 id로 찾게 해 주는 자동로드 (DB).

const SLOT_NAMES := ["오전", "오후", "저녁", "새벽"]
const START_RECIPES := ["healing", "antidote", "fire"]

var ingredients := {}
var potions := {}
var customers := {}
var custom_requests := {}
var equipment := {}
var dungeons := {}
var events := {}
var rooms := {}
var room_links := {}


func _ready() -> void:
	rooms = _load("rooms")
	room_links = _load("room_links")
	ingredients = _load("ingredients")
	potions = _load("potions")
	customers = _load("customers")
	custom_requests = _load("custom_requests")
	equipment = _load("equipment")
	dungeons = _load("dungeons")
	events = _load("events")


func _load(table: String) -> Dictionary:
	var res: DataTable = load("res://data/%s.tres" % table)
	var out := {}
	for e in res.entries:
		out[e["id"]] = e
	return out


func item_name(item: Dictionary) -> String:
	if item["kind"] == "potion":
		return potions[item["id"]]["name"]
	var n: String = ingredients[item["id"]]["name"]
	if item.get("processed", false) and ingredients[item["id"]]["tool"] != "":
		n += " (손질)"
	return n
