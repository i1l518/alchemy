extends Node
## 밸런스 봇 시작점. 화면 없이 돌린다. 보통은 tools/balance_bot/run.ps1로 실행한다.
##   -- play out=폴더 seeds=4 part=0 parts=6    판을 나눠 돌리고 기록을 폴더에 남긴다
##   -- score out=폴더                          남긴 기록을 모두 읽어 채점하고 보고서를 쓴다

const Context := preload("res://balance_bot/player/context.gd")
const Mixes := preload("res://balance_bot/player/mixes.gd")
const Planner := preload("res://balance_bot/player/planner.gd")
const PlayLog := preload("res://balance_bot/record/play_log.gd")
const LogFile := preload("res://balance_bot/record/log_file.gd")
const TotalScore := preload("res://balance_bot/score/total_score.gd")
const Disqualify := preload("res://balance_bot/score/disqualify.gd")
const ReportWriter := preload("res://balance_bot/report/report_writer.gd")


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var args := {}
	for w in words:
		if w.contains("="):
			args[w.get_slice("=", 0)] = w.substr(w.find("=") + 1)
	var out: String = args.get("out", "")
	if out == "" or not DirAccess.dir_exists_absolute(out):
		printerr("out=폴더 가 필요하다")
		get_tree().quit(1)
		return
	var ok := true
	if words.has("play"):
		ok = _play(out, int(args.get("seeds", "4")), int(args.get("part", "0")), int(args.get("parts", "1")))
	elif words.has("score"):
		ok = _score(out)
	get_tree().quit(0 if ok else 1)


static func settings() -> Dictionary:
	var out := {}
	for e in load("res://balance_bot/settings.tres").entries:
		out[e["id"]] = e
	return out


## 27가지 유형 × 시드. 시드는 유형끼리 같다 (같은 운으로 견주려고).
static func all_runs(table: Dictionary, seeds: int) -> Array:
	var out: Array = []
	for s in seeds:
		for skill in table["skills"]["list"]:
			for style in table["styles"]["list"]:
				for spending in table["spending"]["list"]:
					out.append({"skill": skill, "style": style, "spending": spending, "seed": s + 1})
	return out


func _play(out: String, seeds: int, part: int, parts: int) -> bool:
	var table := settings()
	var mixes := Mixes.new()
	var logs: Array = []
	var runs := all_runs(table, seeds)
	for i in range(part, runs.size(), parts):
		var ctx := Context.new(runs[i], table["minutes"], mixes)
		Planner.new(ctx).play(runs[i]["seed"])
		logs.append(ctx.log)
	print("%d판 끝 (묶음 %d)" % [logs.size(), part])
	return LogFile.save(out.path_join("part_%d.log.bin" % part), logs)


func _score(out: String) -> bool:
	var logs := LogFile.load_all(out)
	if logs.is_empty():
		printerr("기록이 없다: " + out)
		return false
	var table := settings()
	var result := TotalScore.rate(logs, table)
	var fails := Disqualify.reasons(logs, result["group"], Mixes.new())
	ReportWriter.write(out, logs, result, fails, table)
	print("총점 %.1f" % result["total"])
	return true
