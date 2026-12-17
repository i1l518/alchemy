class_name DebtSystem
## 빚: 처음 500, 매주(7·14·21일 끝) 2% 이자.

const WEEKLY_INTEREST := 0.02


static func repay(amount: int) -> void:
	amount = mini(amount, mini(Game.gold, Game.debt))
	if amount <= 0:
		return
	Game.gold -= amount
	Game.debt -= amount
	Game.notify("빚 %d gold를 갚았다. 남은 빚 %d" % [amount, Game.debt])
	Game.changed.emit()


static func apply_weekly_interest() -> void:
	if Game.debt <= 0:
		return
	var interest := roundi(Game.debt * WEEKLY_INTEREST)
	Game.debt += interest
	Game.today["notes"].append("주간 이자 +%d (남은 빚 %d)" % [interest, Game.debt])
	Game.notify("주간 이자 %d gold가 붙었다. 남은 빚 %d" % [interest, Game.debt])
	Game.changed.emit()
