class_name Battle
## 개입 없는 자동 전투. 출발할 때 결과를 한 번에 계산하고, 로그로 보여준다.
##
## 물약 사용 규칙 (주인공이 알아서 씀)
## - 투척(화염·냉기): 약점을 찌를 수 있을 때, 또는 마지막 전투에서 던진다. 반감되는 속성은 안 던진다.
## - 독 물약: 마지막 전투에서 던진다.
## - 힘·진정·수면 물약: 마지막 전투 시작 때 쓴다.
## - 치유 물약: HP가 40% 아래로 떨어지면 그 턴에 마신다.
## - 해독 물약: 처음 독에 걸릴 때 바로 마신다 (그 던전 동안 독 무효).

const LOW_HP := 0.4
const MAX_TURNS := 60


## potions: [{uid, id, quality}]. 결과: {success, cleared, log, used(uid 목록), drops([{id, quality}]), hp, max_hp}
## phase: 출발한 시간대. 재료 종류가 달라진다.
static func run(job_id: String, potions: Array, dungeon_id: String, rng: RandomNumberGenerator, phase := "day") -> Dictionary:
	var job: Dictionary = DB.JOBS[job_id]
	var dungeon: Dictionary = DB.DUNGEONS[dungeon_id]
	var bag: Array = potions.duplicate()
	var max_hp: float = job.hp
	var hp := max_hp
	var immune_poison := false
	var lines: Array[String] = []
	var used: Array = []
	var drops: Array = []
	var cleared := 0
	var encounters: Array = dungeon.encounters

	lines.append("%s, %s에 들어섰다. (HP %d)" % [job.name, dungeon.name, hp])

	for i in encounters.size():
		var enemy: Dictionary = DB.ENEMIES[encounters[i]]
		var last := i == encounters.size() - 1
		var e_hp: float = enemy.hp
		var e_atk: float = enemy.atk
		var atk_mult := 1.0
		var stun := 0
		var dot := 0.0
		var dot_turns := 0
		lines.append("— %s 등장 (HP %d)" % [enemy.name, e_hp])

		# 전투 시작: 투척
		for t in job.throws:
			var p := _pick_throw(bag, enemy, last)
			if p.is_empty():
				break
			var fx: Dictionary = DB.POTIONS[p.id].effect
			var m := _mult(p, job)
			_use(bag, used, p)
			if fx.has("throw"):
				var dmg: float = fx.throw * m * _element_factor(fx.element, enemy)
				e_hp -= dmg
				lines.append("%s 투척! %d 피해%s" % [DB.POTIONS[p.id].name, roundi(dmg), " (약점!)" if _element_factor(fx.element, enemy) > 1 else ""])
			else:
				dot = fx.dot * m
				dot_turns = fx.turns
				lines.append("%s 투척! %d턴 동안 매턴 %d 피해" % [DB.POTIONS[p.id].name, dot_turns, roundi(dot)])

		# 마지막 전투: 강화·약화 물약
		if last:
			for p in _find_all(bag, "atk_up"):
				atk_mult += DB.POTIONS[p.id].effect.atk_up * _mult(p, job)
				_use(bag, used, p)
				lines.append("%s을(를) 마셨다. 공격력 x%.2f" % [DB.POTIONS[p.id].name, atk_mult])
			for p in _find_all(bag, "weaken"):
				var w := minf(0.6, DB.POTIONS[p.id].effect.weaken * _mult(p, job))
				e_atk *= 1.0 - w
				_use(bag, used, p)
				lines.append("%s을(를) 뿌렸다. 적 공격력 -%d%%" % [DB.POTIONS[p.id].name, roundi(w * 100)])
			var sleep := _find_first(bag, "stun")
			if not sleep.is_empty():
				stun = DB.POTIONS[sleep.id].effect.stun
				_use(bag, used, sleep)
				lines.append("%s 투척! %s이(가) %d턴 동안 잠들었다." % [DB.POTIONS[sleep.id].name, enemy.name, stun])

		var turn := 0
		while e_hp > 0 and hp > 0 and turn < MAX_TURNS:
			turn += 1
			# 주인공 차례
			var heal := _find_first(bag, "heal", "antidote") if hp < max_hp * LOW_HP else {}
			if not heal.is_empty():
				var amount: float = DB.POTIONS[heal.id].effect.heal * _mult(heal, job)
				hp = minf(max_hp, hp + amount)
				_use(bag, used, heal)
				lines.append("%s을(를) 마셨다. HP +%d (HP %d)" % [DB.POTIONS[heal.id].name, roundi(amount), hp])
			else:
				e_hp -= job.atk * atk_mult * rng.randf_range(0.8, 1.2)
			if dot_turns > 0:
				e_hp -= dot
				dot_turns -= 1
			if e_hp <= 0:
				break

			# 적 차례
			if stun > 0:
				stun -= 1
				continue
			hp -= e_atk * rng.randf_range(0.8, 1.2) * (1.0 - job.guard)
			if enemy.has("poison") and not immune_poison:
				var anti := _find_first(bag, "antidote")
				if anti.is_empty():
					hp -= enemy.poison
				else:
					immune_poison = true
					hp = minf(max_hp, hp + DB.POTIONS[anti.id].effect.heal * _mult(anti, job))
					_use(bag, used, anti)
					lines.append("독에 걸리자 %s을(를) 마셨다. 독 무효" % DB.POTIONS[anti.id].name)

		if hp <= 0 or e_hp > 0:
			lines.append("%s에게 쓰러졌다... 겨우 빠져나왔다." % enemy.name)
			break

		cleared += 1
		lines.append("%s 처치! (HP %d/%d)" % [enemy.name, ceili(hp), max_hp])
		for r in dungeon.rolls:
			drops.append({"id": _roll_drop(dungeon.drops, rng, phase), "quality": _drop_quality(hp / max_hp, rng)})

	var success := cleared == encounters.size()
	if success:
		for id in dungeon.success_drops:
			for n in dungeon.success_drops[id]:
				drops.append({"id": id, "quality": _drop_quality(hp / max_hp, rng)})
		lines.append("탐험 성공!")
	return {"success": success, "cleared": cleared, "log": lines, "used": used, "drops": drops, "hp": maxf(0, hp), "max_hp": max_hp}


