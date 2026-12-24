class_name InputBlocker
extends Node
## 연출 중 입력 막기. active인 동안 마우스·키보드 입력이 어떤 버튼에도 가지 않는다 (상단 바 포함).

var active := false


func _input(_event: InputEvent) -> void:
	if active:
		get_viewport().set_input_as_handled()
