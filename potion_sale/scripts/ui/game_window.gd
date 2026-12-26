class_name GameWindow
extends Panel
## 버튼으로 여닫는 창의 바탕 (제목, X 버튼). 한 번에 하나만 열린다: 새 창이 뜨면 다른 창은 닫힌다.
## 쓰는 법: 상속해서 _init()에서 setup(), _build()에서 내용을 채운다.

const GROUP := "game_window"
const CONTENT_Y := 22.0   ## 제목 줄 아래

var _title := ""
var _help := ""


## 창이 열려 있으면 닫고 null, 아니면 make로 만들어 parent에 붙이고 돌려준다. (여는 버튼용)
static func toggle(window: Variant, make: Callable, parent: Node) -> GameWindow:
	if is_open(window):
		window.close()
		return null
	var made: GameWindow = make.call()
	parent.add_child(made)
	return made


static func is_open(window: Variant) -> bool:
	return is_instance_valid(window) and not window.is_queued_for_deletion()


static func close_all(tree: SceneTree) -> void:
	for window in tree.get_nodes_in_group(GROUP):
		window.close()


## help = 제목 옆의 짧은 도움말.
func setup(title: String, rect: Rect2, help := "") -> void:
	_title = title
	_help = help
	position = rect.position
	size = rect.size


func _ready() -> void:
	close_all(get_tree())
	add_to_group(GROUP)
	z_index = UI.Z_WINDOW
	UI.heading(_title, _help, Vector2(8, 6), self)
	UI.close_button(size.x, close, self)
	_build()


## 상속한 창이 내용을 채운다.
func _build() -> void:
	pass


func close() -> void:
	queue_free()