## 같은 준비로 여러 번 돌려 본 성공률과 평균 재료 수. 출발 전 미리보기용.
static func preview(job_id: String, potions: Array, dungeon_id: String, phase := "day", runs := 200) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345   # 같은 준비면 같은 숫자가 나오게
	var wins := 0
	var items := 0
	for i in runs:
		var r := run(job_id, potions, dungeon_id, rng, phase)
		wins += 1 if r.success else 0
		items += r.drops.size()
	return {"rate": float(wins) / runs, "items": float(items) / runs}


static func _mult(p: Dictionary, job: Dictionary) -> float:
	var m: float = 0.5 + p.quality / 100.0
	if DB.POTIONS[p.id].category == job.bonus:
		m *= DB.JOB_BONUS
	return m


static func _element_factor(element: String, enemy: Dictionary) -> float:
	var e: String = enemy.get("element", "")
	if element == "frost" and e == "fire":
		return 2.0
	if element == "fire" and e == "fire":
		return 0.5
	return 1.0


static func _pick_throw(bag: Array, enemy: Dictionary, last: bool) -> Dictionary:
	var best := {}
	var best_score := 0.0
	for p in bag:
		var fx: Dictionary = DB.POTIONS[p.id].effect
		var score := 0.0
		if fx.has("throw"):
			var f := _element_factor(fx.element, enemy)
			if f > 1.0 or (last and f >= 1.0):
				score = fx.throw * f
		elif fx.has("dot") and last:
			score = fx.dot * fx.turns
		if score > best_score:
			best_score = score
			best = p
	return best


## 효과 키를 가진 물약 중 품질이 가장 좋은 것. except_key를 가진 물약은 뺀다.
static func _find_first(bag: Array, key: String, except_key := "") -> Dictionary:
	var best := {}
	for p in bag:
		var fx: Dictionary = DB.POTIONS[p.id].effect
		if fx.has(key) and not (except_key != "" and fx.has(except_key)):
			if best.is_empty() or p.quality > best.quality:
				best = p
	return best


static func _find_all(bag: Array, key: String) -> Array:
	return bag.filter(func(p: Dictionary) -> bool: return DB.POTIONS[p.id].effect.has(key))


static func _use(bag: Array, used: Array, p: Dictionary) -> void:
	bag.erase(p)
	used.append(p.uid)


## 시간대가 맞는 재료는 2배, 안 맞으면 절반, "only" 재료는 그 시간대에만 나온다.
static func drop_weight(d: Dictionary, phase: String) -> float:
	var t: String = d.get("time", "")
	if t == "" or t == phase:
		return d.w * (2.0 if t == phase else 1.0)
	return 0.0 if d.get("only", false) else d.w * 0.5


static func _roll_drop(table: Array, rng: RandomNumberGenerator, phase: String) -> String:
	var total := 0.0
	for d in table:
		total += drop_weight(d, phase)
	var pick := rng.randf() * total
	for d in table:
		pick -= drop_weight(d, phase)
		if pick < 0:
			return d.id
	return table[0].id


## 남은 HP가 많을수록 재료를 덜 상하게 챙긴다.
static func _drop_quality(hp_ratio: float, rng: RandomNumberGenerator) -> int:
	return clampi(rng.randi_range(30, 60) + roundi(30 * hp_ratio), 1, 100)
