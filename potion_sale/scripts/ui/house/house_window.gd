class_name HouseWindow
extends GameWindow
## 집 배치도 창 (집 배치 명세서 7장). 상단 바 "집" 버튼이나 M 키로 연다.
## 지금 화면 위에 뜨는 창이라서 열어도 방을 나가지 않는다 (만들던 물약도 그대로).
## 영업 중·탐험 중에도 열어 볼 수 있다. 방은 못 옮기지만 단축키 칸은 바꿀 수 있다.

signal room_chosen(room_id: String)

const RECT := Rect2(120, 22, 400, 308)
const STATUS_H := 20.0
const HELP := "끌어서 옮기기 · 우클릭/R 돌리기 · 클릭하면 그 방으로"

var board: HouseBoard
var _status: Label


func _init() -> void:
	setup("집 배치도", RECT)


func _build() -> void:
	board = HouseBoard.new()
	board.position = Vector2(0, CONTENT_Y)
	board.size = Vector2(RECT.size.x, RECT.size.y - CONTENT_Y - STATUS_H)
	board.room_clicked.connect(room_chosen.emit)
	board.status.connect(_show_status)
	add_child(board)
	_status = UI.label("", Vector2(10, RECT.size.y - STATUS_H), self, "MutedLabel")
	Game.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var block := HouseLayout.edit_block_reason()
	_status.text = block if block != "" else HELP


func _show_status(text: String) -> void:
	_status.text = text


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		board.rotate_key()
		get_viewport().set_input_as_handled()
