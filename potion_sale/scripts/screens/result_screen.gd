extends Control
## 결과 화면: 3주 종료 또는 엔딩.

signal request_screen(id: String, args: Dictionary)
signal lock_nav(locked: bool)


func _ready() -> void:
	var reason: String = get_meta("args").get("reason", "prototype_end")
	var c := ColorRect.new()
	c.color = Color(0.1, 0.08, 0.1)
	c.size = Vector2(640, 360)
	add_child(c)
	var title := "3주가 지났다"
	var body := ""
	if reason == "heart_attack":
		title = "엔딩: 심장마비"
		body = "이틀 연속 각성제를 마신 심장이 파업을 선언했다.\n\"오늘만 버티면...\"이 마지막 말이었다.\n\n"
	body += "남은 빚: %d gold\n명성: %.1f\n번 돈: %d gold\n소지금: %d gold\n%d일차 %s" % [
		Game.debt, Game.fame, Game.earned, Game.gold, Clock.day, Clock.time_text()]
	UI.label(title, Vector2(60, 50), self, "BigTitleLabel")
	UI.label(body, Vector2(60, 100), self)
	UI.button("다시 하기", Vector2(60, 280), func(): get_tree().current_scene.restart(), self, "PrimaryButton")
