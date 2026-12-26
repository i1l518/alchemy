class_name DebtSystem
## 빚과 이자 (빚·이자 명세서.md). 수치는 data/balance.tres의 "debt".
## 이자는 7·14·21일이 끝날 때 가진 돈으로 낸다. 모자라면 도구를 몰수한다 (Seizure).

const WEEK := 7


static func rule() -> Dictionary:
	return DB.balance["debt"]


static func repay(amount: int) -> void:
	amount = mini(amount, mini(Game.gold, Game.debt))
	if amount <= 0:
		return
	Game.gold -= amount
	Game.debt -= amount
	Game.notify("빚 %d gold를 갚았다. 남은 빚 %d" % [amount, Game.debt])
	Game.changed.emit()


## 지금 빚이면 이번 주에 낼 이자.
static func interest() -> int:
	return roundi(Game.debt * float(rule()["weekly_interest"]))


## 그 날에서 이자 내는 날까지 남은 날. 0이면 그날이 끝날 때 낸다.
static func days_left(day: int) -> int:
	return posmod(-day, WEEK)


static func due_text(day: int) -> String:
	var left := days_left(day)
	return "이자 %d gold, %s" % [interest(), "오늘이 끝날 때" if left == 0 else "%d일 뒤" % left]


## 하루가 끝날 때: 이자 날이면 낸다.
static func end_day(day: int) -> void:
	if days_left(day) == 0:
		_collect()


## 이자 날이 가까우면 새 날을 시작하기 전에 알린다.
static func warn(next_day: int) -> void:
	if interest() <= 0 or days_left(next_day) > int(rule()["warn_days"]):
		return
	var text := "%d일차: %s. 모자라면 도구를 뺏긴다." % [next_day, due_text(next_day)]
	Game.today["notes"].append(text)
	Game.notify(text)


static func _collect() -> void:
	var due := interest()
	if due <= 0:
		return
	var paid := mini(due, Game.gold)
	Game.gold -= paid
	if paid == due:
		_tell("이자 %d gold를 냈다." % due)
	else:
		_tell("이자 %d gold 중 %d gold밖에 못 냈다!" % [due, paid])
		for line in Seizure.cover(due - paid):
			_tell(line)
	Game.interest_paid.emit(due, due - paid)
	Game.changed.emit()


static func _tell(text: String) -> void:
	Game.today["notes"].append(text)
	Game.notify(text)
