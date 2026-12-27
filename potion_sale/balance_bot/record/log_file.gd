extends RefCounted
## 기록을 파일로 남기고 읽는다. 여러 묶음을 따로 돌린 뒤 한 번에 채점하려고 쓴다.

const PlayLog := preload("res://balance_bot/record/play_log.gd")
const FIELDS := ["who", "income", "interest", "bought", "preps", "brews", "used", "trips", "actions", "learned", "events", "info", "gifts", "sent",
	"idle_minutes", "sleep_minutes", "stuck_days", "end"]


static func save(path: String, logs: Array) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("못 씀: " + path)
		return false
	f.store_var(logs.map(func(l):
		var d := {}
		for key in FIELDS:
			d[key] = l.get(key)
		return d))
	return true


static func load_all(folder: String) -> Array:
	var out: Array = []
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".log.bin"):
			continue
		for d in FileAccess.open(folder.path_join(file), FileAccess.READ).get_var():
			var l := PlayLog.new()
			for key in FIELDS:
				l.set(key, d[key])
			out.append(l)
	return out
